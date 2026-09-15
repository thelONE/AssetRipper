using AsmResolver.DotNet;
using AssetRipper.Import.Configuration;
using AssetRipper.Import.Logging;
using AssetRipper.Import.Structure.Platforms;
using AssetRipper.IO.Files;
using Cpp2IL.Core.Api;
using Cpp2IL.Core.InstructionSets;
using Cpp2IL.Core.Model.Contexts;
using Cpp2IL.Core.OutputFormats;
using Cpp2IL.Core.ProcessingLayers;
using LibCpp2IL;
using System.Diagnostics;
using System.Text;
using Cpp2IlApi = Cpp2IL.Core.Cpp2IlApi;

namespace AssetRipper.Import.Structure.Assembly.Managers;

public sealed class IL2CppManager : BaseManager
{
	static IL2CppManager()
	{
		InstructionSetRegistry.RegisterInstructionSet<X86InstructionSet>(DefaultInstructionSets.X86_32);
		InstructionSetRegistry.RegisterInstructionSet<X86InstructionSet>(DefaultInstructionSets.X86_64);
		InstructionSetRegistry.RegisterInstructionSet<WasmInstructionSet>(DefaultInstructionSets.WASM);
		InstructionSetRegistry.RegisterInstructionSet<ArmV7InstructionSet>(DefaultInstructionSets.ARM_V7);
		bool useNewArm64 = false;
		if (useNewArm64)
		{
			InstructionSetRegistry.RegisterInstructionSet<NewArmV8InstructionSet>(DefaultInstructionSets.ARM_V8);
		}
		else
		{
			InstructionSetRegistry.RegisterInstructionSet<Arm64InstructionSet>(DefaultInstructionSets.ARM_V8);
		}

		LibCpp2IlBinaryRegistry.RegisterBuiltInBinarySupport();
	}

	public static List<Cpp2IlProcessingLayer> DefaultProcessingLayers { get; } =
	[
		new AttributeAnalysisProcessingLayer(),
		new MethodOverrideNameFixer(),
	];

	public static AsmResolverDllOutputFormatDefault DefaultOutputFormat { get; } = new();

	public static List<Cpp2IlProcessingLayer>? RecoveryProcessingLayers { get; set; }

	public static AsmResolverDllOutputFormat? RecoveryOutputFormat { get; set; }

	public static event Action? ClearStaticState;

	public string? GameAssemblyPath { get; private set; }
	public string? UnityPlayerPath { get; private set; }
	public string? GameDataPath { get; private set; }
	public string? MetaDataPath { get; private set; }
	public UnityVersion UnityVersion { get; private set; }
	/// <summary>
	/// The directory containing Il2CppDumper output files (DummyDll, dump.cs, etc.)
	/// </summary>
	public string? Il2CppDumperOutputPath { get; private set; }
	/// <summary>
	/// For when analysis is reimplimented in Cpp2IL.
	/// </summary>
	private readonly ScriptContentLevel contentLevel;
	private readonly Il2CppProcessingMode processingMode;

	private const int MaxSearchDepth = 5;
	private const int Il2CppDumperTimeoutMs = 60000;
	private static readonly string[] Il2CppBinaryNames = ["GameAssembly.dll", "libil2cpp.so"];
	private const string MetadataFileName = "global-metadata.dat";
	private const string Il2CppDumperExeName = "Il2CppDumper.exe";
	private const string Il2CppDumperConfigName = "config.json";
	private const string DummyDllFolderName = "DummyDll";

	public IL2CppManager(Action<string> requestAssemblyCallback, ScriptContentLevel level, Il2CppProcessingMode mode = Il2CppProcessingMode.Auto) : base(requestAssemblyCallback)
	{
		contentLevel = level;
		processingMode = mode;
	}

	public override ScriptingBackend ScriptingBackend => ScriptingBackend.IL2Cpp;

