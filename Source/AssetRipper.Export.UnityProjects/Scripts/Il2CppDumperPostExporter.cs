using AssetRipper.Export.Configuration;
using AssetRipper.Import.Logging;
using AssetRipper.Import.Structure.Assembly.Managers;
using AssetRipper.Processing;

namespace AssetRipper.Export.UnityProjects.Scripts;

public class Il2CppDumperPostExporter : IPostExporter
{
	public void DoPostExport(GameData gameData, FullConfiguration settings, FileSystem fileSystem)
	{
		if (gameData.AssemblyManager is not IL2CppManager il2CppManager)
		{
			return;
		}

		string? sourcePath = il2CppManager.Il2CppDumperOutputPath;
		if (string.IsNullOrEmpty(sourcePath) || !Directory.Exists(sourcePath))
		{
			return;
		}

		Logger.Info(LogCategory.Export, "Copying Il2CppDumper output...");

		string outputDirectory = fileSystem.Path.Join(settings.AuxiliaryFilesPath, "Il2CppDumper");
		fileSystem.Directory.Create(outputDirectory);

		CopyDirectoryRecursive(sourcePath, outputDirectory, fileSystem);

		Logger.Info(LogCategory.Export, $"Il2CppDumper output saved to: {outputDirectory}");
	}

	private static void CopyDirectoryRecursive(string sourceDir, string destDir, FileSystem fileSystem)
	{
		// Create destination directory
		fileSystem.Directory.Create(destDir);

		// Copy all files
		foreach (string file in Directory.GetFiles(sourceDir))
		{
			string fileName = Path.GetFileName(file);
			string destFile = fileSystem.Path.Join(destDir, fileName);
			File.Copy(file, destFile, overwrite: true);
		}

		// Recursively copy subdirectories
		foreach (string subDir in Directory.GetDirectories(sourceDir))
		{
			string dirName = Path.GetFileName(subDir);
			string destSubDir = fileSystem.Path.Join(destDir, dirName);
			CopyDirectoryRecursive(subDir, destSubDir, fileSystem);
		}
	}
}
