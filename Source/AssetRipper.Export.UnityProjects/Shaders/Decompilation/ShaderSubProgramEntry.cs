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