	public override void Initialize(PlatformGameStructure gameStructure)
	{
		string? gameDataPath = gameStructure.GameDataPath;
		if (string.IsNullOrWhiteSpace(gameDataPath))
		{
			throw new ArgumentException($"{nameof(gameStructure.GameDataPath)} cannot be null or whitespace.", nameof(gameStructure));
		}

		GameDataPath = gameDataPath;
		GameAssemblyPath = gameStructure.Il2CppGameAssemblyPath;
		UnityPlayerPath = gameStructure.UnityPlayerPath;
		MetaDataPath = gameStructure.Il2CppMetaDataPath;

		// Fallback search for IL2CPP files if not found by platform structure
		if (string.IsNullOrEmpty(GameAssemblyPath) && gameStructure.RootPath != null)
		{
			GameAssemblyPath = SearchForIl2CppBinary(gameStructure.RootPath, gameStructure.FileSystem);
			if (GameAssemblyPath != null)
			{
				Logger.Info(LogCategory.Import, $"Found IL2CPP binary via search: {GameAssemblyPath}");
			}
		}

		if (string.IsNullOrEmpty(MetaDataPath) && gameStructure.RootPath != null)
		{
			MetaDataPath = SearchForMetadata(gameStructure.RootPath, gameStructure.FileSystem);
			if (MetaDataPath != null)
			{
				Logger.Info(LogCategory.Import, $"Found IL2CPP metadata via search: {MetaDataPath}");
			}
		}

		UnityVersion = gameStructure.Version ?? Cpp2IlApi.DetermineUnityVersion(UnityPlayerPath, GameDataPath);

		if (UnityVersion == default)
		{
			throw new Exception("Could not determine the unity version");
		}
		else
		{
			Logger.Info(LogCategory.Import, $"During Il2Cpp initialization, found Unity version: {UnityVersion}");
		}

		// Determine which processing method to use
		bool useIl2CppDumper = ShouldUseIl2CppDumper();
		Logger.Info(LogCategory.Import, $"IL2CPP processing mode: {processingMode}, using Il2CppDumper: {useIl2CppDumper}");

		if (useIl2CppDumper)
		{
			try
			{
				InitializeWithIl2CppDumper(gameStructure.FileSystem);
			}
			catch (Exception ex)
			{
				if (processingMode == Il2CppProcessingMode.Il2CppDumper)
				{
					// User explicitly requested Il2CppDumper, don't fallback
					throw;
				}

				Logger.Warning(LogCategory.Import, $"Il2CppDumper failed, falling back to Cpp2IL: {ex.Message}");
				InitializeWithCpp2IL();
			}
		}
		else
		{
			InitializeWithCpp2IL();
		}
	}

	private static ApplicationAnalysisContext GetCurrentAppContext()
	{
		return Cpp2IlApi.CurrentAppContext ?? throw new NullReferenceException();
	}

	public override void Load(string filePath, FileSystem fileSystem)
	{
		throw new NotSupportedException();
	}

	public override void Read(Stream stream, string fileName)
	{
		throw new NotSupportedException();
	}

	/// <summary>
	/// Recursively searches for an IL2CPP binary file (GameAssembly.dll or libil2cpp.so).
	/// </summary>
	private static string? SearchForIl2CppBinary(string rootPath, FileSystem fileSystem)
	{
		return SearchFileRecursive(rootPath, Il2CppBinaryNames, fileSystem, MaxSearchDepth);
	}

	/// <summary>
	/// Recursively searches for the IL2CPP metadata file (global-metadata.dat).
	/// </summary>
	private static string? SearchForMetadata(string rootPath, FileSystem fileSystem)
	{
		return SearchFileRecursive(rootPath, [MetadataFileName], fileSystem, MaxSearchDepth);
	}

	/// <summary>
	/// Recursively searches for a file matching any of the given names, up to maxDepth levels.
	/// </summary>
	private static string? SearchFileRecursive(string directory, string[] fileNames, FileSystem fileSystem, int depth)
	{
		if (depth <= 0 || !fileSystem.Directory.Exists(directory))
		{
			return null;
		}

		try
		{
			// Check files in current directory
			foreach (string file in fileSystem.Directory.EnumerateFiles(directory))
			{
				string fileName = fileSystem.Path.GetFileName(file);
				if (fileNames.Any(name => name.Equals(fileName, StringComparison.OrdinalIgnoreCase)))
				{
					return file;
				}
			}

			// Recurse into subdirectories
			foreach (string subDir in fileSystem.Directory.EnumerateDirectories(directory))
			{
				string? result = SearchFileRecursive(subDir, fileNames, fileSystem, depth - 1);
				if (result != null)
				{
					return result;
				}
			}
		}
		catch
		{
			// Ignore access errors
		}

		return null;
	}

	/// <summary>
	/// Determines whether Il2CppDumper should be used based on the processing mode and availability.
	/// </summary>
	private bool ShouldUseIl2CppDumper()
	{
		return processingMode switch
		{
			Il2CppProcessingMode.Il2CppDumper => true,
			Il2CppProcessingMode.Cpp2IL => false,
			Il2CppProcessingMode.Auto => FindIl2CppDumperExecutable() != null,
			_ => false
		};
	}

	/// <summary>
	/// Finds the Il2CppDumper executable path.
	/// </summary>
	private static string? FindIl2CppDumperExecutable()
	{
		// Check in the application directory
		string? appDir = Path.GetDirectoryName(Environment.ProcessPath);
		if (appDir != null)
		{
			string exePath = Path.Combine(appDir, Il2CppDumperExeName);
			if (File.Exists(exePath))
			{
				return exePath;
			}
		}

		// Check in PATH
		string? pathEnv = Environment.GetEnvironmentVariable("PATH");
		if (pathEnv != null)
		{
			foreach (string dir in pathEnv.Split(Path.PathSeparator))
			{
				string exePath = Path.Combine(dir, Il2CppDumperExeName);
				if (File.Exists(exePath))
				{
					return exePath;
				}
			}
		}

		return null;
	}

