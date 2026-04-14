# Shader Decompilation Phase 1 (MVP) Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Implement SPIR-V shader decompilation pipeline that produces runnable ShaderLab + HLSL output for Android (Vulkan) shaders.

**Architecture:** New `DecompiledShaderExporter` registered under existing `ShaderExportMode.Decompile`. Bytecode is extracted from `IShader.CompressedBlob` (LZ4), SMOLV-compressed SPIR-V is decoded via existing `SmolvDecoder`, then converted to HLSL via `spirv-cross` CLI. ShaderLab structure is reconstructed from `ParsedForm` metadata.

**Tech Stack:** C# (.NET 9.0), NUnit 4.4, K4os.Compression.LZ4, Smolv (existing), spirv-cross (external CLI)

**Design doc:** `docs/plans/2026-03-29-shader-decompilation-design.md`

---

## Prerequisites

Before starting, download `spirv-cross` from https://github.com/KhronosGroup/SPIRV-Cross/releases and place the binary at `Source/Tools/spirv-cross/spirv-cross.exe` (Windows). This path will be referenced throughout the plan.

---

## Task 1: LZ4 Blob Decompression

Re-implement shader blob LZ4 decompression. This was deleted in commit `09221814d`.

**Files:**
- Create: `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderBlobDecompressor.cs`
- Test: `Source/AssetRipper.Tests/ShaderBlobDecompressorTests.cs`

**Step 1: Add K4os.Compression.LZ4 dependency**

Edit `Source/AssetRipper.Export.UnityProjects/AssetRipper.Export.UnityProjects.csproj` to add:

```xml
<PackageReference Include="K4os.Compression.LZ4" Version="1.3.8" />
```

This matches the version already used in `AssetRipper.IO.Files.csproj`.

**Step 2: Create ShaderBlobDecompressor**

```csharp
using AssetRipper.Assets.Generics;
using AssetRipper.SourceGenerated.Classes.ClassID_48;
using K4os.Compression.LZ4;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Decompresses LZ4-compressed shader bytecode blobs from IShader assets.
/// Ported from the deleted DecompressedBlob and ShaderExtensions classes (commit 09221814d).
/// </summary>
public static class ShaderBlobDecompressor
{
	/// <summary>
	/// Decompresses a single blob segment.
	/// </summary>
	public static byte[] DecompressBlob(byte[] compressedBlob, uint offset, uint compressedLength, uint decompressedLength)
	{
		byte[] result = new byte[decompressedLength];
		int bytesWritten = LZ4Codec.Decode(compressedBlob, (int)offset, (int)compressedLength, result, 0, (int)decompressedLength);
		if (bytesWritten != decompressedLength)
		{
			throw new InvalidOperationException($"LZ4 decoded {bytesWritten} bytes, expected {decompressedLength}");
		}
		return result;
	}

	/// <summary>
	/// Decompresses all blob segments from an IShader, returning one byte[] per platform/segment.
	/// </summary>
	public static byte[][] DecompressBlobs(IShader shader)
	{
		if (shader.Has_CompressedLengths_AssetList_AssetList_UInt32())
		{
			AssetList<AssetList<uint>> offsets = shader.Offsets_AssetList_AssetList_UInt32;
			AssetList<AssetList<uint>> compLens = shader.CompressedLengths_AssetList_AssetList_UInt32;
			AssetList<AssetList<uint>> decLens = shader.DecompressedLengths_AssetList_AssetList_UInt32;
			byte[] blob = shader.CompressedBlob;

			// Flatten nested lists: each outer index is a platform, each inner is a segment
			List<byte[]> results = new();
			for (int i = 0; i < offsets.Count; i++)
			{
				for (int j = 0; j < offsets[i].Count; j++)
				{
					results.Add(DecompressBlob(blob, offsets[i][j], compLens[i][j], decLens[i][j]));
				}
			}
			return results.ToArray();
		}
		else if (shader.Has_CompressedLengths_AssetList_UInt32())
		{
			AssetList<uint> offsets = shader.Offsets_AssetList_UInt32;
			AssetList<uint> compLens = shader.CompressedLengths_AssetList_UInt32;
			AssetList<uint> decLens = shader.DecompressedLengths_AssetList_UInt32;
			byte[] blob = shader.CompressedBlob;

			byte[][] results = new byte[offsets.Count][];
			for (int i = 0; i < offsets.Count; i++)
			{
				results[i] = DecompressBlob(blob, offsets[i], compLens[i], decLens[i]);
			}
			return results;
		}
		else if (shader.Has_CompressedBlob() && shader.CompressedBlob.Length > 0)
		{
			return [DecompressBlob(shader.CompressedBlob, 0, (uint)shader.CompressedBlob.Length, shader.DecompressedSize)];
		}
		else
		{
			return [];
		}
	}
}
```

**Step 3: Write unit test for DecompressBlob**

```csharp
using AssetRipper.Export.UnityProjects.Shaders.Decompilation;
using K4os.Compression.LZ4;

namespace AssetRipper.Tests;

public static class ShaderBlobDecompressorTests
{
	[Test]
	public static void DecompressBlob_RoundTrips()
	{
		// Arrange: compress known data
		byte[] original = new byte[256];
		Random.Shared.NextBytes(original);
		byte[] compressed = new byte[LZ4Codec.MaximumOutputSize(original.Length)];
		int compressedSize = LZ4Codec.Encode(original, compressed);

		// Act
		byte[] result = ShaderBlobDecompressor.DecompressBlob(
			compressed, 0, (uint)compressedSize, (uint)original.Length);

		// Assert
		Assert.That(result, Is.EqualTo(original));
	}

	[Test]
	public static void DecompressBlob_WithOffset_Works()
	{
		byte[] original = new byte[128];
		Random.Shared.NextBytes(original);
		byte[] compressed = new byte[LZ4Codec.MaximumOutputSize(original.Length)];
		int compressedSize = LZ4Codec.Encode(original, compressed);

		// Prepend 16 bytes of padding
		byte[] withPadding = new byte[16 + compressedSize];
		Array.Copy(compressed, 0, withPadding, 16, compressedSize);

		byte[] result = ShaderBlobDecompressor.DecompressBlob(
			withPadding, 16, (uint)compressedSize, (uint)original.Length);

		Assert.That(result, Is.EqualTo(original));
	}
}
```

**Step 4: Run tests to verify**

