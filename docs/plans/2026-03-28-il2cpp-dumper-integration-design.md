# IL2CPP Dumper 集成设计方案

## 概述

**目标：** 为 IL2CPP 项目集成 Il2CppDumper，解决 MonoBehaviour 组件序列化参数无法恢复的问题。

**背景：** 当前 AssetRipper 使用 Cpp2IL 处理 IL2CPP 项目，但生成的程序集缺少完整的字段定义，导致 MonoBehaviour 的序列化参数丢失。Il2CppDumper 生成的 dummy DLL 包含完整的类型定义，可以解决此问题。

---

## 整体架构

### 流程对比

**原流程 (IL2CPP):**
```
GameAssembly.dll + metadata → Cpp2IL → 内存中的 AssemblyDefinition → 序列化失败
```

**新流程 (IL2CPP):**
```
GameAssembly.dll + metadata → Il2CppDumper.exe → dummy DLL 文件 → BaseManager.Load() → 序列化成功
```

### 关键设计决策

| 决策点 | 选择 |
|--------|------|
| 触发条件 | 检测到 IL2CPP 项目时使用 |
| 文件输入 | 自动递归搜索，找不到时提示手动指定 |
| 调用方式 | 外部进程调用 Il2CppDumper.exe |
| 平台支持 | 仅 Windows |
| 代码集成 | 修改 IL2CppManager.Initialize() |
| 备选方案 | 保留 Cpp2IL 作为可配置选项 |

### 影响范围

- **主要修改：** `IL2CppManager.cs`
- **可能涉及：** `PlatformGameStructure`（文件检测）、UI（配置项）
- **不影响：** 序列化逻辑、导出逻辑、其他 Manager

---

## 文件检测

### 检测策略：模糊递归搜索

在游戏根目录下递归搜索（限制深度，找到即停止）：

| 文件类型 | 匹配文件名 |
|----------|-----------|
| IL2CPP 二进制文件 | `GameAssembly.dll`、`libil2cpp.so` |
| Metadata 文件 | `global-metadata.dat` |

### 搜索逻辑

```csharp
// 伪代码
string[] il2cppBinaryNames = ["GameAssembly.dll", "libil2cpp.so"];
string metadataName = "global-metadata.dat";

// 限制搜索深度，找到第一个匹配即返回
string? binaryPath = RecursiveSearchFirst(gameRoot, il2cppBinaryNames, maxDepth: 5);
string? metadataPath = RecursiveSearchFirst(gameRoot, metadataName, maxDepth: 5);
```

### 边界情况处理

| 情况 | 处理 |
|------|------|
| 找到匹配文件 | 使用第一个找到的 |
| 找不到文件 | 提示用户手动指定路径 |

### 支持的平台结构

**Windows:**
```
GameRoot/
├── GameName.exe
├── GameAssembly.dll              ← 需要
└── GameName_Data/
    └── il2cpp_data/
        └── Metadata/
            └── global-metadata.dat   ← 需要
```

**Android (拆包后):**
```
APK解压后/
├── lib/
│   └── arm64-v8a/
│       └── libil2cpp.so          ← 需要
└── assets/
    └── bin/
        └── Data/
            └── Managed/
                └── Metadata/
                    └── global-metadata.dat   ← 需要
```

---

## Il2CppDumper 调用流程

### 调用方式

```csharp
Process.Start(new ProcessStartInfo
{
    FileName = "Il2CppDumper.exe",
    Arguments = $"\"{binaryPath}\" \"{metadataPath}\"",
    WorkingDirectory = tempOutputDir,
    CreateNoWindow = true,
    UseShellExecute = false,
    RedirectStandardOutput = true,
    RedirectStandardError = true
});
```

### 输出处理

Il2CppDumper 默认生成到 `DummyDll/` 子目录：

```
tempOutputDir/
└── DummyDll/
    ├── Assembly-CSharp.dll
    ├── UnityEngine.dll
    ├── UnityEngine.CoreModule.dll
    └── ...其他 DLL
```

### 加载流程

```
Il2CppDumper 执行完成
  → 遍历 DummyDll/*.dll
  → 对每个 DLL 调用 BaseManager.Load()
  → 程序集进入 m_assemblies 字典
```

### 错误处理

| 错误类型 | 处理 |
|----------|------|
| Il2CppDumper.exe 不存在 | 日志警告，回退到 Cpp2IL |
| 执行超时（60 秒） | 终止进程，报错 |
| 执行失败（非零退出码） | 日志记录 stderr，回退或报错 |

