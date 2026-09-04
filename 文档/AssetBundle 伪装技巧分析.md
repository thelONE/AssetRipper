# AssetBundle 伪装技巧分析

> 为什么 AssetRipper / UABE 一开始打不开某些 `.ab` / `.bundle` / `.assets` 文件，但它们其实根本没"真"加密？

本文档梳理几种把 AssetBundle "藏起来"的常见手法（从最低到最高成本），以一个实际案例（**mystery-town**）为重点，并给出**识别 → 还原**的工程方法、检测脚本，以及如果你自己要保护资源时该怎么做。

---

## 一、Unity AssetBundle 是怎么"被认出来"的

工具（AssetRipper、AssetStudio、UABE）认 AssetBundle 时，第一步永远是读文件头的 **magic**：

| Magic（前 8/16 字节）         | 含义                                                          |
| ----------------------------- | ------------------------------------------------------------- |
| `UnityFS\0`                   | UnityFS bundle（Unity 5.3+，现在最常见）                      |
| `UnityWeb\0` / `UnityRaw\0`   | 老格式（Unity 5.2 及更早）                                    |
| `UnityArchive\0`              | UnityArchive（少见）                                          |
| 文件名 `.assets` / `.resS`    | SerializedFile / 资源流文件（通常在 bundle 内部，不直接见到） |

**一旦 offset 0 的字节不是这些 magic，工具就判定"不是 AssetBundle"**，于是用户就会以为它是加密的二进制。

这就给了"低成本伪装"的可乘之机：**不需要真的加密**，只要让 magic 不在 offset 0 出现，就能把工具骗得团团转。

---

## 二、案例：mystery-town 的 32 字节垃圾前缀

### 现象

- 包名：`com.cedargames.mysterytown`（Mystery Town: Merge Games）
- 美术资源位置：`APK/UnityDataAssetPack/assets/AssetBundle/*.ab`（129 个文件，约 139MB）
- 用 AssetRipper 直接打开 → 报错"无法识别格式"
- 文件头看起来是一堆"乱七八糟"的字节，于是大家第一反应是"加密了"

### 真相

这些 `.ab` **完全没有加密**。每个文件只是在真正的 UnityFS bundle 前面**追加了 32 字节的垃圾前缀**：

```
+--------+--------+--------+--------+--------+
| 0x00   | 0x20   | bundle | block  | data   |
| ↑      | ↑      | header | info   | (LZ4)  |
| 垃圾   | UnityFS| ...    | ...    | ...    |
| 32B    | magic  |        |        |        |
+--------+--------+--------+--------+--------+
```

可验证的事实：

1. `UnityFS\0` magic 在所有文件里**精确出现在 offset 32**
2. Bundle 自声明的 `size` 字段 + 32 == 文件实际大小
3. blockInfo 是标准 LZ4HC 压缩，正常解压
4. CAB 目录与 `.resS` 流引用完整有效

→ **去掉每个 `.ab` 前 32 字节就是标准 UnityFS bundle**，AssetRipper 直接读，贴图/Sprite/Atlas 全部正常导出。

### 为什么这招"够用"

对开发方来说，这种手法成本接近零，但能挡掉：

- 99% 不会 hex 工具的"普通用户"
- 所有依赖 magic 检测的自动扫描爬虫
- AssetRipper / AssetStudio / UABE 的默认打开流程

只有真正会用十六进制工具搜 `UnityFS` 的人才能发现。

---

## 三、常见 AssetBundle 伪装技巧汇总

按"逆向成本"从低到高列：

### Level 1 — 前缀/后缀垃圾字节（mystery-town 这一档）

- **做法**：在 UnityFS bundle 前面或后面加一段固定长度的"垃圾"。可能是 magic number、版本号、garbage random、甚至"广告字符串"。
- **变种**：用打包工具（Cocos、UnityFS-encryption asset 之类）自动加固定头。
- **识别**：在文件内搜 `UnityFS` magic，看出现在哪个 offset；如果所有文件都是同一个固定 offset，就是这种。
- **还原**：批量 `dd skip=32` 或脚本切片。

