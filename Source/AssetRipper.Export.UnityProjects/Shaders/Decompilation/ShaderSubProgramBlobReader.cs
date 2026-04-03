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