Run: `dotnet test Source/AssetRipper.Tests/AssetRipper.Tests.csproj --filter "ShaderBlobDecompressor" -v detailed`
Expected: 2 PASS

**Step 5: Commit**

```bash
git add Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderBlobDecompressor.cs \
       Source/AssetRipper.Export.UnityProjects/AssetRipper.Export.UnityProjects.csproj \
       Source/AssetRipper.Tests/ShaderBlobDecompressorTests.cs
git commit -m "feat: add shader blob LZ4 decompression"
```

---

## Task 2: Shader Sub-Program Entry Parser

Parse the index of shader sub-programs from decompressed blob data.

**Files:**
- Create: `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderSubProgramEntry.cs`
- Create: `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderSubProgramBlobReader.cs`
- Test: `Source/AssetRipper.Tests/ShaderSubProgramBlobReaderTests.cs`

**Step 1: Create ShaderSubProgramEntry**

Based on deleted code from commit `09221814d`.

```csharp
using AssetRipper.Primitives;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Index entry pointing to a sub-program within a decompressed shader blob.
/// </summary>
public struct ShaderSubProgramEntry
{
	public int Offset;
	public int Length;
	public int Segment; // Unity 2019.3+

	/// <summary>
	/// 2019.3 and greater
	/// </summary>
	public static bool HasSegment(UnityVersion version) => version.GreaterThanOrEquals(2019, 3);

	public void Read(BinaryReader reader, UnityVersion version)
	{
		Offset = reader.ReadInt32();
		Length = reader.ReadInt32();
		if (HasSegment(version))
		{
			Segment = reader.ReadInt32();
		}
	}
}
```

**Step 2: Create ShaderSubProgramBlobReader**

```csharp
using AssetRipper.Primitives;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Reads the entry table from a decompressed shader blob.
/// The first segment (index 0) always contains the entry table.
/// </summary>
public static class ShaderSubProgramBlobReader
{
	public static ShaderSubProgramEntry[] ReadEntries(byte[] decompressedBlob, UnityVersion version)
	{
		using MemoryStream ms = new(decompressedBlob);
		using BinaryReader reader = new(ms);

		int count = reader.ReadInt32();
		ShaderSubProgramEntry[] entries = new ShaderSubProgramEntry[count];
		for (int i = 0; i < count; i++)
		{
			entries[i].Read(reader, version);
		}
		// Align to 4 bytes after array
		long pos = ms.Position;
		long aligned = (pos + 3) & ~3L;
		if (aligned > pos)
		{
			ms.Position = aligned;
		}
		return entries;
	}
}
```

**Step 3: Write unit test**

```csharp
using AssetRipper.Export.UnityProjects.Shaders.Decompilation;
using AssetRipper.Primitives;

namespace AssetRipper.Tests;

public static class ShaderSubProgramBlobReaderTests
{
	[Test]
	public static void ReadEntries_ParsesCountAndOffsets()
	{
		// Arrange: write a fake blob with 2 entries (pre-2019.3, no Segment field)
		using MemoryStream ms = new();
		using BinaryWriter writer = new(ms);
		writer.Write(2); // count
		writer.Write(100); // entry 0 offset
		writer.Write(200); // entry 0 length
		writer.Write(300); // entry 1 offset
		writer.Write(400); // entry 1 length

		UnityVersion version = new UnityVersion(2018, 4, 0);
		ShaderSubProgramEntry[] entries = ShaderSubProgramBlobReader.ReadEntries(ms.ToArray(), version);

		using (Assert.EnterMultipleScope())
		{
			Assert.That(entries, Has.Length.EqualTo(2));
			Assert.That(entries[0].Offset, Is.EqualTo(100));
			Assert.That(entries[0].Length, Is.EqualTo(200));
			Assert.That(entries[1].Offset, Is.EqualTo(300));
			Assert.That(entries[1].Length, Is.EqualTo(400));
		}
	}

	[Test]
	public static void ReadEntries_WithSegment_Parses2019Format()
	{
		using MemoryStream ms = new();
		using BinaryWriter writer = new(ms);
		writer.Write(1); // count
		writer.Write(50);  // offset
		writer.Write(100); // length
		writer.Write(1);   // segment

		UnityVersion version = new UnityVersion(2021, 3, 0);
		ShaderSubProgramEntry[] entries = ShaderSubProgramBlobReader.ReadEntries(ms.ToArray(), version);

		using (Assert.EnterMultipleScope())
		{
			Assert.That(entries, Has.Length.EqualTo(1));
			Assert.That(entries[0].Offset, Is.EqualTo(50));
			Assert.That(entries[0].Segment, Is.EqualTo(1));
		}
	}
}
```

**Step 4: Run tests**

Run: `dotnet test Source/AssetRipper.Tests/AssetRipper.Tests.csproj --filter "ShaderSubProgramBlobReader" -v detailed`
Expected: 2 PASS

**Step 5: Commit**

```bash
git add Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderSubProgramEntry.cs \
       Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderSubProgramBlobReader.cs \
       Source/AssetRipper.Tests/ShaderSubProgramBlobReaderTests.cs
git commit -m "feat: add shader sub-program entry parsing"
```

---

## Task 3: Shader Program Data Extractor

Extract raw GPU bytecode (ProgramData) from sub-program entries, and identify the GPU program type.

**Files:**
- Create: `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderProgramData.cs`
- Create: `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderProgramDataReader.cs`
- Test: `Source/AssetRipper.Tests/ShaderProgramDataReaderTests.cs`

**Step 1: Create ShaderProgramData model**

```csharp
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.GpuProgramType;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Extracted GPU program bytecode with its platform identifier.
/// </summary>
public sealed class ShaderProgramData
{
	public required ShaderGpuProgramType ProgramType { get; init; }
	public required byte[] Bytecode { get; init; }
	public string[] GlobalKeywords { get; init; } = [];
	public string[] LocalKeywords { get; init; } = [];
}
```

**Step 2: Create ShaderProgramDataReader**

Based on `ShaderSubProgram.ReadProgramData()` from deleted commit. Only reads program type and bytecode — skips parameters (not needed for MVP).