### Level 2 — 简单 XOR / 流式 cipher

- **做法**：把整个 bundle 跟一个固定 key 做 XOR；或者只 XOR 前 N 字节（"加密头"，让 magic 出错）。
- **识别**：把 bundle 头跟"已知明文"`UnityFS\0\0\0\0\06\0\0\0\0` 比对 → 字节差就是 key 的前几字节。如果 key 周期短（4/8/16/32），整个 bundle 全部能解出来。
- **还原**：脚本 XOR 回去。AssetStudioMod / AssetRipper 有插件可以做。

### Level 3 — 头部替换 + 表偏移调整

- **做法**：故意把 `UnityFS` 改成假 magic（比如 `GAMEDATA`），同时把 bundle 内部的 fileSize/headerSize 字段一起改，让"自己"能读、外部工具不能读。
- **识别**：把 magic 改回 `UnityFS\0` 看 header 字段是否自洽。
- **还原**：脚本替换 magic + 字段修正。

### Level 4 — 整文件 AES / DES（真加密）

- **做法**：真用对称密钥加密整个文件，运行时在 native 层解密后再交给 Unity。
- **识别**：熵接近随机分布、整文件无任何 magic 出现。
- **还原**：必须拿到 key —— 通常需要逆向 IL2CPP/native so，或者从内存 dump 解密后的 bundle。

### Level 5 — 自定义打包格式（不再是标准 AssetBundle）

- **做法**：完全抛弃 AssetBundle，自己实现序列化（FairGuard、米哈游级别）。
- **识别 / 还原**：完全靠静态/动态逆向。

---

## 四、识别套路（实战检查清单）

拿到一个怀疑是 AssetBundle 的文件，按这个顺序排查：

```
1. file 命令 / hex 看 offset 0 的前 64 字节
   ├─ 是 UnityFS / UnityWeb → 直接打开
   └─ 不是 → 继续

2. 全文件搜 magic：
      strings -a -t d <file> | grep -i UnityFS
   ├─ 在某个固定 offset N 找到 → Level 1，截掉前 N 字节
   └─ 没找到 → 继续

3. 取前 16 字节，跟已知 UnityFS 头逐字节 XOR：
      key = file_bytes[:16] XOR b"UnityFS\0\0\0\0\06\0\0\0\0"
   ├─ key 呈现周期性（前 N 字节 == 后 N 字节）→ Level 2，反 XOR 整个文件
   └─ key 看起来随机 → 继续

4. 整文件熵分析（Shannon entropy）：
   ├─ 熵 ≈ 7.99（接近随机）→ Level 4，AES/DES，需要逆向取 key
   └─ 熵分布不均（有明文段） → 可能是 Level 3 自定义格式，继续动态分析

5. 动态分析：hook AssetBundle.LoadFromMemory / LoadFromFile，dump 内存中已解密的 bundle
```

### 一个简单的 Python 检测脚本

```python
import sys
from pathlib import Path

UNITYFS = b"UnityFS\x00"

def detect(path: Path):
    data = path.read_bytes()
    idx = data.find(UNITYFS)
    if idx == 0:
        return "raw UnityFS"
    if 0 < idx < 4096:
        return f"prefixed UnityFS at offset {idx} (strip first {idx} bytes)"
    if idx == -1:
        # 试一下短周期 XOR
        head = data[:16]
        expected = b"UnityFS\x00\x00\x00\x00\x06\x00\x00\x00\x00"
        key = bytes(a ^ b for a, b in zip(head, expected))
        # 检测 key 是否前 N 字节 == 后 N 字节
        for period in (1, 2, 4, 8):
            if key[:period] * (16 // period) == key:
                return f"XOR with {period}-byte key {key[:period].hex()}"
        return "unknown (likely real encryption or custom format)"
    return f"UnityFS found at offset {idx} (suspicious)"

for p in Path(sys.argv[1]).glob("*.ab"):
    print(p.name, "→", detect(p))
```

---

## 五、还原脚本（应对 Level 1 / 2）

### Level 1：批量剥离前缀（mystery-town 风格）

