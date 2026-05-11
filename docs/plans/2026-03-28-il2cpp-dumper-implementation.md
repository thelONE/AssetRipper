# IL2CPP Dumper Integration Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Integrate Il2CppDumper to improve MonoBehaviour serialization parameter recovery in IL2CPP projects.

**Architecture:** Replace Cpp2IL with Il2CppDumper for IL2CPP projects. Il2CppDumper generates dummy DLLs with complete type definitions, which are then loaded using existing BaseManager.Load() logic. A configuration option allows switching between Il2CppDumper and Cpp2IL.

**Tech Stack:** C#, .NET 9, System.Diagnostics.Process for external exe invocation

---

## Task 1: Add Il2CppProcessingMode Configuration

**Files:**
- Create: `Source/AssetRipper.Import/Configuration/Il2CppProcessingMode.cs`
- Modify: `Source/AssetRipper.Import/Configuration/ImportSettings.cs`

**Step 1: Create the enum file**

Create `Source/AssetRipper.Import/Configuration/Il2CppProcessingMode.cs`:

```csharp
namespace AssetRipper.Import.Configuration;

/// <summary>
/// Specifies which tool to use for IL2CPP assembly processing.
/// </summary>
public enum Il2CppProcessingMode
{
    /// <summary>
    /// Automatically select based on Il2CppDumper availability.
    /// Prefers Il2CppDumper when available, falls back to Cpp2IL.
    /// </summary>
    Auto,

    /// <summary>
    /// Force use of Il2CppDumper. Fails if not available.
    /// </summary>
    Il2CppDumper,

    /// <summary>
    /// Force use of the original Cpp2IL processing.
    /// </summary>
    Cpp2IL
}
```

**Step 2: Verify file compiles**

Run: `dotnet build Source/AssetRipper.Import/AssetRipper.Import.csproj --no-restore -v q`
Expected: Build succeeded

**Step 3: Add setting to ImportSettings**

Read `Source/AssetRipper.Import/Configuration/ImportSettings.cs` first, then add the new property.

**Step 4: Commit**

```bash
git add Source/AssetRipper.Import/Configuration/
git commit -m "feat: add Il2CppProcessingMode configuration enum"
```

---

## Task 2: Create File Search Utility

**Files:**
- Create: `Source/AssetRipper.Import/Utils/Il2CppFileSearcher.cs`

**Step 1: Create the file searcher class**

Create `Source/AssetRipper.Import/Utils/Il2CppFileSearcher.cs`:

```csharp
using System.IO;

namespace AssetRipper.Import.Utils;

/// <summary>
/// Utility for searching IL2CPP-related files in game directories.
/// </summary>
public static class Il2CppFileSearcher
{
    private static readonly string[] Il2CppBinaryNames = ["GameAssembly.dll", "libil2cpp.so"];
    private const string MetadataFileName = "global-metadata.dat";
    private const int MaxSearchDepth = 5;

    /// <summary>
    /// Search for IL2CPP binary file (GameAssembly.dll or libil2cpp.so).
    /// </summary>
    /// <param name="rootPath">Root directory to search from.</param>
    /// <returns>Full path to IL2CPP binary, or null if not found.</returns>
    public static string? SearchForIl2CppBinary(string rootPath)
    {
        return SearchForFile(rootPath, Il2CppBinaryNames, 0);
    }

    /// <summary>
    /// Search for global-metadata.dat file.
    /// </summary>
    /// <param name="rootPath">Root directory to search from.</param>
    /// <returns>Full path to metadata file, or null if not found.</returns>
    public static string? SearchForMetadata(string rootPath)
    {
        return SearchForFile(rootPath, [MetadataFileName], 0);
    }

    private static string? SearchForFile(string directory, string[] fileNames, int currentDepth)
    {
        if (currentDepth > MaxSearchDepth || !Directory.Exists(directory))
        {
            return null;
        }

        // Check current directory first
        foreach (string fileName in fileNames)
        {
            string filePath = Path.Combine(directory, fileName);
            if (File.Exists(filePath))
            {
                return filePath;
            }
        }

        // Search subdirectories
        try
        {
            foreach (string subDir in Directory.EnumerateDirectories(directory))
            {
                string? result = SearchForFile(subDir, fileNames, currentDepth + 1);
                if (result != null)
                {
                    return result;
                }
            }
        }
        catch (UnauthorizedAccessException)
        {
            // Skip directories we can't access
        }

        return null;
    }
}
```

