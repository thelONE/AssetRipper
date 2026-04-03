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

	public static byte[][] DecompressBlobs(IShader shader)
	{
		if (shader.Has_CompressedLengths_AssetList_AssetList_UInt32())
		{
			AssetList<AssetList<uint>> offsets = shader.Offsets_AssetList_AssetList_UInt32;
			AssetList<AssetList<uint>> compLens = shader.CompressedLengths_AssetList_AssetList_UInt32;
			AssetList<AssetList<uint>> decLens = shader.DecompressedLengths_AssetList_AssetList_UInt32;
			byte[] blob = shader.CompressedBlob;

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