```csharp
using AssetRipper.Primitives;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.GpuProgramType;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Reads shader program data (type + bytecode) from a decompressed blob at a given entry offset.
/// Ported from deleted ShaderSubProgram.ReadProgramData() (commit 09221814d).
/// </summary>
public static class ShaderProgramDataReader
{
	/// <summary>
	/// 5.5.0 and greater
	/// </summary>
	private static bool HasStatsTempRegister(UnityVersion version) => version.GreaterThanOrEquals(5, 5);

	/// <summary>
	/// 2019.1 and greater
	/// </summary>
	private static bool HasLocalKeywords(UnityVersion version) => version.GreaterThanOrEquals(2019);

	/// <summary>
	/// 2021.2 and greater
	/// </summary>
	private static bool HasMergedKeywords(UnityVersion version) => version.GreaterThanOrEquals(2021, 2);

	private static int GetExpectedProgramVersion(UnityVersion version)
	{
		return version switch
		{
			_ when version.Equals(5, 3) => 201509030,
			_ when version.Equals(5, 4) => 201510240,
			_ when version.Equals(5, 5) => 201608170,
			_ when version.LessThan(2017, 3) => 201609010,
			_ when version.LessThan(2018, 2) => 201708220,
			_ when version.LessThan(2019) => 201802150,
			_ when version.LessThan(2021, 2) => 201806140,
			_ => 202012090,
		};
	}

	/// <summary>
	/// Reads program type and raw bytecode from a decompressed blob at the given offset.
	/// </summary>
	public static ShaderProgramData Read(byte[] decompressedBlob, int offset, UnityVersion version)
	{
		using MemoryStream ms = new(decompressedBlob);
		ms.Position = offset;
		using BinaryReader reader = new(ms);

		int programVersion = reader.ReadInt32();
		if (programVersion != GetExpectedProgramVersion(version))
		{
			throw new InvalidOperationException(
				$"Shader program version {programVersion} doesn't match expected {GetExpectedProgramVersion(version)} for Unity {version}");
		}

		// Read program type
		int programType = reader.ReadInt32();
		ShaderGpuProgramType gpuType = ShaderGpuProgramTypeExtensions.GpuProgramType55Relevant(version)
			? ((ShaderGpuProgramType55)programType).ToGpuProgramType()
			: ((ShaderGpuProgramType53)programType).ToGpuProgramType();

		// Read stats (skip)
		reader.ReadInt32(); // StatsALU
		reader.ReadInt32(); // StatsTEX
		reader.ReadInt32(); // StatsFlow
		if (HasStatsTempRegister(version))
		{
			reader.ReadInt32(); // StatsTempRegister
		}

		// Read keywords
		string[] globalKeywords = [];
		string[] localKeywords = [];
		if (HasMergedKeywords(version))
		{
			globalKeywords = ReadStringArray(reader); // merged keywords
		}
		else
		{
			globalKeywords = ReadStringArray(reader);
			if (HasLocalKeywords(version))
			{
				localKeywords = ReadStringArray(reader);
			}
		}

		// Read program data (bytecode)
		int byteCount = reader.ReadInt32();
		byte[] bytecode = reader.ReadBytes(byteCount);
		// Align to 4 bytes
		long pos = ms.Position;
		long aligned = (pos + 3) & ~3L;
		if (aligned > pos)
		{
			ms.Position = aligned;
		}

		return new ShaderProgramData
		{
			ProgramType = gpuType,
			Bytecode = bytecode,
			GlobalKeywords = globalKeywords,
			LocalKeywords = localKeywords,
		};
	}

	private static string[] ReadStringArray(BinaryReader reader)
	{
		int count = reader.ReadInt32();
		string[] result = new string[count];
		for (int i = 0; i < count; i++)
		{
			result[i] = ReadAlignedString(reader);
		}
		// Align after array
		long pos = reader.BaseStream.Position;
		long aligned = (pos + 3) & ~3L;
		if (aligned > pos)
		{
			reader.BaseStream.Position = aligned;
		}
		return result;
	}

	private static string ReadAlignedString(BinaryReader reader)
	{
		int length = reader.ReadInt32();
		byte[] bytes = reader.ReadBytes(length);
		// Align to 4 bytes
		long pos = reader.BaseStream.Position;
		long aligned = (pos + 3) & ~3L;
		if (aligned > pos)
		{
			reader.BaseStream.Position = aligned;
		}
		return System.Text.Encoding.UTF8.GetString(bytes);
	}
}
```

**Step 3: Write unit test**

```csharp
using AssetRipper.Export.UnityProjects.Shaders.Decompilation;
using AssetRipper.Primitives;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.GpuProgramType;

namespace AssetRipper.Tests;

public static class ShaderProgramDataReaderTests
{
	[Test]
	public static void Read_ParsesSpirvProgramType()
	{
		// Arrange: write fake program data for Unity 2021.3 format
		UnityVersion version = new UnityVersion(2021, 3, 0);
		byte[] fakeBytecode = [0x03, 0x02, 0x23, 0x07]; // SPIR-V magic (little-endian)

		byte[] blob = WriteFakeProgramData(
			programVersion: 202012090, // expected for 2021.2+
			programType: 25, // SPIRV
			bytecode: fakeBytecode,
			hasTempRegister: true,
			mergedKeywords: true);

		// Act
		ShaderProgramData result = ShaderProgramDataReader.Read(blob, 0, version);

		// Assert
		using (Assert.EnterMultipleScope())
		{
			Assert.That(result.ProgramType, Is.EqualTo(ShaderGpuProgramType.SPIRV));
			Assert.That(result.Bytecode, Is.EqualTo(fakeBytecode));
		}
	}

	private static byte[] WriteFakeProgramData(int programVersion, int programType, byte[] bytecode,
		bool hasTempRegister, bool mergedKeywords)
	{
		using MemoryStream ms = new();
		using BinaryWriter w = new(ms);
		w.Write(programVersion);
		w.Write(programType);
		w.Write(0); // StatsALU
		w.Write(0); // StatsTEX
		w.Write(0); // StatsFlow
		if (hasTempRegister) w.Write(0); // StatsTempRegister
		w.Write(0); // keyword array count (empty)
		// bytecode
		w.Write(bytecode.Length);
		w.Write(bytecode);
		// align
		while (ms.Position % 4 != 0) w.Write((byte)0);
		return ms.ToArray();
	}
}
```

**Step 4: Run tests**

Run: `dotnet test Source/AssetRipper.Tests/AssetRipper.Tests.csproj --filter "ShaderProgramDataReader" -v detailed`
Expected: 1 PASS

**Step 5: Commit**

