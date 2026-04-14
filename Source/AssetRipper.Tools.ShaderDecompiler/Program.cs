using AssetRipper.Assets;
using AssetRipper.Assets.Bundles;
using AssetRipper.Assets.Collections;
using AssetRipper.Assets.Generics;
using AssetRipper.Assets.IO;
using AssetRipper.Assets.Metadata;
using AssetRipper.Export.UnityProjects.Shaders;
using AssetRipper.Export.UnityProjects.Shaders.Decompilation;
using AssetRipper.IO.Endian;
using AssetRipper.IO.Files;
using AssetRipper.IO.Files.SerializedFiles;
using AssetRipper.IO.Files.SerializedFiles.Parser;
using AssetRipper.SourceGenerated;
using AssetRipper.SourceGenerated.Classes.ClassID_48;
using AssetRipper.SourceGenerated.Extensions;
using AssetRipper.SourceGenerated.Subclasses.SerializedPass;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.GpuProgramType;
using AssetRipper.SourceGenerated.Subclasses.SerializedProgram;
using AssetRipper.Primitives;

namespace AssetRipper.Tools.ShaderDecompiler;

/// <summary>
/// Standalone tool to test shader decompilation without full project export.
/// Usage: ShaderDecompiler <path-to-assets-or-bundle> [output-dir] [--spirv-cross path]
/// </summary>
internal static class Program
{
	static void Main(string[] args)
	{
		if (args.Length == 0)
		{
			Console.WriteLine("Shader Decompiler Test Tool");
			Console.WriteLine("Usage: ShaderDecompiler <path> [output-dir] [--spirv-cross <path>]");
			Console.WriteLine();
			Console.WriteLine("  <path>          Path to .assets file, .bundle file, or directory");
			Console.WriteLine("  [output-dir]    Output directory (default: ./ShaderOutput)");
			Console.WriteLine("  --spirv-cross   Path to spirv-cross executable");
			return;
		}

		string inputPath = args[0];
		string outputDir = args.Length > 1 && !args[1].StartsWith("--") ? args[1] : "ShaderOutput";
		string? spirvCrossPath = null;

		for (int i = 0; i < args.Length - 1; i++)
		{
			if (args[i] == "--spirv-cross")
			{
				spirvCrossPath = args[i + 1];
			}
		}

		Directory.CreateDirectory(outputDir);

		Console.WriteLine($"Input:       {inputPath}");
		Console.WriteLine($"Output:      {Path.GetFullPath(outputDir)}");
		Console.WriteLine($"spirv-cross: {spirvCrossPath ?? "(auto-detect)"}");
		Console.WriteLine();

		// Create decompiler
		DecompiledShaderExporter exporter = new(spirvCrossPath);

		if (File.Exists(inputPath))
		{
			ProcessFile(inputPath, outputDir, exporter);
		}
		else if (Directory.Exists(inputPath))
		{
			foreach (string file in Directory.EnumerateFiles(inputPath, "*", SearchOption.AllDirectories))
			{
				try
				{
					ProcessFile(file, outputDir, exporter);
				}
				catch (Exception ex)
				{
					Console.WriteLine($"  Error loading {file}: {ex.Message}");
				}
			}
		}
		else
		{
			Console.WriteLine($"Path not found: {inputPath}");
		}

		Console.WriteLine("\nDone!");
	}

	private static void ProcessFile(string filePath, string outputDir, DecompiledShaderExporter exporter)
	{
		Console.WriteLine($"Loading: {filePath}");

		FileBase file;
		try
		{
			file = SchemeReader.LoadFile(filePath, LocalFileSystem.Instance);
		}
		catch (Exception ex)
		{
			Console.WriteLine($"  Cannot load: {ex.Message}");
			return;
		}

		if (file is SerializedFile serializedFile)
		{
			GameBundle bundle = new();
			SerializedAssetCollection collection = bundle.AddCollectionFromSerializedFile(serializedFile, new ShaderAssetFactory());
			bundle.InitializeAllDependencyLists();
			ExtractShaders(collection, outputDir, exporter);
		}
		else if (file is FileContainer container)
		{
			file.ReadContents();
			SerializedBundle serializedBundle = SerializedBundle.FromFileContainer(container, new ShaderAssetFactory());
			foreach (AssetCollection collection in serializedBundle.FetchAssetCollections())
			{
				ExtractShaders(collection, outputDir, exporter);
			}
		}
		else
		{
			Console.WriteLine($"  Unsupported file type: {file.GetType().Name}");
		}
	}

