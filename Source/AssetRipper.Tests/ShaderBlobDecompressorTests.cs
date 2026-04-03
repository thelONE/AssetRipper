using AssetRipper.Export.UnityProjects.Shaders.Decompilation;
using K4os.Compression.LZ4;

namespace AssetRipper.Tests;

public static class ShaderBlobDecompressorTests
{
	[Test]
	public static void DecompressBlob_RoundTrips()
	{
		byte[] original = new byte[256];
		Random.Shared.NextBytes(original);
		byte[] compressed = new byte[LZ4Codec.MaximumOutputSize(original.Length)];
		int compressedSize = LZ4Codec.Encode(original, compressed);

		byte[] result = ShaderBlobDecompressor.DecompressBlob(
			compressed, 0, (uint)compressedSize, (uint)original.Length);

		Assert.That(result, Is.EqualTo(original));
	}

	[Test]
	public static void DecompressBlob_WithOffset_Works()
	{
		byte[] original = new byte[128];
		Random.Shared.NextBytes(original);
		byte[] compressed = new byte[LZ4Codec.MaximumOutputSize(original.Length)];
		int compressedSize = LZ4Codec.Encode(original, compressed);

		byte[] withPadding = new byte[16 + compressedSize];
		Array.Copy(compressed, 0, withPadding, 16, compressedSize);

		byte[] result = ShaderBlobDecompressor.DecompressBlob(
			withPadding, 16, (uint)compressedSize, (uint)original.Length);

		Assert.That(result, Is.EqualTo(original));
	}
}