	/// <summary>
	/// Runs Il2CppDumper and returns the path to the DummyDll output directory.
	/// </summary>
	private string RunIl2CppDumper(string binaryPath, string metadataPath)
	{
		string? il2CppDumperPath = FindIl2CppDumperExecutable();
		if (il2CppDumperPath == null)
		{
			throw new FileNotFoundException($"{Il2CppDumperExeName} not found. Please ensure it is in the application directory or in PATH.");
		}

		// Create output directory - store for later access
		string tempOutputDir = Path.Combine(Path.GetTempPath(), $"AssetRipper_Il2CppDumper_{Guid.NewGuid():N}");
		Directory.CreateDirectory(tempOutputDir);
		Il2CppDumperOutputPath = tempOutputDir;

		// Copy and modify config.json to the output directory
		CopyIl2CppDumperConfig(il2CppDumperPath, tempOutputDir);

		Logger.Info(LogCategory.Import, $"Running Il2CppDumper: {il2CppDumperPath}");
		Logger.Info(LogCategory.Import, $"Binary: {binaryPath}");
		Logger.Info(LogCategory.Import, $"Metadata: {metadataPath}");
		Logger.Info(LogCategory.Import, $"Output: {tempOutputDir}");

		ProcessStartInfo startInfo = new()
		{
			FileName = il2CppDumperPath,
			Arguments = $"\"{binaryPath}\" \"{metadataPath}\" \"{tempOutputDir}\"",
			CreateNoWindow = true,
			UseShellExecute = false,
			RedirectStandardOutput = true,
			RedirectStandardError = true
		};

		using Process process = new() { StartInfo = startInfo };

		StringBuilder outputBuilder = new();
		StringBuilder errorBuilder = new();

		process.OutputDataReceived += (sender, e) =>
		{
			if (e.Data != null)
			{
				outputBuilder.AppendLine(e.Data);
			}
		};

		process.ErrorDataReceived += (sender, e) =>
		{
			if (e.Data != null)
			{
				errorBuilder.AppendLine(e.Data);
			}
		};

		process.Start();
		process.BeginOutputReadLine();
		process.BeginErrorReadLine();

		bool completed = process.WaitForExit(Il2CppDumperTimeoutMs);

		if (!completed)
		{
			process.Kill();
			throw new TimeoutException($"Il2CppDumper execution timed out after {Il2CppDumperTimeoutMs / 1000} seconds.");
		}

		if (process.ExitCode != 0)
		{
			string errorMessage = errorBuilder.ToString();
			Logger.Error(LogCategory.Import, $"Il2CppDumper failed with exit code {process.ExitCode}");
			if (!string.IsNullOrWhiteSpace(errorMessage))
			{
				Logger.Error(LogCategory.Import, $"Error output: {errorMessage}");
			}
			throw new Exception($"Il2CppDumper failed with exit code {process.ExitCode}. {errorMessage}");
		}

		string dummyDllDir = Path.Combine(tempOutputDir, DummyDllFolderName);
		if (!Directory.Exists(dummyDllDir))
		{
			throw new DirectoryNotFoundException($"Il2CppDumper did not create expected output directory: {dummyDllDir}");
		}

		Logger.Info(LogCategory.Import, $"Il2CppDumper completed successfully. Output: {dummyDllDir}");
		return dummyDllDir;
	}

	/// <summary>
	/// Ensures config.json in the exe directory has RequireAnyKey set to false.
	/// </summary>
	private static void CopyIl2CppDumperConfig(string il2CppDumperPath, string outputDir)
	{
		string? exeDir = Path.GetDirectoryName(il2CppDumperPath);
		if (exeDir == null)
		{
			return;
		}

		string configPath = Path.Combine(exeDir, Il2CppDumperConfigName);

		// Default config with RequireAnyKey = false for non-interactive use
		string defaultConfig = """
			{
			  "DumpMethod": true,
			  "DumpField": true,
			  "DumpProperty": true,
			  "DumpAttribute": true,
			  "DumpFieldOffset": true,
			  "DumpMethodOffset": true,
			  "DumpTypeDefIndex": true,
			  "GenerateDummyDll": true,
			  "GenerateStruct": true,
			  "DummyDllAddToken": true,
			  "RequireAnyKey": false,
			  "ForceIl2CppVersion": false,
			  "ForceVersion": 16,
			  "ForceDump": false,
			  "NoRedirectedPointer": false
			}
			""";

		if (File.Exists(configPath))
		{
			// Read and check if RequireAnyKey is true
			string configContent = File.ReadAllText(configPath);
			if (configContent.Contains("\"RequireAnyKey\": true"))
			{
				// Modify RequireAnyKey to false
				configContent = configContent.Replace("\"RequireAnyKey\": true", "\"RequireAnyKey\": false");
				File.WriteAllText(configPath, configContent);
				Logger.Info(LogCategory.Import, "Modified Il2CppDumper config.json: RequireAnyKey set to false");
			}
		}
		else
		{
			// Create config with RequireAnyKey = false
			File.WriteAllText(configPath, defaultConfig);
			Logger.Info(LogCategory.Import, "Created Il2CppDumper config.json with RequireAnyKey = false");
		}
	}