	private static void ExtractShaders(AssetCollection collection, string outputDir, DecompiledShaderExporter exporter)
	{
		foreach (IShader shader in collection.OfType<IShader>())
		{
			string name = shader.Has_ParsedForm()
				? shader.ParsedForm.Name.String
				: "UnknownShader";

			string safeName = FileSystem.FixInvalidFileNameCharacters(name.Replace('/', '_'));
			string outputPath = Path.Combine(outputDir, $"{safeName}.shader");
			outputPath = LocalFileSystem.Instance.GetUniqueName(outputDir, safeName, FileSystem.MaxFileNameLength - 7) + ".shader";
			outputPath = Path.Combine(outputDir, Path.GetFileName(outputPath));

			Console.WriteLine($"  Shader: {name}");

			// Try decompilation
			try
			{
				DecompileAndWrite(shader, outputPath, exporter);
				FileInfo fi = new(outputPath);
				Console.WriteLine($"    -> {outputPath} ({fi.Length} bytes)");

				// Check if it's still a dummy shader
				string content = File.ReadAllText(outputPath);
				if (content.Contains("DummyShaderTextExporter"))
				{
					Console.WriteLine("    [FALLBACK] Dummy shader generated");
				}
				else if (content.Contains("HLSLPROGRAM") || content.Contains("GLSLPROGRAM"))
				{
					Console.WriteLine("    [OK] Decompiled shader code found");
				}
				else
				{
					Console.WriteLine("    [WARN] No shader code block found");
				}
			}
			catch (Exception ex)
			{
				Console.WriteLine($"    [ERROR] {ex.Message}");
			}

			// Also dump diagnostic info
			DumpShaderInfo(shader, outputDir, safeName);
		}
	}

	private static void DecompileAndWrite(IShader shader, string outputPath, DecompiledShaderExporter exporter)
	{
		if (!shader.Has_ParsedForm())
		{
			using StreamWriter writer = new(outputPath);
			DummyShaderTextExporter.ExportShader(shader, writer);
			return;
		}

		// Use the same pipeline as DecompiledShaderExporter
		ShaderLabWriter labWriter = new();

		byte[][] blobs = ShaderBlobDecompressor.DecompressBlobs(shader);
		if (blobs.Length > 0)
		{
			ShaderSubProgramEntry[] entries = ShaderSubProgramBlobReader.ReadEntries(blobs[0], shader.Collection.Version);
			Console.WriteLine($"    Blobs: {blobs.Length}, Entries: {entries.Length}");

			int subShaderIndex = 0;
			foreach (var subShader in shader.ParsedForm.SubShaders)
			{
				int passIndex = 0;
				foreach (var pass in subShader.Passes)
				{
					// Use same logic as DecompiledShaderExporter: iterate programs, find best GPU type
					string? code = TryExtractPassCode(shader, pass, blobs, entries);
					if (code is not null)
					{
						labWriter.SetPassHlsl(subShaderIndex, passIndex, code);
						Console.WriteLine($"    Pass[{subShaderIndex}][{passIndex}]: extracted {code.Length} chars");
					}
					else
					{
						Console.WriteLine($"    Pass[{subShaderIndex}][{passIndex}]: no code extracted");
					}
					passIndex++;
				}
				subShaderIndex++;
			}
		}
		else
		{
			Console.WriteLine("    No compressed blobs found");
		}

		string shaderText = labWriter.Write(shader);
		File.WriteAllText(outputPath, shaderText);
	}

	private static string? TryExtractPassCode(IShader shader, ISerializedPass pass, byte[][] blobs, ShaderSubProgramEntry[] entries)
	{
		UnityVersion version = shader.Collection.Version;

		foreach (var program in pass.GetPrograms())
		{
			// Try PlayerSubPrograms first
			var playerSubs = program.GetPlayerSubPrograms();
			foreach (var sub in playerSubs.OrderBy(s => GetPriority(s.GetProgramType(version))))
			{
				var gpuType = sub.GetProgramType(version);
				string? result = TryReadCode(sub.BlobIndex, gpuType, version, blobs, entries);
				if (result is not null) return result;
			}

			// Then SubPrograms
			foreach (var sub in program.SubPrograms.OrderBy(s => GetPriority(s.GetProgramType(version))))
			{
				var gpuType = sub.GetProgramType(version);
				string? result = TryReadCode(sub.BlobIndex, gpuType, version, blobs, entries);
				if (result is not null) return result;
			}
		}
		return null;
	}