**Step 2: Verify file compiles**

Run: `dotnet build Source/AssetRipper.Import/AssetRipper.Import.csproj --no-restore -v q`
Expected: Build succeeded

**Step 3: Commit**

```bash
git add Source/AssetRipper.Import/Utils/Il2CppFileSearcher.cs
git commit -m "feat: add Il2CppFileSearcher utility for finding IL2CPP files"
```

---

## Task 3: Create Il2CppDumper Runner

**Files:**
- Create: `Source/AssetRipper.Import/Utils/Il2CppDumperRunner.cs`

**Step 1: Create the runner class**

Create `Source/AssetRipper.Import/Utils/Il2CppDumperRunner.cs`:

```csharp
using AssetRipper.Import.Logging;
using System.Diagnostics;
using System.IO;

namespace AssetRipper.Import.Utils;

/// <summary>
/// Runs Il2CppDumper.exe to generate dummy DLLs from IL2CPP binaries.
/// </summary>
public static class Il2CppDumperRunner
{
    private const string ExeName = "Il2CppDumper.exe";
    private const string DummyDllFolder = "DummyDll";
    private const int TimeoutMs = 60000; // 60 seconds

    /// <summary>
    /// Gets the path to Il2CppDumper.exe if it exists.
    /// </summary>
    /// <returns>Full path to Il2CppDumper.exe, or null if not found.</returns>
    public static string? GetExecutablePath()
    {
        // Check in application directory
        string appDir = AppContext.BaseDirectory;
        string exePath = Path.Combine(appDir, ExeName);

        if (File.Exists(exePath))
        {
            return exePath;
        }

        // Check in Tools subdirectory
        exePath = Path.Combine(appDir, "Tools", ExeName);
        if (File.Exists(exePath))
        {
            return exePath;
        }

        return null;
    }

    /// <summary>
    /// Check if Il2CppDumper is available.
    /// </summary>
    public static bool IsAvailable => GetExecutablePath() != null;

    /// <summary>
    /// Run Il2CppDumper to generate dummy DLLs.
    /// </summary>
    /// <param name="il2cppBinaryPath">Path to GameAssembly.dll or libil2cpp.so.</param>
    /// <param name="metadataPath">Path to global-metadata.dat.</param>
    /// <returns>Path to directory containing generated DLLs, or null on failure.</returns>
    public static string? Run(string il2cppBinaryPath, string metadataPath)
    {
        string? exePath = GetExecutablePath();
        if (exePath == null)
        {
            Logger.Error(LogCategory.Import, "Il2CppDumper.exe not found");
            return null;
        }

        // Create temp output directory
        string tempDir = Path.Combine(Path.GetTempPath(), $"Il2CppDumper_{Guid.NewGuid():N}");
        Directory.CreateDirectory(tempDir);

        try
        {
            ProcessStartInfo startInfo = new()
            {
                FileName = exePath,
                Arguments = $"\"{il2cppBinaryPath}\" \"{metadataPath}\"",
                WorkingDirectory = tempDir,
                CreateNoWindow = true,
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            };

            Logger.Info(LogCategory.Import, $"Running Il2CppDumper: {startInfo.Arguments}");

            using Process? process = Process.Start(startInfo);
            if (process == null)
            {
                Logger.Error(LogCategory.Import, "Failed to start Il2CppDumper process");
                return null;
            }

            bool completed = process.WaitForExit(TimeoutMs);

            if (!completed)
            {
                process.Kill();
                Logger.Error(LogCategory.Import, "Il2CppDumper timed out");
                return null;
            }

            if (process.ExitCode != 0)
            {
                string stderr = process.StandardError.ReadToEnd();
                Logger.Error(LogCategory.Import, $"Il2CppDumper failed with exit code {process.ExitCode}: {stderr}");
                return null;
            }

            string dummyDllDir = Path.Combine(tempDir, DummyDllFolder);
            if (!Directory.Exists(dummyDllDir))
            {
                Logger.Error(LogCategory.Import, "Il2CppDumper did not generate DummyDll folder");
                return null;
            }

            Logger.Info(LogCategory.Import, $"Il2CppDumper generated DLLs in: {dummyDllDir}");
            return dummyDllDir;
        }
        catch (Exception ex)
        {
            Logger.Error(LogCategory.Import, $"Il2CppDumper execution failed: {ex.Message}");
            return null;
        }
    }
}
```

