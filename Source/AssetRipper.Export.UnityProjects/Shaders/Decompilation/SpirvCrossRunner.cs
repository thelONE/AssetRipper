using System.Diagnostics;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Calls spirv-cross CLI to convert SPIR-V bytecode to HLSL.
/// </summary>
public sealed class SpirvCrossRunner
{
	private readonly string _executablePath;

	public SpirvCrossRunner(string executablePath)
	{
		if (!File.Exists(executablePath))
		{
			throw new FileNotFoundException($"spirv-cross not found at: {executablePath}");
		}
		_executablePath = executablePath;
	}

	/// <summary>
	/// Converts SPIR-V bytecode to HLSL.
	/// </summary>
	public string ConvertToHlsl(byte[] spirvBytecode, string shaderModel = "50")
	{
		string tempDir = Path.Combine(Path.GetTempPath(), "AssetRipper_Shaders");
		Directory.CreateDirectory(tempDir);

		string inputPath = Path.Combine(tempDir, $"{Guid.NewGuid():N}.spv");
		string outputPath = Path.ChangeExtension(inputPath, ".hlsl");

		try
		{
			File.WriteAllBytes(inputPath, spirvBytecode);

			ProcessStartInfo psi = new()
			{
				FileName = _executablePath,
				Arguments = $"--hlsl --shader-model {shaderModel} \"{inputPath}\" --output \"{outputPath}\"",
				UseShellExecute = false,
				RedirectStandardError = true,
				RedirectStandardOutput = true,
				CreateNoWindow = true,
			};

			using Process process = Process.Start(psi) ?? throw new InvalidOperationException("Failed to start spirv-cross");
			string stderr = process.StandardError.ReadToEnd();
			process.WaitForExit(30_000);

			if (process.ExitCode != 0)
			{
				throw new InvalidOperationException($"spirv-cross failed (exit code {process.ExitCode}): {stderr}");
			}

			return File.ReadAllText(outputPath);
		}
		finally
		{
			if (File.Exists(inputPath)) File.Delete(inputPath);
			if (File.Exists(outputPath)) File.Delete(outputPath);
		}
	}
}