	private static bool IsSupported(ShaderGpuProgramType t) => t is
		ShaderGpuProgramType.SPIRV or ShaderGpuProgramType.GLES or ShaderGpuProgramType.GLES3 or
		ShaderGpuProgramType.GLES31 or ShaderGpuProgramType.GLES31AEP or
		ShaderGpuProgramType.GLCore32 or ShaderGpuProgramType.GLCore41 or ShaderGpuProgramType.GLCore43;

	private static int GetPriority(ShaderGpuProgramType t) => t switch
	{
		ShaderGpuProgramType.SPIRV => 0,
		ShaderGpuProgramType.GLES3 => 1,
		ShaderGpuProgramType.GLES31 => 2,
		_ => IsSupported(t) ? 5 : 99,
	};

	private static string? TryReadCode(uint blobIndex, ShaderGpuProgramType gpuType, UnityVersion version, byte[][] blobs, ShaderSubProgramEntry[] entries)
	{
		if (!IsSupported(gpuType)) return null;
		try
		{
			if (blobIndex >= entries.Length) return null;
			var entry = entries[(int)blobIndex];
			int segment = entry.Segment;
			byte[] blob = segment < blobs.Length ? blobs[segment] : blobs[0];
			var data = ShaderProgramDataReader.Read(blob, entry.Offset, version);
			if (data.Bytecode.Length == 0) return null;

			if (gpuType == ShaderGpuProgramType.SPIRV)
			{
				// Would need spirv-cross here; for now just note it
				return null;
			}

			// GLSL text
			return System.Text.Encoding.UTF8.GetString(data.Bytecode);
		}
		catch
		{
			return null;
		}
	}

	private static void DumpShaderInfo(IShader shader, string outputDir, string safeName)
	{
		string infoPath = Path.Combine(outputDir, $"{safeName}.info.txt");
		using StreamWriter info = new(infoPath);

		info.WriteLine($"Shader Name: {(shader.Has_ParsedForm() ? shader.ParsedForm.Name : "N/A")}");
		info.WriteLine($"Has ParsedForm: {shader.Has_ParsedForm()}");
		info.WriteLine($"Has Script: {shader.Has_Script()}");
		info.WriteLine($"Has CompressedBlob: {shader.Has_CompressedBlob()}");
		info.WriteLine($"Collection Version: {shader.Collection.Version}");

		if (shader.Has_ParsedForm())
		{
			info.WriteLine($"SubShaders: {shader.ParsedForm.SubShaders.Count}");
			for (int si = 0; si < shader.ParsedForm.SubShaders.Count; si++)
			{
				var subShader = shader.ParsedForm.SubShaders[si];
				info.WriteLine($"  SubShader[{si}]: {subShader.Passes.Count} passes, LOD={subShader.LOD}");
			}
			info.WriteLine($"Properties: {shader.ParsedForm.PropInfo.Props.Count}");
			info.WriteLine($"Fallback: {shader.ParsedForm.FallbackName}");
		}

		var platforms = shader.GetPlatforms();
		if (platforms is not null)
		{
			info.WriteLine($"Platforms: {string.Join(", ", platforms)}");
		}
	}

	private sealed class ShaderAssetFactory : AssetFactoryBase
	{
		public override IUnityObjectBase? ReadAsset(AssetInfo assetInfo, ReadOnlyArraySegment<byte> assetData, SerializedType? assetType)
		{
			IUnityObjectBase? asset = CreateAsset(assetInfo);
			if (asset is not null)
			{
				EndianSpanReader reader = new EndianSpanReader(assetData, asset.Collection.EndianType);
				try
				{
					asset.Read(ref reader, asset.Collection.Flags);
					if (reader.Position != reader.Length)
					{
						Console.WriteLine($"  Warning: Read {reader.Position} but expected {reader.Length} for {(ClassIDType)asset.ClassID}");
					}
					return asset;
				}
				catch (Exception ex)
				{
					Console.WriteLine($"  Error reading {(ClassIDType)asset.ClassID}: {ex.Message}");
					return null;
				}
			}
			return null;
		}

		private static IUnityObjectBase? CreateAsset(AssetInfo assetInfo)
		{
			return (ClassIDType)assetInfo.ClassID switch
			{
				ClassIDType.Shader => Shader.Create(assetInfo),
				_ => null
			};
		}
	}
}
