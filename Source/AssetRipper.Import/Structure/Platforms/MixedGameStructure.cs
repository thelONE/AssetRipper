using AssetRipper.Import.Logging;
using AssetRipper.Import.Structure.Assembly;
using AssetRipper.Import.Structure.Assembly.Managers;
using AssetRipper.IO.Files;
using AssetRipper.IO.Files.Streams;

namespace AssetRipper.Import.Structure.Platforms;

public sealed class MixedGameStructure : PlatformGameStructure
{
	public MixedGameStructure(IEnumerable<string> paths, FileSystem fileSystem) : base(fileSystem)
	{
		HashSet<string> dataPaths = [];
		foreach (string path in SelectUniquePaths(paths))
		{
			if (MultiFileStream.Exists(path, FileSystem))
			{
				string name = MultiFileStream.GetFileName(path);
				AddFile(Files, name, path);
				string directory = FileSystem.Path.GetDirectoryName(path) ?? throw new Exception("Could not get directory name");
				dataPaths.Add(directory);
			}
			else if (FileSystem.Directory.Exists(path))
			{
				CollectFromDirectory(path, Files, Assemblies, dataPaths);
			}
			else
			{
				throw new Exception($"Neither file nor directory at '{path}' exists");
			}
		}

		DataPaths = dataPaths.ToArray();
		Name = Files.Count == 0 ? string.Empty : Files.First().Key;
		UnityPlayerPath = null;

		// Search for IL2CPP files in all provided paths
		Il2CppGameAssemblyPath = FindIl2CppFile(paths, "libil2cpp.so");
		Il2CppMetaDataPath = FindIl2CppFile(paths, "global-metadata.dat");

		// Derive GameDataPath from metadata path if found
		// Path structure: .../Data/Managed/Metadata/global-metadata.dat
		// GameDataPath should be: .../Data
		if (!string.IsNullOrEmpty(Il2CppMetaDataPath))
		{
			string? metadataDir = FileSystem.Path.GetDirectoryName(Il2CppMetaDataPath);  // Metadata
			string? managedDir = metadataDir != null ? FileSystem.Path.GetDirectoryName(metadataDir) : null;  // Managed
			GameDataPath = managedDir != null ? FileSystem.Path.GetDirectoryName(managedDir) : null;  // Data
			ManagedPath = managedDir;
			Version = GameDataPath != null ? GetUnityVersionFromDataDirectory(GameDataPath) : null;
		}
		else
		{
			GameDataPath = null;
			ManagedPath = null;
			Version = null;
		}

		if (HasIl2CppFiles())
		{
			Backend = ScriptingBackend.IL2Cpp;
		}
		else if (Assemblies.Count > 0)
		{
			Backend = ScriptingBackend.Mono;
		}
		else
		{
			Backend = ScriptingBackend.Unknown;
		}
	}

	private static IEnumerable<string> SelectUniquePaths(IEnumerable<string> paths)
	{
		return paths.Select(t => MultiFileStream.GetFilePath(t)).Distinct();
	}

	private void CollectFromDirectory(string root, List<KeyValuePair<string, string>> files, Dictionary<string, string> assemblies, ISet<string> dataPaths)
	{
		int count = files.Count;
		CollectSerializedGameFiles(root, files);
		CollectWebFiles(root, files);
		CollectAssetBundles(root, files);
		CollectAssembliesSafe(root, assemblies);
		if (files.Count != count)
		{
			dataPaths.Add(root);
		}

		foreach (string subDirectory in FileSystem.Directory.EnumerateDirectories(root))
		{
			CollectFromDirectory(subDirectory, files, assemblies, dataPaths);
		}
	}

	private void CollectWebFiles(string root, List<KeyValuePair<string, string>> files)
	{
		foreach (string levelFile in FileSystem.Directory.EnumerateFiles(root))
		{
			string extension = FileSystem.Path.GetExtension(levelFile);
			switch (extension)
			{
				case WebGLGameStructure.DataExtension:
				case WebGLGameStructure.DataGzExtension:
					{
						string name = FileSystem.Path.GetFileNameWithoutExtension(levelFile);
						AddFile(files, name, levelFile);
					}
					break;

				case WebGLGameStructure.UnityWebExtension:
					{
						string fileName = FileSystem.Path.GetFileName(levelFile);
						if (fileName.EndsWith(WebGLGameStructure.DataWebExtension, StringComparison.Ordinal))
						{
							string name = fileName.Substring(0, fileName.Length - WebGLGameStructure.DataWebExtension.Length);
							AddFile(files, name, levelFile);
						}
					}
					break;
			}
		}
	}

	/// <summary>
	/// Recursively searches for an IL2CPP file from the given paths.
	/// No assumptions about directory structure - just finds the file wherever it is.
	/// </summary>
	private string? FindIl2CppFile(IEnumerable<string> paths, string fileName)
	{
		foreach (string path in paths)
		{
			if (FileSystem.Directory.Exists(path))
			{
				try
				{
					string? result = FileSystem.Directory.EnumerateFiles(path, fileName, SearchOption.AllDirectories).FirstOrDefault();
					if (result != null)
					{
						return result;
					}
				}
				catch
				{
					// Ignore access errors
				}
			}
		}
		return null;
	}

	private void CollectAssembliesSafe(string root, Dictionary<string, string> assemblies)
	{
		foreach (string file in FileSystem.Directory.EnumerateFiles(root))
		{
			string name = FileSystem.Path.GetFileName(file);
			if (MonoManager.IsMonoAssembly(name))
			{
				if (assemblies.TryGetValue(name, out string? value))
				{
					Logger.Log(LogType.Warning, LogCategory.Import, $"Duplicate assemblies found: '{value}' & '{file}'");
				}
				else
				{
					assemblies.Add(name, file);
				}
			}
		}
	}
}