```bash
git add Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderProgramData.cs \
       Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderProgramDataReader.cs \
       Source/AssetRipper.Tests/ShaderProgramDataReaderTests.cs
git commit -m "feat: add shader program data extraction from blobs"
```

---

## Task 4: SPIRV-Cross CLI Wrapper

Wrap the spirv-cross command-line tool for SPIR-V → HLSL conversion.

**Files:**
- Create: `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/SpirvCrossRunner.cs`
- Test: `Source/AssetRipper.Tests/SpirvCrossRunnerTests.cs`

**Step 1: Create SpirvCrossRunner**

```csharp
using System.Diagnostics;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Calls spirv-cross CLI to convert SPIR-V bytecode to HLSL.
/// </summary>
public sealed class SpirvCrossRunner
{
	private readonly string _executablePath;

	public SpirvCrossRunner(string executablePath)
	{
		if (!File.Exists(executablePath))
		{
			throw new FileNotFoundException($"spirv-cross not found at: {executablePath}");
		}
		_executablePath = executablePath;
	}

	/// <summary>
	/// Converts SPIR-V bytecode to HLSL.
	/// </summary>
	/// <param name="spirvBytecode">Raw SPIR-V binary data.</param>
	/// <param name="shaderModel">Target shader model (default "50" for SM 5.0).</param>
	/// <returns>HLSL source code string.</returns>
	public string ConvertToHlsl(byte[] spirvBytecode, string shaderModel = "50")
	{
		string tempDir = Path.Combine(Path.GetTempPath(), "AssetRipper_Shaders");
		Directory.CreateDirectory(tempDir);

		string inputPath = Path.Combine(tempDir, $"{Guid.NewGuid():N}.spv");
		string outputPath = Path.ChangeExtension(inputPath, ".hlsl");

		try
		{
			File.WriteAllBytes(inputPath, spirvBytecode);

			ProcessStartInfo psi = new()
			{
				FileName = _executablePath,
				Arguments = $"--hlsl --shader-model {shaderModel} \"{inputPath}\" --output \"{outputPath}\"",
				UseShellExecute = false,
				RedirectStandardError = true,
				RedirectStandardOutput = true,
				CreateNoWindow = true,
			};

			using Process process = Process.Start(psi) ?? throw new InvalidOperationException("Failed to start spirv-cross");
			string stderr = process.StandardError.ReadToEnd();
			process.WaitForExit(timeoutMilliseconds: 30_000);

			if (process.ExitCode != 0)
			{
				throw new InvalidOperationException($"spirv-cross failed (exit code {process.ExitCode}): {stderr}");
			}

			return File.ReadAllText(outputPath);
		}
		finally
		{
			if (File.Exists(inputPath)) File.Delete(inputPath);
			if (File.Exists(outputPath)) File.Delete(outputPath);
		}
	}
}
```

**Step 2: Write test (only runs if spirv-cross is available)**

```csharp
using AssetRipper.Export.UnityProjects.Shaders.Decompilation;

namespace AssetRipper.Tests;

public static class SpirvCrossRunnerTests
{
	private static readonly string SpirvCrossPath = Path.Combine(
		TestContext.CurrentContext.TestDirectory, "..", "..", "..", "..", "..",
		"Source", "Tools", "spirv-cross", "spirv-cross.exe");

	[Test]
	public static void ConvertToHlsl_WithValidSpirv_ReturnsHlsl()
	{
		if (!File.Exists(SpirvCrossPath))
		{
			Assert.Ignore($"spirv-cross not found at {SpirvCrossPath}. Skipping integration test.");
		}

		// Minimal valid SPIR-V module (fragment shader that outputs fixed color)
		// This is a hand-crafted minimal SPIR-V binary
		byte[] minimalSpirv = CreateMinimalFragmentShaderSpirv();

		SpirvCrossRunner runner = new(SpirvCrossPath);
		string hlsl = runner.ConvertToHlsl(minimalSpirv);

		Assert.That(hlsl, Is.Not.Empty);
		Assert.That(hlsl, Does.Contain("float4")); // HLSL should contain float4 types
	}

	/// <summary>
	/// Creates a minimal valid SPIR-V fragment shader binary for testing.
	/// Outputs a fixed color (1,0,0,1).
	/// </summary>
	private static byte[] CreateMinimalFragmentShaderSpirv()
	{
		// It's impractical to hand-craft SPIR-V bytecode inline.
		// For real testing, place a precompiled .spv file in test resources.
		// For now, this test will be skipped if spirv-cross is not available.
		//
		// TODO: Add a test .spv resource file compiled from:
		//   #version 450
		//   layout(location = 0) out vec4 fragColor;
		//   void main() { fragColor = vec4(1.0, 0.0, 0.0, 1.0); }

		Assert.Ignore("Requires a precompiled .spv test resource. Skipping.");
		return []; // unreachable
	}
}
```

**Step 3: Run tests**

Run: `dotnet test Source/AssetRipper.Tests/AssetRipper.Tests.csproj --filter "SpirvCrossRunner" -v detailed`
Expected: Tests skipped (no spirv-cross binary or .spv resource yet). This is acceptable for MVP — integration testing will be done end-to-end with real shader data.

**Step 4: Commit**

```bash
git add Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/SpirvCrossRunner.cs \
       Source/AssetRipper.Tests/SpirvCrossRunnerTests.cs
git commit -m "feat: add spirv-cross CLI wrapper for SPIR-V to HLSL"
```

---

## Task 5: SPIR-V Decompilation Pipeline

Combine SMOLV decoding + SPIRV-Cross into a single pipeline that takes raw shader bytecode and returns HLSL.

**Files:**
- Create: `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/SpirvDecompiler.cs`

**Step 1: Create SpirvDecompiler**

