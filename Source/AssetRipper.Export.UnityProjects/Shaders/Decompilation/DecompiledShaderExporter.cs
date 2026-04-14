using AssetRipper.Assets;
using AssetRipper.SourceGenerated.Classes.ClassID_48;
using AssetRipper.SourceGenerated.Extensions;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.GpuProgramType;
using AssetRipper.SourceGenerated.Subclasses.SerializedPass;
using AssetRipper.SourceGenerated.Subclasses.SerializedProgram;
using AssetRipper.SourceGenerated.Subclasses.SerializedPlayerSubProgram;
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

		byte[][] blobs = ShaderBlobDecompressor.DecompressBlobs(shader);
		if (blobs.Length > 0)
		{
			UnityVersion version = shader.Collection.Version;
			ShaderSubProgramEntry[] entries = ShaderSubProgramBlobReader.ReadEntries(blobs[0], version);
			DecompilePrograms(shader, blobs, entries, labWriter);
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
		UnityVersion version = shader.Collection.Version;

		foreach (ISerializedProgram program in pass.GetPrograms())
		{
			// Try PlayerSubPrograms first (Unity 5.5+ format), then fall back to SubPrograms
			string? result = TryExtractFromPlayerSubPrograms(program, version, blobs, entries);
			if (result is not null)
			{
				return result;
			}

			result = TryExtractFromSubPrograms(program, version, blobs, entries);
			if (result is not null)
			{
				return result;
			}
		}

		return null;
	}

	/// <summary>
	/// GPU program types that store GLSL source code as plain text.
	/// </summary>
	private static bool IsGlslTextProgram(ShaderGpuProgramType type) => type is
		ShaderGpuProgramType.GLES or ShaderGpuProgramType.GLES3 or
		ShaderGpuProgramType.GLES31 or ShaderGpuProgramType.GLES31AEP or
		ShaderGpuProgramType.GLCore32 or ShaderGpuProgramType.GLCore41 or
		ShaderGpuProgramType.GLCore43 or ShaderGpuProgramType.GLLegacy;

	/// <summary>
	/// Priority order for choosing which GPU program type to decompile.
	/// SPIR-V first (best tooling), then GLES3 (text GLSL), then others.
	/// </summary>
	private static int GetPlatformPriority(ShaderGpuProgramType type) => type switch
	{
		ShaderGpuProgramType.SPIRV => 0,
		ShaderGpuProgramType.GLES3 => 1,
		ShaderGpuProgramType.GLES31 => 2,
		ShaderGpuProgramType.GLES31AEP => 3,
		ShaderGpuProgramType.GLCore43 => 4,
		ShaderGpuProgramType.GLCore41 => 5,
		ShaderGpuProgramType.GLCore32 => 6,
		ShaderGpuProgramType.GLES => 7,
		ShaderGpuProgramType.GLLegacy => 8,
		_ => 99,
	};

	private string? TryExtractFromPlayerSubPrograms(ISerializedProgram program, UnityVersion version, byte[][] blobs, ShaderSubProgramEntry[] entries)
	{
		IReadOnlyList<ISerializedPlayerSubProgram> playerSubPrograms = program.GetPlayerSubPrograms();

		// Sort by priority: SPIR-V first, then GLES3, etc.
		foreach (ISerializedPlayerSubProgram subProgram in playerSubPrograms.OrderBy(s => GetPlatformPriority(s.GetProgramType(version))))
		{
			ShaderGpuProgramType gpuType = subProgram.GetProgramType(version);
			if (gpuType == ShaderGpuProgramType.SPIRV || IsGlslTextProgram(gpuType))
			{
				string? result = TryExtractBytecode(subProgram.BlobIndex, gpuType, version, blobs, entries);
				if (result is not null)
				{
					return result;
				}
			}
		}
		return null;
	}

	private string? TryExtractFromSubPrograms(ISerializedProgram program, UnityVersion version, byte[][] blobs, ShaderSubProgramEntry[] entries)
	{
		foreach (ISerializedSubProgram subProgram in program.SubPrograms.OrderBy(s => GetPlatformPriority(s.GetProgramType(version))))
		{
			ShaderGpuProgramType gpuType = subProgram.GetProgramType(version);
			if (gpuType == ShaderGpuProgramType.SPIRV || IsGlslTextProgram(gpuType))
			{
				string? result = TryExtractBytecode(subProgram.BlobIndex, gpuType, version, blobs, entries);
				if (result is not null)
				{
					return result;
				}
			}
		}
		return null;
	}

	private string? TryExtractBytecode(uint blobIndex, ShaderGpuProgramType gpuType, UnityVersion version, byte[][] blobs, ShaderSubProgramEntry[] entries)
	{
		try
		{
			if (blobIndex >= entries.Length)
			{
				return null;
			}

			ShaderSubProgramEntry entry = entries[(int)blobIndex];
			int segment = entry.Segment;
			byte[] blob = segment < blobs.Length ? blobs[segment] : blobs[0];

			ShaderProgramData data = ShaderProgramDataReader.Read(blob, entry.Offset, version);
			if (data.Bytecode.Length == 0)
			{
				return null;
			}

			if (gpuType == ShaderGpuProgramType.SPIRV)
			{
				// SPIR-V binary → decompile to HLSL via spirv-cross
				return _spirvDecompiler?.DecompileToHlsl(data.Bytecode);
			}

			if (IsGlslTextProgram(gpuType))
			{
				// GLES/GLES3/GLCore bytecode is plain-text GLSL source
				return System.Text.Encoding.UTF8.GetString(data.Bytecode);
			}

			return null;
		}
		catch
		{
			return null;
		}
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
