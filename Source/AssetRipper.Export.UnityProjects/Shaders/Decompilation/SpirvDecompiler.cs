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
