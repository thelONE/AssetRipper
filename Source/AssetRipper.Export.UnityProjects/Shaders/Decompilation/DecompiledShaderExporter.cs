using AssetRipper.Assets;
using AssetRipper.SourceGenerated.Classes.ClassID_48;
using AssetRipper.SourceGenerated.Extensions;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.GpuProgramType;
using AssetRipper.SourceGenerated.Subclasses.SerializedPass;
using AssetRipper.SourceGenerated.Subclasses.SerializedProgram;
using AssetRipper.SourceGenerated.Subclasses.SerializedSubProgram;
using AssetRipper.SourceGenerated.Subclasses.SerializedSubShader;
using System.Diagnostics;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Orchestrates the full shader decompilation pipeline:
/// blob decompression -> program extraction -> SPIR-V decompilation -> ShaderLab assembly -> file output.
/// Falls back to <see cref="DummyShaderTextExporter"/> on failure.
/// </summary>
public sealed class DecompiledShaderExporter : ShaderExporterBase
{
	private readonly SpirvDecompiler? _spirvDecompiler;

	public DecompiledShaderExporter(string? spirvCrossPath = null)
	{
		string effectivePath = spirvCrossPath ?? FindSpirvCross() ?? string.Empty;
		if (File.Exists(effectivePath))
		{
			_spirvDecompiler = new SpirvDecompiler(new SpirvCrossRunner(effectivePath));
		}
	}

	public override bool Export(IExportContainer container, IUnityObjectBase asset, string path, FileSystem fileSystem)
	{
		IShader shader = (IShader)asset;
		if (!shader.Has_ParsedForm())
		{
			using Stream fs = fileSystem.File.Create(path);
			using InvariantStreamWriter writer = new(fs);
			return DummyShaderTextExporter.ExportShader(shader, writer);
		}

		try
		{
			string shaderText = DecompileShader(shader);
			using Stream fs = fileSystem.File.Create(path);
			using InvariantStreamWriter writer = new(fs);
			writer.Write(shaderText);
			return true;
		}
		catch
		{
			using Stream fs = fileSystem.File.Create(path);
			using InvariantStreamWriter writer = new(fs);
			return DummyShaderTextExporter.ExportShader(shader, writer);
		}
	}

	private string DecompileShader(IShader shader)
	{
		ShaderLabWriter labWriter = new();

		if (_spirvDecompiler is not null)
		{
			byte[][] blobs = ShaderBlobDecompressor.DecompressBlobs(shader);
			if (blobs.Length > 0)
			{
				UnityVersion version = shader.Collection.Version;
				ShaderSubProgramEntry[] entries = ShaderSubProgramBlobReader.ReadEntries(blobs[0], version);
				DecompilePrograms(shader, blobs, entries, labWriter);
			}
		}

		return labWriter.Write(shader);
	}

	private void DecompilePrograms(IShader shader, byte[][] blobs, ShaderSubProgramEntry[] entries, ShaderLabWriter labWriter)
	{
		int subShaderIndex = 0;
		foreach (ISerializedSubShader subShader in shader.ParsedForm!.SubShaders)
		{
			int passIndex = 0;
			foreach (ISerializedPass pass in subShader.Passes)
			{
				string? hlsl = TryDecompilePass(shader, pass, blobs, entries);
				if (hlsl is not null)
				{
					labWriter.SetPassHlsl(subShaderIndex, passIndex, hlsl);
				}
				passIndex++;
			}
			subShaderIndex++;
		}
	}

	private string? TryDecompilePass(IShader shader, ISerializedPass pass, byte[][] blobs, ShaderSubProgramEntry[] entries)
	{
		if (_spirvDecompiler is null)
		{
			return null;
		}

		UnityVersion version = shader.Collection.Version;

		foreach (ISerializedProgram program in pass.GetPrograms())
		{
			foreach (ISerializedSubProgram subProgram in program.SubPrograms)
			{
				ShaderGpuProgramType gpuType = subProgram.GetProgramType(version);
				if (gpuType != ShaderGpuProgramType.SPIRV)
				{
					continue;
				}

				try
				{
					uint blobIndex = subProgram.BlobIndex;
					if (blobIndex >= entries.Length)
					{
						continue;
					}

					ShaderSubProgramEntry entry = entries[(int)blobIndex];
					int segment = entry.Segment;
					byte[] blob = segment < blobs.Length ? blobs[segment] : blobs[0];

					ShaderProgramData data = ShaderProgramDataReader.Read(blob, entry.Offset, version);
					if (data.Bytecode.Length == 0)
					{
						continue;
					}

					return _spirvDecompiler.DecompileToHlsl(data.Bytecode);
				}
				catch
				{
					// Try next sub-program on failure
					continue;
				}
			}
		}

		return null;
	}

	private static string? FindSpirvCross()
	{
		// Check common locations relative to the application
		string baseDir = AppDomain.CurrentDomain.BaseDirectory;

		string[] candidates =
		[
			Path.Combine(baseDir, "Tools", "spirv-cross", "spirv-cross.exe"),
			Path.Combine(baseDir, "Tools", "spirv-cross", "spirv-cross"),
			Path.Combine(baseDir, "spirv-cross.exe"),
			Path.Combine(baseDir, "spirv-cross"),
		];

		foreach (string candidate in candidates)
		{
			if (File.Exists(candidate))
			{
				return candidate;
			}
		}

		// Try to find spirv-cross on PATH
		try
		{
			ProcessStartInfo psi = new()
			{
				FileName = "spirv-cross",
				Arguments = "--version",
				UseShellExecute = false,
				RedirectStandardOutput = true,
				RedirectStandardError = true,
				CreateNoWindow = true,
			};

			using Process? process = Process.Start(psi);
			if (process is not null)
			{
				process.WaitForExit(5_000);
				if (process.ExitCode == 0)
				{
					return "spirv-cross";
				}
			}
		}
		catch
		{
			// Not on PATH
		}

		return null;
	}
}