**Step 2: Verify file compiles**

Run: `dotnet build Source/AssetRipper.Import/AssetRipper.Import.csproj --no-restore -v q`
Expected: Build succeeded

**Step 3: Commit**

```bash
git add Source/AssetRipper.Import/Utils/Il2CppDumperRunner.cs
git commit -m "feat: add Il2CppDumperRunner for executing Il2CppDumper.exe"
```

---

## Task 4: Modify IL2CppManager to Support Il2CppDumper

**Files:**
- Modify: `Source/AssetRipper.Import/Structure/Assembly/Managers/IL2CppManager.cs`

**Step 1: Read current IL2CppManager.cs**

Read the file to understand current structure before modifying.

**Step 2: Add Il2CppDumper support**

Modify `IL2CppManager.cs`:

1. Add using statements at top:
```csharp
using AssetRipper.Import.Configuration;
using AssetRipper.Import.Utils;
```

2. Add field for processing mode:
```csharp
private readonly Il2CppProcessingMode processingMode;
```

3. Modify constructor to accept processing mode:
```csharp
public IL2CppManager(Action<string> requestAssemblyCallback, ScriptContentLevel level, Il2CppProcessingMode mode = Il2CppProcessingMode.Auto) : base(requestAssemblyCallback)
{
    contentLevel = level;
    processingMode = mode;
}
```

4. Add method to determine if Il2CppDumper should be used:
```csharp
private bool ShouldUseIl2CppDumper()
{
    return processingMode switch
    {
        Il2CppProcessingMode.Il2CppDumper => true,
        Il2CppProcessingMode.Cpp2IL => false,
        Il2CppProcessingMode.Auto => Il2CppDumperRunner.IsAvailable,
        _ => false
    };
}
```

5. Add method to initialize with Il2CppDumper:
```csharp
private void InitializeWithIl2CppDumper(PlatformGameStructure gameStructure)
{
    string? binaryPath = GameAssemblyPath;
    string? metadataPath = MetaDataPath;

    // Try to find files if not already set
    if (string.IsNullOrEmpty(binaryPath))
    {
        binaryPath = Il2CppFileSearcher.SearchForIl2CppBinary(GameDataPath!);
    }
    if (string.IsNullOrEmpty(metadataPath))
    {
        metadataPath = Il2CppFileSearcher.SearchForMetadata(GameDataPath!);
    }

    if (string.IsNullOrEmpty(binaryPath) || string.IsNullOrEmpty(metadataPath))
    {
        throw new Exception($"Could not find IL2CPP files. Binary: {binaryPath ?? "not found"}, Metadata: {metadataPath ?? "not found"}");
    }

    Logger.SendStatusChange("loading_step_generate_dummy_dll");

    string? dummyDllDir = Il2CppDumperRunner.Run(binaryPath, metadataPath);
    if (dummyDllDir == null)
    {
        throw new Exception("Il2CppDumper failed to generate dummy DLLs");
    }

    // Load generated DLLs
    foreach (string dllPath in Directory.GetFiles(dummyDllDir, "*.dll"))
    {
        try
        {
            Load(dllPath, gameStructure.FileSystem);
        }
        catch (Exception ex)
        {
            Logger.Warning(LogCategory.Import, $"Failed to load {Path.GetFileName(dllPath)}: {ex.Message}");
        }
    }
}
```

