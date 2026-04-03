using AssetRipper.Export.UnityProjects.Shaders.Decompilation;
using AssetRipper.Primitives;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.GpuProgramType;

namespace AssetRipper.Tests;

public static class ShaderProgramDataReaderTests
{
	[Test]
	public static void Read_ParsesSpirvProgramType()
	{
		UnityVersion version = new UnityVersion(2021, 3, 0);
		byte[] fakeBytecode = [0x03, 0x02, 0x23, 0x07]; // SPIR-V magic (little-endian)

		byte[] blob = WriteFakeProgramData(
			programVersion: 202012090,
			programType: 25, // SPIRV
			bytecode: fakeBytecode,
			hasTempRegister: true,
			mergedKeywords: true);

		ShaderProgramData result = ShaderProgramDataReader.Read(blob, 0, version);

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
		w.Write(bytecode.Length);
		w.Write(bytecode);
		while (ms.Position % 4 != 0) w.Write((byte)0);
		return ms.ToArray();
	}
}