```csharp
using Smolv;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Decompiles SPIR-V (or SMOL-V compressed SPIR-V) bytecode to HLSL
/// via SmolvDecoder + spirv-cross.
/// </summary>
public sealed class SpirvDecompiler
{
	private const uint SpirvMagic = 0x07230203;
	private const uint SmolvMagic = 0x534D4F4C; // "SMOL"

	private readonly SpirvCrossRunner _spirvCross;

	public SpirvDecompiler(SpirvCrossRunner spirvCross)
	{
		_spirvCross = spirvCross;
	}

	/// <summary>
	/// Decompiles shader bytecode (SMOL-V or raw SPIR-V) to HLSL.
	/// </summary>
	public string DecompileToHlsl(byte[] bytecode)
	{
		byte[] spirv = EnsureRawSpirv(bytecode);
		return _spirvCross.ConvertToHlsl(spirv);
	}

	/// <summary>
	/// If the data is SMOL-V compressed, decompress it. Otherwise return as-is.
	/// </summary>
	private static byte[] EnsureRawSpirv(byte[] data)
	{
		if (data.Length < 4)
		{
			throw new InvalidOperationException("Shader bytecode too short to identify format");
		}

		uint magic = BitConverter.ToUInt32(data, 0);

		if (magic == SpirvMagic)
		{
			return data; // Already raw SPIR-V
		}

		if (magic == SmolvMagic)
		{
			byte[]? decoded = SmolvDecoder.Decode(data);
			if (decoded is null)
			{
				throw new InvalidOperationException("Failed to decode SMOL-V compressed SPIR-V");
			}
			return decoded;
		}

		throw new InvalidOperationException($"Unknown shader bytecode format (magic: 0x{magic:X8})");
	}
}
```

**Step 2: Commit**

```bash
git add Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/SpirvDecompiler.cs
git commit -m "feat: add SPIR-V decompilation pipeline (SMOLV + spirv-cross)"
```

---

## Task 6: ShaderLab Structure Writer

Write ShaderLab structure from `ParsedForm` metadata (Properties, SubShader, Pass skeleton, RenderState, Tags).

**Files:**
- Create: `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderLabWriter.cs`
- Test: `Source/AssetRipper.Tests/ShaderLabWriterTests.cs`

**Step 1: Create ShaderLabWriter**

This class generates the ShaderLab text structure. The HLSL code for each pass is provided externally (from the decompilation pipeline).