```python
from pathlib import Path

src = Path(r"C:\Analysis\mystery-town\Bundles")
dst = Path(r"C:\Analysis\mystery-town\Bundles_decrypted")
dst.mkdir(exist_ok=True)

UNITYFS = b"UnityFS\x00"

for f in src.glob("*.ab"):
    data = f.read_bytes()
    idx = data.find(UNITYFS)
    if idx <= 0:
        print(f"SKIP {f.name}: no prefix detected")
        continue
    (dst / f.name).write_bytes(data[idx:])
    print(f"OK   {f.name}: stripped {idx} bytes")
```

### Level 2：短周期 XOR 反解

```python
def unxor(path, key: bytes):
    data = path.read_bytes()
    out = bytes(b ^ key[i % len(key)] for i, b in enumerate(data))
    Path(str(path) + ".dec").write_bytes(out)
```

得到的 `.dec` 文件直接喂给 AssetRipper。

---

## 六、如果你想做类似的"伪装"（保护资源的角度）

如果你是 **游戏开发方**，想给自己游戏的 AssetBundle 增加一点门槛（劝退 99% 的扒资源），可以按防护强度选择：

### 推荐组合（性价比最高）

1. **Level 1 + 随机前缀**
   - 不要用固定 32 字节，**每个 bundle 用不同长度（16~256）**，前缀来自 bundle 自身的 hash
   - 运行时根据 bundle 文件名查找前缀长度，跳过这部分再调用 `AssetBundle.LoadFromMemory`
   - 成本极低，但能挡掉自动批处理工具

2. **Level 1 + 短 XOR 头部**
   - 前 N 字节（例如 256B）用随机 key XOR，N 字节之后是真正 bundle
   - Key 存在 native so 里，IL2CPP 还原成本高
   - 挡掉绝大部分 AssetStudio 用户

3. **关键资源走 Level 4 真加密**
   - 99% 的资源用 Level 1（性能无损），仅核心素材（剧情图、关键 prefab）用 AES
   - 兼顾性能和保护成本

### 真正的硬保护（米哈游级别）

- IL2CPP + global-metadata 加密（运行时解密）
- AssetBundle 走自定义格式，运行时从 `LoadFromMemory` 喂入解密后的 byte[]
- 关键 native 函数 OLLVM 混淆
- 资源 CDN 端再加一层签名

**注意成本**：这一档需要长期维护，不是"一招打死"的事情 —— 而且最终所有解密都在客户端跑，给足够时间一定能被破解。

### 反例（不要做的）

- ❌ 整个 bundle 用同一个固定 key XOR（10 分钟被破）
- ❌ 用 RSA 之类的非对称算法做整文件加密（性能爆炸）
- ❌ 加密整个 `.resS` 流（贴图加载会卡顿）

---

## 七、本仓库中相关的代码位置

AssetRipper 自身**不处理**这种伪装 —— 它假设输入是标准 bundle。所以处理伪装文件的工作流是：

1. **预处理**（外部脚本剥离/解密）
2. 把还原后的 bundle 放进 AssetRipper
3. 走正常导出流程

如果以后要让 AssetRipper 内置识别 Level 1 类型的伪装，最合适的扩展点是：

- [Source/AssetRipper.IO.Files/](Source/AssetRipper.IO.Files/) 下的 bundle 头识别逻辑
- 在 `BundleFile` 解析之前加一层"预扫描"：在前 4KB 内搜 `UnityFS\0`，找到就跳到那个 offset 再开始解析

不过这条路有副作用 —— 误判合法的"嵌入式 bundle"（比如 bundle 里又嵌了 bundle）会变多，最好做成可选 flag。

---

## 八、参考

- mystery-town 案例的记忆：[mystery-town-ab-prefix](../../../Users/STZ879/.claude/projects/c--Work-AssetRipper/memory/mystery-town-ab-prefix.md)
- UnityFS bundle 格式：参考 [Source/AssetRipper.IO.Files/BundleFiles/](Source/AssetRipper.IO.Files/BundleFiles/) 中的实现
- 同类工具如何处理：AssetStudioMod 支持 XOR 解密插件（`Encryption` 子目录）
