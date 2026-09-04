# 新月同行（PJ42 / com.garena.game.p42）AssetBundle 加密分析 — 交接文档

> 目的：本文档记录 AssetRipper 无法提取该游戏资源的根因诊断与全部已知证据，供专门负责逆向该项目的 Agent 接手，目标是**还原 `.ab` 解密算法并批量解密成标准 UnityFS bundle**。
> 撰写日期：2026-06-24

---

## 1. 现象（用户报告）

用 AssetRipper 提取 `C:\Analysis\新月同行\APK`，期望提取出花大力气下载的完整 AssetBundle 列表（`AssetBundles/` 目录），结果**只导出了 563 个资源**，且全是 SDK/登录界面/字体/后处理 shader，没有任何真正的游戏内容（角色、剧情、关卡）。

## 2. 根因结论

1. **AssetRipper 只读取了 APK 自带的引导内容**，完全没有处理 `AssetBundles/` 目录里的 25,866 个 `.ab` 文件。
2. 这 25,866 个 `.ab` 文件**整文件被加密**（不是简单的前缀垃圾，而是从字节 0 开始的全文件流式加密）。AssetRipper 检测不到 `UnityFS` 魔数，于是**静默跳过**。
3. 导出的 563 个资源 = APK 引导包内容（Garena TPF SDK、AVProVideo、Wwise、Pretendard 等字体、PJ42/* 后处理 shader、登录 UI）。

> 对比：这与之前 mystery-town 的情况**不同**。mystery-town 只是 `.ab` 前面被加了 32 字节垃圾前缀，剥离即得标准 UnityFS。本项目是**整文件加密**，必须还原算法。

## 3. 证据

### 3.1 AssetRipper 日志（`C:\Work\AssetRipper\docs\log.txt`）

- 第 45–48 行：扫描目录 `C:\Analysis\新月同行\APK`，识别为 "Mixed game structure"，找到 `globalgamemanagers` / `level0`（APK 自带引导文件）。
- 第 49–57 行：IL2CPP 后端，Unity 版本 **2022.3.62f2**，Il2CppDumper 成功运行，加载 105 个 DummyDLL。
- 第 79–765 行：导出进度 (1/563) … (563/563)，全部是 SDK / 登录 / 字体 / shader，无游戏内容。
- **日志中从头到尾没有出现任何 `AssetBundles/` 目录下的文件**——证明它们根本没被加载。

### 3.2 文件清单

| 项 | 值 |
|---|---|
| `AssetBundles/` 子目录 | `00` ～ `103`（103 个数字目录） |
| `.ab` 文件总数 | **25,866** |
| └ 带下划线前缀 `_xxx.ab` | 1,817 |
| └ 不带下划线 `xxx.ab` | 24,049 |
| 索引文件 | `AssetBundleMeta.bin`（1,592,800 字节） |
| 文件命名 | 纯数字（如 `1067576100.ab`），疑似 hash/CRC，可能是解密密钥种子 |

### 3.3 加密特征（关键）

对样本文件的检测：

| 文件 | 大小 | distinct bytes | 熵 |
|---|---|---|---|
| `00/1067576100.ab` | 85,864 | 256 / 256 | **7.998 bits/byte** |
| `00/1022362800.ab` | 5,951 | 256 / 256 | 7.967 bits/byte |

- **全文件搜不到 `UnityFS` 字符串**（标准 bundle 即使数据块用 LZ4 压缩，文件头 `UnityFS\0` 也是明文）。
- 每个文件头 16 字节都完全不同，无共同模式（排除"固定头 + 加密体"）。
- 熵 ≈ 8.0、256 个字节值全部出现 → 整个文件（含文件头）都是加密/压缩态。

样本文件头：
```
00/1022362800.ab:  2679 e6aa 36c5 0156 d86f 7715 1be4 2784
00/1067576100.ab:  7e3f 0e3d cda3 1954 8596 aac8 0c7e 2bb7
01/101842401.ab:   7a64 081b 01bd bb7b e64e a5a5 566a 0629
```

### 3.4 `AssetBundleMeta.bin` 结构初探

头部 hex：`02000000 02000000 00000000 e99c0000 11 30302f5f31343231...`

解析：
- `u32 = 2`、`u32 = 2`、`u32 = 0`、`u32 = 0x9ce9 = 40169`（疑似条目总数；注意 40169 > 25866 文件数，可能含逻辑资源名或额外映射）。
- 之后为变长字符串数组：每条 = `[1 字节长度][路径字符串]`，路径形如 `00/_1421666000.ab`（长度 0x11=17）。
- 同时列出了 `_xxx.ab` 和 `xxx.ab` 两类。下划线类（1,817 个）可能是 patch/hotfix 或特定资源类别，需进一步确认。

> 该 Meta.bin 是资源清单/路径映射表，本身**未加密**（明文路径可读），是解密后建立资源命名映射的关键。

## 4. 关键文件路径

| 用途 | 路径 |
|---|---|
| 加密的 AssetBundle 根目录 | `C:\Analysis\新月同行\APK\AssetBundles\` |
| 资源清单 | `C:\Analysis\新月同行\APK\AssetBundles\AssetBundleMeta.bin` |
| IL2CPP 主二进制（解密逻辑所在） | `C:\Analysis\新月同行\APK\config.arm64_v8a\lib\arm64-v8a\libil2cpp.so` |
| global-metadata | `C:\Analysis\新月同行\APK\com.garena.game.p42\assets\bin\Data\Managed\Metadata\global-metadata.dat` |
| Il2CppDumper 输出（DummyDLL） | `C:\Users\STZ879\AppData\Local\Temp\AssetRipper_Il2CppDumper_dd1beb7925cd440dbada2f4e81f7a27c\DummyDll` |
| Unity 版本 | 2022.3.62f2 |
| 引擎内部项目代号 | **PJ42**（见 shader 名 `PJ42/*`，包名 `com.garena.game.p42`） |

## 5. 建议的逆向路线（给接手 Agent）

> 工具就绪：IDA Pro idalib MCP、il2cpp MCP（`get_decompiled_code` / `list_functions` / `get_function_asm`）、Il2CppDumper 已产出 DummyDLL。

1. **定位解密入口**：在 DummyDLL（特别是 `Assembly-CSharp` 及资源/下载相关程序集，如包含 `AssetBundle`、`LoadFromFile`、`Decrypt`、`Crypto`、`XXTEA`、`AES` 等命名的类型）中找自定义 AssetBundle 加载器。结合 il2cpp 符号映射回 `libil2cpp.so` 中的实际函数地址。
   - 重点关注调用 Unity `AssetBundle.LoadFromMemory` / `LoadFromStream` 前的那一层解密包装。
2. **还原算法与密钥**：用 IDA 反编译该函数，确定：
   - 加密算法（高熵 + 整文件 → 可能是 AES-CTR/CBC、ChaCha、XXTEA，或自定义流式 XOR/PRNG）。
   - 密钥来源：是否硬编码常量、是否由文件名数字（如 `1067576100`）参与派生、是否与 Meta.bin 中的字段相关。
3. **轻量验证**（可并行先做）：先用几个样本试常见方案——单/多字节 XOR、与文件名/偏移相关的密钥流——看能否快速还原出 `UnityFS` 头（`55 6E 69 74 79 46 53`）。若头部能还原出明文 UnityFS，则算法被找到。
4. **批量解密**：写脚本把 25,866 个 `.ab` 解密成标准 UnityFS bundle，输出到新目录。
5. **重新提取**：把解密后的目录交给 AssetRipper（或先用 Meta.bin 恢复原始资源命名），即可得到真正的游戏内容。

## 6. 待确认问题

- `_xxx.ab`（下划线）与 `xxx.ab` 是否使用**不同**的加密方式/密钥？
- Meta.bin 的 40169 条目 vs 25866 文件 的差异含义（逻辑资源名 vs 物理文件）。
- 解密是否需要 Meta.bin 提供 per-bundle 的密钥/IV/长度信息。