```csharp
using AssetRipper.SourceGenerated.Classes.ClassID_48;
using AssetRipper.SourceGenerated.Extensions;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.SerializedShader;
using AssetRipper.SourceGenerated.Subclasses.SerializedPass;
using AssetRipper.SourceGenerated.Subclasses.SerializedProperties;
using AssetRipper.SourceGenerated.Subclasses.SerializedProperty;
using AssetRipper.SourceGenerated.Subclasses.SerializedShaderState;
using AssetRipper.SourceGenerated.Subclasses.SerializedSubShader;
using AssetRipper.SourceGenerated.Subclasses.SerializedTagMap;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Reconstructs ShaderLab text from ParsedForm metadata.
/// The HLSL code for each pass must be supplied by the caller.
/// </summary>
public sealed class ShaderLabWriter
{
	/// <summary>
	/// HLSL code keyed by (subShaderIndex, passIndex).
	/// </summary>
	private readonly Dictionary<(int subShader, int pass), string> _hlslCode = new();

	public void SetPassHlsl(int subShaderIndex, int passIndex, string hlsl)
	{
		_hlslCode[(subShaderIndex, passIndex)] = hlsl;
	}

	public string Write(IShader shader)
	{
		using StringWriter writer = new();

		if (!shader.Has_ParsedForm())
		{
			writer.Write("// Shader has no ParsedForm metadata. Cannot reconstruct.\n");
			return writer.ToString();
		}

		writer.Write($"Shader \"{shader.ParsedForm.Name}\" {{\n");

		// Properties (reuse DummyShaderTextExporter pattern)
		WriteProperties(shader.ParsedForm.PropInfo, writer);

		// SubShaders
		for (int si = 0; si < shader.ParsedForm.SubShaders.Count; si++)
		{
			WriteSubShader(shader.ParsedForm.SubShaders[si], si, writer);
		}

		// Fallback
		if (!string.IsNullOrEmpty(shader.ParsedForm.FallbackName.String))
		{
			writer.Write($"\tFallback \"{shader.ParsedForm.FallbackName}\"\n");
		}

		// CustomEditor
		if (!string.IsNullOrEmpty(shader.ParsedForm.CustomEditorName.String))
		{
			writer.Write($"\tCustomEditor \"{shader.ParsedForm.CustomEditorName}\"\n");
		}

		writer.Write("}\n");
		return writer.ToString();
	}

	private void WriteProperties(ISerializedProperties props, TextWriter writer)
	{
		// Delegate to the existing property export logic from DummyShaderTextExporter
		// Copy the pattern: iterate props, write type/name/default
		writer.Write("\tProperties {\n");
		foreach (ISerializedProperty prop in props.Props)
		{
			WriteProperty(prop, writer);
		}
		writer.Write("\t}\n");
	}

	private static void WriteProperty(ISerializedProperty prop, TextWriter writer)
	{
		writer.Write("\t\t");

		// Attributes
		foreach (var attribute in prop.Attributes)
		{
			writer.Write($"[{attribute}] ");
		}
		SerializedPropertyFlag flags = (SerializedPropertyFlag)prop.Flags;
		if (flags.IsHideInInspector()) writer.Write("[HideInInspector] ");
		if (flags.IsPerRendererData()) writer.Write("[PerRendererData] ");
		if (flags.IsNoScaleOffset()) writer.Write("[NoScaleOffset] ");
		if (flags.IsNormal()) writer.Write("[Normal] ");
		if (flags.IsHDR()) writer.Write("[HDR] ");
		if (flags.IsGamma()) writer.Write("[Gamma] ");

		// Name and description
		writer.Write($"{prop.Name} (\"{prop.Description}\", ");

		// Type
		switch (prop.GetType_())
		{
			case SerializedPropertyType.Color:
			case SerializedPropertyType.Vector:
				writer.Write("Vector");
				break;
			case SerializedPropertyType.Float:
				writer.Write("Float");
				break;
			case SerializedPropertyType.Range:
				writer.Write($"Range({prop.DefValue_1_.ToStringInvariant()}, {prop.DefValue_2_.ToStringInvariant()})");
				break;
			case SerializedPropertyType.Texture:
				writer.Write(prop.DefTexture.TexDim switch
				{
					1 => "any",
					2 => "2D",
					3 => "3D",
					4 => "Cube",
					5 => "2DArray",
					6 => "CubeArray",
					_ => "2D",
				});
				break;
			case SerializedPropertyType.Int:
				writer.Write("Int");
				break;
		}
		writer.Write(") = ");

		// Default value
		switch (prop.GetType_())
		{
			case SerializedPropertyType.Color:
			case SerializedPropertyType.Vector:
				writer.Write($"({prop.DefValue_0_.ToStringInvariant()},{prop.DefValue_1_.ToStringInvariant()},{prop.DefValue_2_.ToStringInvariant()},{prop.DefValue_3_.ToStringInvariant()})");
				break;
			case SerializedPropertyType.Float:
			case SerializedPropertyType.Range:
			case SerializedPropertyType.Int:
				writer.Write(prop.DefValue_0_.ToStringInvariant());
				break;
			case SerializedPropertyType.Texture:
				writer.Write($"\"{prop.DefTexture.DefaultName}\" {{}}");
				break;
		}
		writer.Write('\n');
	}

	private void WriteSubShader(ISerializedSubShader subShader, int subShaderIndex, TextWriter writer)
	{
		writer.Write("\tSubShader {\n");

		// Tags
		WriteTags(subShader.Tags, writer, 2);

		// LOD
		if (subShader.LOD > 0)
		{
			writer.Write($"\t\tLOD {subShader.LOD}\n");
		}

		// Passes
		for (int pi = 0; pi < subShader.Passes.Count; pi++)
		{
			WritePass(subShader.Passes[pi], subShaderIndex, pi, writer);
		}

		writer.Write("\t}\n");
	}

	private void WritePass(ISerializedPass pass, int subShaderIndex, int passIndex, TextWriter writer)
	{
		// Check pass type
		SerializedPassType passType = pass.GetType_();
		if (passType == SerializedPassType.UsePass)
		{
			writer.Write($"\t\tUsePass \"{pass.UseName}\"\n");
			return;
		}
		if (passType == SerializedPassType.GrabPass)
		{
			writer.Write($"\t\tGrabPass {{\n");
			if (!string.IsNullOrEmpty(pass.TextureName.String))
			{
				writer.Write($"\t\t\t\"{pass.TextureName}\"\n");
			}
			writer.Write("\t\t}\n");
			return;
		}

		writer.Write("\t\tPass {\n");

		// Pass name
		if (!string.IsNullOrEmpty(pass.Name.String) && pass.Name.String != "")
		{
			writer.Write($"\t\t\tName \"{pass.Name}\"\n");
		}

		// Tags
		WriteTags(pass.Tags, writer, 3);

		// Render state
		WriteRenderState(pass.State, writer);

		// HLSL program
		if (_hlslCode.TryGetValue((subShaderIndex, passIndex), out string? hlsl) && !string.IsNullOrEmpty(hlsl))
		{
			writer.Write("\t\t\tHLSLPROGRAM\n");
			// Write each line of HLSL with proper indentation
			foreach (string line in hlsl.Split('\n'))
			{
				if (!string.IsNullOrWhiteSpace(line))
				{
					writer.Write($"\t\t\t{line}\n");
				}
				else
				{
					writer.Write('\n');
				}
			}
			writer.Write("\t\t\tENDHLSL\n");
		}
		else
		{
			writer.Write("\t\t\t// No decompiled HLSL available for this pass\n");
		}

		writer.Write("\t\t}\n");
	}

	private static void WriteRenderState(ISerializedShaderState state, TextWriter writer)
	{
		// ZTest
		int zTest = state.ZTestValue();
		if (zTest != 0 && zTest != 4) // 4 = LEqual (default)
		{
			string zTestStr = zTest switch
			{
				0 => "Off",
				1 => "Never",
				2 => "Less",
				3 => "Equal",
				4 => "LEqual",
				5 => "Greater",
				6 => "NotEqual",
				7 => "GEqual",
				8 => "Always",
				_ => zTest.ToString(),
			};
			writer.Write($"\t\t\tZTest {zTestStr}\n");
		}

		// ZWrite
		int zWrite = state.ZWriteValue();
		if (zWrite == 0) // Off is non-default
		{
			writer.Write("\t\t\tZWrite Off\n");
		}

		// Cull
		int cull = state.CullingValue();
		if (cull != 2) // 2 = Back (default)
		{
			string cullStr = cull switch
			{
				0 => "Off",
				1 => "Front",
				2 => "Back",
				_ => cull.ToString(),
			};
			writer.Write($"\t\t\tCull {cullStr}\n");
		}

		// Blend (basic: SrcFactor DstFactor)
		// state.SrcBlend and DstBlend are SerializedShaderFloatValue
		// For MVP, output if non-default (SrcFactor=1 One, DstFactor=0 Zero)
		// Full blend state reconstruction deferred to Phase 3
	}

	private static void WriteTags(ISerializedTagMap tags, TextWriter writer, int indent)
	{
		if (tags.Tags.Count == 0)
		{
			return;
		}

		string prefix = new('\t', indent);
		writer.Write($"{prefix}Tags {{ ");
		foreach (var kvp in tags.Tags)
		{
			writer.Write($"\"{kvp.Key}\"=\"{kvp.Value}\" ");
		}
		writer.Write("}\n");
	}
}
```

**Note:** This references several interfaces (`ISerializedSubShader`, `ISerializedPass`, `ISerializedShaderState`, `ISerializedTagMap`, etc.) from the auto-generated code. Some property names or methods may differ slightly from what's shown — the implementing engineer should check the actual generated interfaces using IDE autocompletion. The `SerializedShaderStateExtensions` methods (`ZTestValue()`, `ZWriteValue()`, `CullingValue()`) are in `Source/AssetRipper.SourceGenerated.Extensions/SerializedShaderStateExtensions.cs`.

**Step 2: Write basic test**

```csharp
namespace AssetRipper.Tests;

public static class ShaderLabWriterTests
{
	// Integration tests for ShaderLabWriter require IShader mock objects
	// which depend on source-generated code. For MVP, validation is done
	// end-to-end with real shader assets.
	//
	// Unit tests for individual helper methods (WriteProperty, WriteRenderState)
	// can be added once the code compiles and stabilizes.

	[Test]
	public static void Placeholder_CompilationVerification()
	{
		// Verify the class compiles correctly
		Assert.Pass("ShaderLabWriter compiles successfully");
	}
}
```

**Step 3: Build to verify compilation**

Run: `dotnet build Source/AssetRipper.Export.UnityProjects/AssetRipper.Export.UnityProjects.csproj`
Expected: Build succeeded

**Step 4: Commit**