	/// <summary>
	/// Initializes using the Cpp2IL approach (original implementation).
	/// </summary>
	private void InitializeWithCpp2IL()
	{
		Logger.SendStatusChange("loading_step_parse_il2cpp_metadata");

		ClearStaticState?.Invoke();

		Cpp2IlApi.InitializeLibCpp2Il(GameAssemblyPath!, MetaDataPath!, UnityVersion, false);

		Logger.SendStatusChange("loading_step_generate_dummy_dll");

		List<Cpp2IlProcessingLayer> processingLayers = contentLevel == ScriptContentLevel.Level3
			? RecoveryProcessingLayers ?? DefaultProcessingLayers
			: DefaultProcessingLayers;

		foreach (Cpp2IlProcessingLayer cpp2IlProcessingLayer in processingLayers)
		{
			cpp2IlProcessingLayer.PreProcess(GetCurrentAppContext(), processingLayers);
		}

		foreach (Cpp2IlProcessingLayer cpp2IlProcessingLayer in processingLayers)
		{
			cpp2IlProcessingLayer.Process(GetCurrentAppContext());
		}

		AsmResolverDllOutputFormat outputFormat = contentLevel == ScriptContentLevel.Level3
			? RecoveryOutputFormat ?? DefaultOutputFormat
			: DefaultOutputFormat;

		List<AssemblyDefinition> assemblies = outputFormat.BuildAssemblies(GetCurrentAppContext());

		foreach (AssemblyDefinition assembly in assemblies)
		{
			assembly.InitializeResolvers(this);
			m_assemblies.Add(assembly.Name ?? throw new NullReferenceException(), assembly);
		}
	}

	/// <summary>
	/// Initializes using the Il2CppDumper approach.
	/// </summary>
	private void InitializeWithIl2CppDumper(FileSystem fileSystem)
	{
		Logger.SendStatusChange("loading_step_run_il2cpp_dumper");

		string dummyDllDir = RunIl2CppDumper(GameAssemblyPath!, MetaDataPath!);

		Logger.SendStatusChange("loading_step_load_dummy_dlls");

		string[] dllFiles = Directory.GetFiles(dummyDllDir, "*.dll");
		Logger.Info(LogCategory.Import, $"Loading {dllFiles.Length} dummy DLLs from Il2CppDumper output");

		foreach (string dllPath in dllFiles)
		{
			try
			{
				// Use base.Load() to load the DLL
				LoadDummyDll(dllPath);
			}
			catch (Exception ex)
			{
				Logger.Warning(LogCategory.Import, $"Failed to load DLL {dllPath}: {ex.Message}");
			}
		}

		// Il2CppDumper output is not loadable by the Unity Editor's Mono runtime as-is:
		//  - structs are sometimes encoded as reference types inside signatures ("Expected reference type but got type kind 17"),
		//    which makes Unity unload the whole assembly as broken;
		//  - explicit interface implementations have no MethodImpl rows, so vtable setup fails and the Editor crashes.
		// The flag repair must run first because the interface repair compares signatures.
		AssemblyDefinition[] loadedAssemblies = m_assemblies.Values.OfType<AssemblyDefinition>().Distinct().ToArray();
		int fixedFlags = ValueTypeFlagFixer.Fix(loadedAssemblies);
		int addedOverrides = InterfaceImplementationFixer.Fix(loadedAssemblies);
		Logger.Info(LogCategory.Import, $"Repaired Il2CppDumper output: {fixedFlags} value type flags, {addedOverrides} interface implementations");
	}

	/// <summary>
	/// Loads a dummy DLL generated by Il2CppDumper.
	/// </summary>
	private void LoadDummyDll(string dllPath)
	{
		// Use FromFile instead of FromStream to let AsmResolver manage the file access
		AssemblyDefinition assembly = AssemblyDefinition.FromFile(dllPath);
		assembly.InitializeResolvers(this);
		string assemblyName = assembly.Name ?? Path.GetFileNameWithoutExtension(dllPath);
		m_assemblies[assemblyName] = assembly;
	}

	~IL2CppManager()
	{
		Dispose(false);
	}
}