---

## 代码集成

### 主要修改文件

`Source/AssetRipper.Import/Structure/Assembly/Managers/IL2CppManager.cs`

### 修改 Initialize() 方法

```csharp
public override void Initialize(PlatformGameStructure gameStructure)
{
    // 1. 获取路径（现有逻辑）
    GameDataPath = gameStructure.GameDataPath;
    GameAssemblyPath = gameStructure.Il2CppGameAssemblyPath;
    MetaDataPath = gameStructure.Il2CppMetaDataPath;

    // 2. 若路径为空，执行模糊搜索
    if (string.IsNullOrEmpty(GameAssemblyPath))
        GameAssemblyPath = SearchForIl2CppBinary(GameDataPath);
    if (string.IsNullOrEmpty(MetaDataPath))
        MetaDataPath = SearchForMetadata(GameDataPath);

    // 3. 根据配置选择处理方式
    if (ShouldUseIl2CppDumper())
    {
        // 调用 Il2CppDumper（新增）
        string dummyDllDir = RunIl2CppDumper(GameAssemblyPath, MetaDataPath);

        // 加载生成的 DLL
        foreach (string dllPath in Directory.GetFiles(dummyDllDir, "*.dll"))
        {
            Load(dllPath, gameStructure.FileSystem);
        }
    }
    else
    {
        // 原 Cpp2IL 流程
        InitializeWithCpp2IL();
    }
}
```

### 新增辅助方法

| 方法 | 职责 |
|------|------|
| `SearchForIl2CppBinary(rootPath)` | 递归搜索 GameAssembly.dll / libil2cpp.so |
| `SearchForMetadata(rootPath)` | 递归搜索 global-metadata.dat |
| `RunIl2CppDumper(binaryPath, metadataPath)` | 执行外部进程，返回输出目录 |
| `ShouldUseIl2CppDumper()` | 根据配置判断使用哪种方式 |

---

## 配置与切换

### 新增配置项

```csharp
public enum Il2CppProcessingMode
{
    Auto,           // 自动选择（默认：优先 Il2CppDumper）
    Il2CppDumper,   // 强制使用 Il2CppDumper
    Cpp2IL          // 强制使用原 Cpp2IL
}
```

### 配置逻辑

```
Il2CppProcessingMode 判断:
  ├── Auto:
  │   ├── Il2CppDumper.exe 存在 → 使用 Il2CppDumper
  │   └── 不存在 → 回退到 Cpp2IL
  ├── Il2CppDumper:
  │   └── 强制使用，不存在则报错
  └── Cpp2IL:
      └── 使用原流程
```

### 默认值

- 默认 `Auto`，对用户透明
- 大多数情况下自动使用 Il2CppDumper

---

## 实施计划

### 实施步骤

| 阶段 | 任务 | 预计工作量 |
|------|------|-----------|
| 1 | 实现文件递归搜索方法 | 0.5 天 |
| 2 | 实现 Il2CppDumper 进程调用 | 1 天 |
| 3 | 修改 IL2CppManager.Initialize() | 1 天 |
| 4 | 添加配置项和 UI | 0.5 天 |
| 5 | 打包时集成 Il2CppDumper.exe | 0.5 天 |
| 6 | 测试验证 | 1-2 天 |

### 测试计划

- 准备 1-2 个 IL2CPP 打包的测试游戏
- 验证 MonoBehaviour 序列化参数是否正确恢复
- 对比导出的 prefab 中组件属性完整性

---

## 风险与缓解

| 风险 | 缓解措施 |
|------|---------|
| Il2CppDumper 版本兼容性 | 锁定已测试版本，定期更新 |
| 某些游戏结构特殊导致搜索失败 | 保留手动指定入口 |
| 执行时间过长 | 设置超时，提供进度提示 |
| Il2CppDumper.exe 缺失 | Auto 模式下回退到 Cpp2IL |

---

## 相关文件

| 文件 | 作用 |
|------|------|
| `Source/AssetRipper.Import/Structure/Assembly/Managers/IL2CppManager.cs` | 主要修改点 |
| `Source/AssetRipper.Import/Structure/Assembly/Managers/BaseManager.cs` | 复用 Load() 方法 |
| `Source/AssetRipper.Import/Structure/Platforms/PlatformGameStructure.cs` | 文件路径检测 |

## 外部依赖

- [Il2CppDumper](https://github.com/Perfare/Il2CppDumper) - IL2CPP 元数据提取工具