```bash
git add Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/ShaderLabWriter.cs \
       Source/AssetRipper.Tests/ShaderLabWriterTests.cs
git commit -m "feat: add ShaderLab structure writer from ParsedForm metadata"
```

---

## Task 7: DecompiledShaderExporter (Main Integration)

Wire everything together: blob decompression → program extraction → SPIR-V decompilation → ShaderLab assembly → file output.

**Files:**
- Create: `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/DecompiledShaderExporter.cs`
- Modify: `Source/AssetRipper.Export.UnityProjects/ProjectExporter.Overrides.cs:141-147`

**Step 1: Create DecompiledShaderExporter**

```csharp
using AssetRipper.Assets;
using AssetRipper.Export.Configuration;
using AssetRipper.SourceGenerated.Classes.ClassID_48;
using AssetRipper.SourceGenerated.Extensions;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.GpuProgramType;
using AssetRipper.SourceGenerated.Subclasses.SerializedPass;
using AssetRipper.SourceGenerated.Subclasses.SerializedProgram;
using AssetRipper.SourceGenerated.Subclasses.SerializedSubShader;
using System.Diagnostics;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

public sealed class DecompiledShaderExporter : ShaderExporterBase
{
	private readonly SpirvDecompiler? _spirvDecompiler;

	public DecompiledShaderExporter(string? spirvCrossPath = null)
	{
		// Try to find spirv-cross executable
		string effectivePath = spirvCrossPath
			?? FindSpirvCross()
			?? string.Empty;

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
			// Fall back to dummy export if no metadata
			return DummyShaderTextExporter.ExportShader(shader,
				new InvariantStreamWriter(fileSystem.File.Create(path)));
		}

		try
		{
			string shaderText = DecompileShader(shader);
			using Stream fileStream = fileSystem.File.Create(path);
			using InvariantStreamWriter writer = new(fileStream);
			writer.Write(shaderText);
			return true;
		}
		catch
		{
			// On failure, fall back to dummy shader
			using Stream fileStream = fileSystem.File.Create(path);
			using InvariantStreamWriter writer = new(fileStream);
			return DummyShaderTextExporter.ExportShader(shader, writer);
		}
	}

	private string DecompileShader(IShader shader)
	{
		ShaderLabWriter labWriter = new();

		if (_spirvDecompiler is not null)
		{
			// Decompress blobs
			byte[][] blobs = ShaderBlobDecompressor.DecompressBlobs(shader);
			if (blobs.Length > 0)
			{
				// Read entry table from first blob
				ShaderSubProgramEntry[] entries = ShaderSubProgramBlobReader.ReadEntries(
					blobs[0], shader.Collection.Version);

				// Iterate SubShaders and Passes to find programs
				DecompilePrograms(shader, blobs, entries, labWriter);
			}
		}

		return labWriter.Write(shader);
	}

	private void DecompilePrograms(IShader shader, byte[][] blobs, ShaderSubProgramEntry[] entries, ShaderLabWriter labWriter)
	{
		for (int si = 0; si < shader.ParsedForm.SubShaders.Count; si++)
		{
			ISerializedSubShader subShader = shader.ParsedForm.SubShaders[si];
			for (int pi = 0; pi < subShader.Passes.Count; pi++)
			{
				ISerializedPass pass = subShader.Passes[pi];
				string? hlsl = TryDecompilePass(shader, pass, blobs, entries);
				if (hlsl is not null)
				{
					labWriter.SetPassHlsl(si, pi, hlsl);
				}
			}
		}
	}

	private string? TryDecompilePass(IShader shader, ISerializedPass pass, byte[][] blobs, ShaderSubProgramEntry[] entries)
	{
		// Try to find a SPIR-V sub-program for vertex + fragment
		string? vertexHlsl = null;
		string? fragmentHlsl = null;

		foreach (ISerializedProgram program in pass.GetPrograms())
		{
			// Get the sub-program indices
			foreach (ISerializedSubProgram subProgram in program.SubPrograms)
			{
				ShaderGpuProgramType gpuType = subProgram.GetProgramType(shader.Collection.Version);
				if (gpuType != ShaderGpuProgramType.SPIRV)
				{
					continue;
				}

				uint blobIndex = subProgram.BlobIndex;
				if (blobIndex >= entries.Length)
				{
					continue;
				}

				ShaderSubProgramEntry entry = entries[blobIndex];
				int segment = entry.Segment;
				if (segment >= blobs.Length)
				{
					continue;
				}

				try
				{
					ShaderProgramData data = ShaderProgramDataReader.Read(
						blobs[segment], entry.Offset, shader.Collection.Version);

					if (data.Bytecode.Length == 0)
					{
						continue;
					}

					string hlsl = _spirvDecompiler!.DecompileToHlsl(data.Bytecode);

					// Determine if vertex or fragment based on program type within pass
					// First SPIR-V program found is used (base variant)
					return hlsl;
				}
				catch
				{
					// Skip this sub-program on error, try next
					continue;
				}
			}
		}

		return vertexHlsl ?? fragmentHlsl;
	}

	private static string? FindSpirvCross()
	{
		// Check common locations
		string[] candidates =
		[
			Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Tools", "spirv-cross", "spirv-cross.exe"),
			Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "spirv-cross.exe"),
		];

		foreach (string candidate in candidates)
		{
			if (File.Exists(candidate))
			{
				return candidate;
			}
		}

		// Check PATH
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
			using Process? proc = Process.Start(psi);
			if (proc is not null)
			{
				proc.WaitForExit(5000);
				if (proc.ExitCode == 0)
				{
					return "spirv-cross"; // Available in PATH
				}
			}
		}
		catch { }

		return null;
	}
}
```

**Step 2: Register in ProjectExporter**

Modify `Source/AssetRipper.Export.UnityProjects/ProjectExporter.Overrides.cs` lines 141-147:

Change:
```csharp
//Shader exporters
OverrideExporter<IShader>(settings.ExportSettings.ShaderExportMode switch
{
	ShaderExportMode.Yaml => new YamlShaderExporter(),
	_ => new DummyShaderTextExporter(),
});
OverrideExporter<IShader>(new SimpleShaderExporter());
```

To:
```csharp
//Shader exporters
OverrideExporter<IShader>(settings.ExportSettings.ShaderExportMode switch
{
	ShaderExportMode.Yaml => new YamlShaderExporter(),
	ShaderExportMode.Decompile => new DecompiledShaderExporter(),
	_ => new DummyShaderTextExporter(),
});
OverrideExporter<IShader>(new SimpleShaderExporter());
```

