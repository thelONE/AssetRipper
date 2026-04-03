using AssetRipper.Primitives;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.GpuProgramType;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Reads shader program data (type + bytecode) from a decompressed blob at a given entry offset.
/// Ported from deleted ShaderSubProgram.ReadProgramData() (commit 09221814d).
/// </summary>
public static class ShaderProgramDataReader
{
	private static bool HasStatsTempRegister(UnityVersion version) => version.GreaterThanOrEquals(5, 5);
	private static bool HasLocalKeywords(UnityVersion version) => version.GreaterThanOrEquals(2019);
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

		int programType = reader.ReadInt32();
		ShaderGpuProgramType gpuType = ShaderGpuProgramTypeExtensions.GpuProgramType55Relevant(version)
			? ((ShaderGpuProgramType55)programType).ToGpuProgramType()
			: ((ShaderGpuProgramType53)programType).ToGpuProgramType();

		// Skip stats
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
			globalKeywords = ReadStringArray(reader);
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
		long pos = reader.BaseStream.Position;
		long aligned = (pos + 3) & ~3L;
		if (aligned > pos)
		{
			reader.BaseStream.Position = aligned;
		}
		return System.Text.Encoding.UTF8.GetString(bytes);
	}
}