6. Override Load method to not throw:
```csharp
public override void Load(string filePath, FileSystem fileSystem)
{
    using Stream stream = File.OpenRead(filePath);
    AssemblyDefinition assembly;
    try
    {
        assembly = AssemblyDefinition.FromStream(stream);
    }
    catch (BadImageFormatException badImageFormatException)
    {
        throw new BadImageFormatException($"Could not read {filePath}", badImageFormatException);
    }

    string fileName = Path.GetFileNameWithoutExtension(filePath);
    assembly.InitializeResolvers(this);
    m_assemblies[fileName] = assembly;

    string assemblyName = assembly.Name?.ToString() ?? fileName;
    if (assemblyName != fileName)
    {
        m_assemblies[assemblyName] = assembly;
    }
}
```

7. Modify Initialize method to choose between methods:
```csharp
public override void Initialize(PlatformGameStructure gameStructure)
{
    // ... existing path setup code ...

    if (ShouldUseIl2CppDumper())
    {
        Logger.Info(LogCategory.Import, "Using Il2CppDumper for IL2CPP processing");
        InitializeWithIl2CppDumper(gameStructure);
    }
    else
    {
        Logger.Info(LogCategory.Import, "Using Cpp2IL for IL2CPP processing");
        InitializeWithCpp2IL(gameStructure);
    }
}
```

8. Extract existing Cpp2IL code into InitializeWithCpp2IL method.

**Step 3: Verify file compiles**

Run: `dotnet build Source/AssetRipper.Import/AssetRipper.Import.csproj --no-restore -v q`
Expected: Build succeeded

**Step 4: Commit**

```bash
git add Source/AssetRipper.Import/Structure/Assembly/Managers/IL2CppManager.cs
git commit -m "feat: add Il2CppDumper support to IL2CppManager"
```

---

## Task 5: Update IL2CppManager Callers

**Files:**
- Search for files that instantiate `IL2CppManager`

**Step 1: Find all usages of IL2CppManager constructor**

Run: `grep -r "new IL2CppManager" Source/`

**Step 2: Update each caller to pass the new processing mode parameter**

The callers likely need to get the setting from ImportSettings. Update each usage.

**Step 3: Verify solution compiles**

Run: `dotnet build AssetRipper.sln --no-restore -v q`
Expected: Build succeeded

**Step 4: Commit**

```bash
git add -A
git commit -m "feat: pass Il2CppProcessingMode to IL2CppManager"
```

---

## Task 6: Run Tests and Verify

**Step 1: Run all tests**

Run: `dotnet test AssetRipper.sln --no-build -v q`
Expected: Same pass/fail count as baseline (446 passed, 2 failed from line ending issue)

**Step 2: Manual verification (optional)**

If you have an IL2CPP test game:
1. Place Il2CppDumper.exe in the app directory
2. Load the game with AssetRipper
3. Verify MonoBehaviour fields are correctly populated

**Step 3: Final commit if any fixes needed**

```bash
git add -A
git commit -m "fix: address test failures"
```

---

## Summary

| Task | Description | Est. Time |
|------|-------------|-----------|
| 1 | Add Il2CppProcessingMode enum | 5 min |
| 2 | Create file search utility | 10 min |
| 3 | Create Il2CppDumper runner | 15 min |
| 4 | Modify IL2CppManager | 20 min |
| 5 | Update callers | 10 min |
| 6 | Run tests and verify | 10 min |

**Total estimated time:** ~70 minutes