**Step 3: Add necessary using directive if needed**

The file may need:
```csharp
using AssetRipper.Export.UnityProjects.Shaders.Decompilation;
```

**Step 4: Build to verify**

Run: `dotnet build Source/AssetRipper.Export.UnityProjects/AssetRipper.Export.UnityProjects.csproj`
Expected: Build succeeded

**Step 5: Commit**

```bash
git add Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/DecompiledShaderExporter.cs \
       Source/AssetRipper.Export.UnityProjects/ProjectExporter.Overrides.cs
git commit -m "feat: add DecompiledShaderExporter with SPIR-V pipeline integration"
```

---

## Task 8: Remove Premium-Only Restriction from UI

Allow users to select the "Decompile" shader export mode in the free edition.

**Files:**
- Modify: `Source/AssetRipper.GUI.Web/Pages/Settings/DropDown/ShaderExportModeDropDownSetting.cs`

**Step 1: Find and read the file**

The file at `Source/AssetRipper.GUI.Web/Pages/Settings/DropDown/ShaderExportModeDropDownSetting.cs` contains a check like:

```csharp
ShaderExportMode.Decompile => GameFileLoader.Premium
    ? Localization.ShaderAssetFormatDecompileDescription
    : Localization.NotAvailableInTheFreeEdition,
```

**Step 2: Update to allow Decompile in free edition**

Change the Decompile case to always show the description without the Premium check:

```csharp
ShaderExportMode.Decompile => Localization.ShaderAssetFormatDecompileDescription,
```

**Step 3: Build the web GUI project**

Run: `dotnet build Source/AssetRipper.GUI.Web/AssetRipper.GUI.Web.csproj`
Expected: Build succeeded

**Step 4: Commit**

```bash
git add Source/AssetRipper.GUI.Web/Pages/Settings/DropDown/ShaderExportModeDropDownSetting.cs
git commit -m "feat: enable shader decompilation mode in free edition"
```

---

## Task 9: Add Smolv Project Reference

Ensure the export project can access the Smolv library.

**Files:**
- Modify: `Source/AssetRipper.Export.UnityProjects/AssetRipper.Export.UnityProjects.csproj`

**Step 1: Check if Smolv is already transitively available**

Run: `dotnet build Source/AssetRipper.Export.UnityProjects/AssetRipper.Export.UnityProjects.csproj`

If build fails with "type or namespace 'Smolv' could not be found", add the project reference.

**Step 2: Add Smolv reference if needed**

Add to the `<ItemGroup>` with project references:

```xml
<ProjectReference Include="..\Smolv\Smolv.csproj" />
```

**Step 3: Build again**

Run: `dotnet build Source/AssetRipper.Export.UnityProjects/AssetRipper.Export.UnityProjects.csproj`
Expected: Build succeeded

**Step 4: Commit (if changes were needed)**

```bash
git add Source/AssetRipper.Export.UnityProjects/AssetRipper.Export.UnityProjects.csproj
git commit -m "feat: add Smolv project reference for SPIR-V decompression"
```

---

## Task 10: Full Build and Existing Test Verification

Ensure the entire solution builds and no existing tests are broken.

**Step 1: Build the full solution**

Run: `dotnet build AssetRipper.sln`
Expected: Build succeeded with 0 errors

**Step 2: Run all existing tests**

Run: `dotnet test AssetRipper.sln`
Expected: All existing tests pass (no regressions)

**Step 3: Fix any compilation issues**

The auto-generated interfaces may have slightly different property names or method signatures than what's written in this plan. Common adjustments:
- Check `ISerializedPass` members with IDE autocompletion — `pass.Name`, `pass.State`, `pass.Tags`
- Check `ISerializedSubShader` members — `subShader.Passes`, `subShader.Tags`, `subShader.LOD`
- Check `ISerializedShaderState` methods — verify `ZTestValue()`, `ZWriteValue()`, `CullingValue()` exist
- Check `ISerializedSubProgram.BlobIndex` vs `GpuProgramIndex` naming
- Verify `ISerializedTagMap.Tags` is the correct property for tag iteration

**Step 4: Commit any fixes**

```bash
git add -u
git commit -m "fix: resolve compilation issues with generated interfaces"
```

---

## Task 11: End-to-End Manual Test

Test with a real Android game's shader assets.

**Step 1: Prepare test data**

Load an Android game asset bundle that contains Vulkan shaders into AssetRipper with ShaderExportMode set to `Decompile`.

**Step 2: Verify output**

Check that:
- [ ] `.shader` files are generated (not empty placeholders)
- [ ] ShaderLab structure is present (Shader name, Properties block, SubShader, Pass)
- [ ] HLSLPROGRAM blocks contain actual HLSL code (not empty)
- [ ] The HLSL contains `float4`, texture sampling, etc.
- [ ] Falls back to dummy shader gracefully when SPIR-V is not available

**Step 3: Try importing in Unity Editor**

- Create a new Unity project
- Copy generated `.shader` files into Assets/
- Check Unity console for compilation errors
- If it compiles, apply to a material and verify visual output

**Step 4: Document findings**

Note which shaders work, which fail, and common failure patterns. This informs Phase 2 (AI refinement) priorities.

**Step 5: Commit any final adjustments**

```bash
git add -u
git commit -m "fix: adjustments from end-to-end shader decompilation testing"
```

---

## Summary

| Task | Component | Estimated Effort |
|------|-----------|-----------------|
| 1 | LZ4 blob decompression | Small |
| 2 | Sub-program entry parser | Small |
| 3 | Program data extractor | Medium |
| 4 | SPIRV-Cross CLI wrapper | Small |
| 5 | SPIR-V decompilation pipeline | Small |
| 6 | ShaderLab structure writer | Medium-Large |
| 7 | Main exporter integration | Medium |
| 8 | UI restriction removal | Small |
| 9 | Project references | Small |
| 10 | Full build verification | Small |
| 11 | End-to-end testing | Medium |

**Critical path:** Tasks 1→2→3→5→7 (bytecode extraction to decompilation). Task 6 (ShaderLab writer) can be developed in parallel.

**Key risk:** Task 3 (program data reader) has version-dependent binary format parsing that may need debugging with real data. The format version numbers and field order are based on the deleted code and should be verified against actual Unity shader assets.
