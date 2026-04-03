using AssetRipper.Export.UnityProjects.Shaders.Decompilation;
using AssetRipper.Primitives;

namespace AssetRipper.Tests;

public static class ShaderSubProgramBlobReaderTests
{
	[Test]
	public static void ReadEntries_ParsesCountAndOffsets()
	{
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
