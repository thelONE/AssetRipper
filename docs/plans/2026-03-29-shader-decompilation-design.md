# Shader 反编译设计方案

## 概述

**目标：** 实现 Unity Shader 的反编译功能，将编译后的 GPU 字节码还原为可编译、可运行的 ShaderLab + HLSL 代码。

**背景：** 当前 AssetRipper 仅能生成空的 Shader 占位（`DummyShaderTextExporter`），旧的实验性反编译器因质量不佳已被移除（commit `09221814d`，约 11,900 行）。Premium 版本的实验性反编译功能不提供源码，因此需要自研。

**核心策略：** 混合方案 — 成熟外部工具（SPIRV-Cross）做字节码反编译，Claude AI 做统一后处理精修，C# 自研 ShaderLab 结构重建。

---

## 设计决策摘要

| 决策点 | 选择 |
|--------|------|
| 输出格式 | ShaderLab + HLSL（Unity 标准，所有平台可重编译） |
| 反编译路线 | 混合：外部工具 + AI 后处理 |
| 外部工具集成方式 | 子进程调用（CLI 包装），后续可优化为 P/Invoke |
| Shader 变体处理 | 反编译基础变体，关键字信息作为注释保留 |
| AI 角色 | 统一精修层：所有路径的输出均经过 AI 优化 |
| ShaderLab 还原程度 | 完整还原（Properties, RenderState, Tags, Fallback 等） |
| 目标平台优先级 | Android (SPIR-V) > PC (D3D11/D3D12) > 其他 |

---

## 整体架构

### 数据流

```
Unity Shader Asset
       │
       ▼
  ┌─────────────┐
  │ ShaderLab   │  ← 从 ParsedForm 还原
  │ 结构重建    │    (Properties, Pass, RenderState, Tags, Fallback...)
  └──────┬──────┘
         │
         ▼ 每个 Pass 中的 GPU Program
  ┌──────────────────────────────────┐
  │  字节码提取 & 平台识别            │
  │  (从 SerializedProgram 中读取)   │
  └──────┬───────────────┬───────────┘
         │               │
    SPIR-V/SMOLV     DXBC/DXIL
         │               │
         ▼               ▼
   Smolv解压 →     D3DDisassemble
   SPIRV-Cross       (汇编文本)
   (→初步HLSL)       (→初步文本)
         │               │
         └───────┬───────┘
                 ▼
          ┌─────────────┐
          │  AI 精修层   │  ← Claude API
          │  统一后处理  │
          └──────┬──────┘
                 ▼
          最终 HLSL 代码
                 │
                 ▼
       拼装进 ShaderLab 框架
                 │
                 ▼
         输出 .shader 文件
```

### 核心模块

| 模块 | 职责 | 位置（建议） |
|------|------|-------------|
| ShaderLab Reconstructor | 从 ParsedForm 重建完整 ShaderLab 结构 | `Source/AssetRipper.Export.UnityProjects/Shaders/` |
| Bytecode Extractor | 从序列化数据中提取各平台字节码 | `Source/AssetRipper.Export.UnityProjects/Shaders/` |
| SPIR-V Pipeline | Smolv 解压 + SPIRV-Cross CLI 调用 → 初步 HLSL | `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/` |
| D3D Pipeline | D3DDisassemble 生成汇编文本 | `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/` |
| AI Refinement Layer | 调用 Claude API 统一精修 HLSL 输出 | `Source/AssetRipper.Export.UnityProjects/Shaders/Decompilation/` |
| ShaderLab Assembler | 将 HLSL 代码嵌入 ShaderLab 结构，输出最终文件 | `Source/AssetRipper.Export.UnityProjects/Shaders/` |

---

## 模块详细设计

### 模块一：ShaderLab 结构重建

从 `ParsedForm` 元数据还原完整 ShaderLab 框架。这是整个流程中确定性最高的部分，不需要 AI 参与。

**需要还原的元素：**

```shaderlab
Shader "Original/Name" {              ← ParsedForm.Name
    Properties {                       ← ParsedForm.PropInfo.Props[]
        _MainTex ("Texture", 2D) = "white" {}
        _Color ("Color", Color) = (1,1,1,1)
        // 支持类型：Float, Range, Color, Vector, 2D, 3D, Cube, Int
    }
    SubShader {                        ← ParsedForm.SubShaders[]
        Tags { "RenderType"="Opaque" "Queue"="Geometry" }

        Pass {                         ← SubShader.Passes[]
            Name "FORWARD"
            Tags { "LightMode"="ForwardBase" }

            // RenderState 完整还原：
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite On
            ZTest LEqual
            Cull Back
            Stencil { Ref 1 Comp Always Pass Replace }

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            // ... 反编译的 HLSL 代码 ...
            ENDHLSL
        }
    }
    Fallback "Original/Fallback"       ← ParsedForm.FallbackName
    CustomEditor "EditorName"          ← ParsedForm.CustomEditorName
}
```

**现有代码基础：**
- `DummyShaderTextExporter` 已实现 Properties 提取逻辑，可复用
- `SerializedPropertyExtensions` 提供了属性类型映射方法（`GetTypeString`, `GetDefaultValue` 等）
- `SerializedPropertyType` 枚举：Color, Vector, Float, Range, Texture, Int
- `SerializedPropertyFlag` 枚举：HideInInspector, PerRendererData, NoScaleOffset, Normal, HDR 等

**需要新增的工作：**
- RenderState 完整序列化（Blend, ZWrite, ZTest, Cull, Stencil, ColorMask, Offset 等）
- Tags 序列化
- 多 SubShader / 多 Pass 结构遍历
- Fallback 和 CustomEditor 输出

---

### 模块二：字节码提取

从 `SerializedProgram` / `ShaderSubProgramBlob` 中提取各平台编译后的字节码。

**提取流程：**

1. 遍历所有 Pass 的所有 Program（vertex / fragment / geometry / hull / domain）
2. 从 `ShaderSubProgramBlob` 中解压字节码（LZ4 压缩）
3. 根据 `ShaderGpuProgramType` 识别平台，分发到对应管线

**平台优先级策略：**

同一个 Program 可能有多个平台的字节码。由于最终统一输出 HLSL，按以下优先级选择最佳源：

| 优先级 | 平台 | 原因 |
|--------|------|------|
| 1 | SPIRV (Vulkan) | SPIRV-Cross 转 HLSL 质量最高，工具最成熟 |
| 2 | DXBC (D3D11 SM5.0) | 信息完整，D3DDisassemble + AI 可处理 |
| 3 | DXIL (D3D12) | 较新格式，工具支持不如 DXBC |
| 4 | OpenGL ES 3.x | 已是 GLSL，但转回 HLSL 会有精度损失 |
| 5 | Metal | 工具链支持较少 |

**GPU Program Type 枚举对应关系：**

```
SPIR-V 管线：ShaderGpuProgramType.SPIRV (25)
D3D 管线：  DX11VertexSM40 (15), DX11VertexSM50 (16),
            DX11PixelSM40 (17), DX11PixelSM50 (18),
            DX11GeometrySM40 (19), DX11GeometrySM50 (20),
            DX11HullSM50 (21), DX11DomainSM50 (22)
OpenGL：    GLES3 (3), GLES31 (2), GLES31AEP (1), GLCore32/41/43 (6-8)
Metal：     MetalVS (23), MetalFS (24)
```

**参考代码：** 被删除的 `ShaderSubProgram`（353 行）和 `ShaderSubProgramBlob`（132 行）中有完整的解析逻辑，需要适配当前架构重写。

---

### 模块三：SPIR-V 管线（第一优先实现）

这是主力路径，覆盖所有 Android（Vulkan）游戏的 shader。

**流程：**

```
SMOLV 压缩字节码
    │
    ▼ SmolvDecoder.Decode(byte[] data) → byte[]
原始 SPIR-V 二进制
    │
    ▼ 写入临时文件（.spv）
spirv-cross --hlsl --shader-model 50 input.spv -o output.hlsl
    │
    ▼ 读取输出文件
初步 HLSL 代码 → 交给 AI 精修层
```

**Smolv 解压（已有代码）：**
- 位置：`Source/Smolv/SmolvDecoder.cs`
- 命名空间：`Smolv`
- 关键 API：`SmolvDecoder.Decode(byte[] data) → byte[]?`
- 支持 SMOL-V 版本 1.0 ~ 1.3

**SPIRV-Cross 调用：**
- 工具：[SPIRV-Cross](https://github.com/KhronosGroup/SPIRV-Cross)（Khronos 官方）
- 调用方式：`Process.Start("spirv-cross", args)`
- 关键参数：
  - `--hlsl` — 输出 HLSL
  - `--shader-model 50` — 目标 Shader Model 5.0
  - `--hlsl-enable-compat` — 启用兼容模式
  - `-o output.hlsl` — 输出文件路径
- 分发方式：将预编译的 `spirv-cross` 二进制文件打包在工具目录中

**SPIRV-Cross 输出特点：**
- 生成合法可编译的 HLSL
- 变量名使用 SPIR-V ID（如 `_28`、`_35`），需要后续 AI 精修还原
- 缺少 Unity 特有宏和 include（如 `UnityCG.cginc`、`UNITY_MATRIX_MVP`）
- 结构和语义正确

---

### 模块四：D3D 管线（阶段四实现）

覆盖 PC 平台（D3D11/D3D12）的 shader。

**流程：**

```
DXBC 字节码
    │
    ▼ 写入临时文件（.dxbc）
D3DDisassemble（d3dcompiler_47.dll）
    │
    ▼
汇编文本（如 "dp3 r0.x, v0.xyzx, v0.xyzx"）
    │
    ▼ 交给 AI 精修层（含汇编→HLSL 翻译）
HLSL 代码
```

**D3DDisassemble 调用方式：**

`D3DDisassemble` 不是命令行工具，而是 `d3dcompiler_47.dll` 的导出函数。有两种集成方式：

1. **写一个简单的 C++ CLI 包装工具** — 接收 .dxbc 文件，调用 D3DDisassemble，输出汇编文本
2. **C# P/Invoke 直接调用** — 在 C# 中声明 `D3DDisassemble` 的 P/Invoke 签名

建议先用方案 1（与 SPIRV-Cross 保持一致的子进程调用模式），后续按需优化。

**AI 在 D3D 管线中的特殊角色：**

与 SPIR-V 管线不同，D3D 管线中 AI 需要承担更重的翻译工作 — 将汇编指令转为 HLSL 源码（而非仅做精修）。需要设计专门的 prompt 模板。

---

### 模块五：AI 精修层

所有管线的输出统一经过 AI 后处理，提升代码质量。

**输入：**

```
┌────────────────────────────────────────────────────┐
│ 提供给 AI 的上下文：                                │
│                                                    │
│ 1. 初步 HLSL 代码（SPIRV-Cross 输出 / D3D 汇编）   │
│ 2. Shader 属性列表（名称、类型、默认值）             │
│ 3. Pass 信息（名称、Tags、Shader 类型）             │
│ 4. 绑定信息（ConstantBuffer、Texture、Sampler）     │
│ 5. 目标：输出可编译的 Unity HLSL shader 代码        │
└────────────────────────────────────────────────────┘
```

**AI 的具体任务：**

| 任务 | 说明 | 示例 |
|------|------|------|
| 变量名还原 | 结合 Properties 元数据，将 SPIR-V ID 还原为有意义的名称 | `_28` → `_MainTex` |
| Properties 匹配 | 确保 HLSL 中使用的变量与 ShaderLab Properties 声明一致 | 类型、名称对齐 |
| Unity 宏补全 | 添加必要的 Unity include 和宏替换 | `#include "UnityCG.cginc"` |
| 语义标注 | 确保 vertex input/output 语义正确 | `POSITION`, `TEXCOORD0` |
| 语法修复 | 修复可能的编译错误 | 类型不匹配、未声明变量 |
| 可读性优化 | 改善代码结构和命名 | 合并冗余表达式 |
| D3D 汇编翻译 | （仅 D3D 管线）将汇编指令翻译为 HLSL | `dp3 r0.x, ...` → `float x = dot(...)` |

**API 调用方式：**
- 调用 Claude API（`claude-sonnet-4-6` 或 `claude-opus-4-6`）
- 将初步 HLSL + 元数据作为 prompt 发送
- 设计专门的 system prompt 和 few-shot 示例
- 处理 token 限制（大型 shader 可能需要分段处理）
- 错误重试机制

**Prompt 模板设计要点：**
- 明确告诉 AI 这是 Unity shader，需要遵循 Unity HLSL 规范
- 提供完整的 Properties 列表作为变量名参考
- 要求输出仅包含 HLSL 代码，不要解释
- 对于 D3D 汇编翻译，提供常见指令的对照表作为 few-shot

**注意事项：**
- 需要处理 API 不可用的降级方案（直接使用 SPIRV-Cross 裸输出）
- 大量 shader 的 API 调用成本和速率限制
- 考虑缓存机制：相同字节码不重复调用 AI

---

### 模块六：ShaderLab 拼装输出

将精修后的 HLSL 代码嵌入 ShaderLab 结构，生成最终的 `.shader` 文件。

**拼装逻辑：**

1. 从 ShaderLab Reconstructor 获取整体框架（Properties, SubShader, Pass 结构, RenderState）
2. 对每个 Pass：
   - 插入 `HLSLPROGRAM` / `ENDHLSL` 块
   - 添加 `#pragma vertex vert` / `#pragma fragment frag` 等声明
   - 嵌入 AI 精修后的 HLSL 代码
3. 添加 Fallback 和 CustomEditor
4. 写入 `.shader` 文件

**关键字注释保留：**

```shaderlab
// Shader Keywords (for reference):
// multi_compile: FOG_LINEAR FOG_EXP FOG_EXP2
// shader_feature: _NORMALMAP _PARALLAXMAP
// Note: This shader was decompiled from the base variant (no keywords active).
// Keyword-dependent branches are not preserved.
```

---

## 实施阶段

### 阶段一：最小可行验证（MVP）

**目标：** 拿一个真实 Android 游戏的 shader 跑通 SPIR-V 全流程，验证可行性。

**范围：**
- ShaderLab 基础结构重建（Properties + 单 Pass 框架 + 核心 RenderState）
- SPIR-V 管线：Smolv 解压 → SPIRV-Cross CLI 调用 → 初步 HLSL
- 拼装输出 .shader 文件（不经过 AI，先验证 SPIRV-Cross 裸输出效果）
- 新建 Exporter 类（如 `DecompiledShaderExporter`）注册到导出流程

**验收标准：**
- 输出的 .shader 文件能被 Unity Editor 导入且无编译错误
- 视觉效果与原始 shader 基本一致

**预估工作量：中等**
- Smolv 解压代码已有
- SPIRV-Cross 只需调用 CLI
- 主要工作在 ShaderLab 结构重建和字节码提取

### 阶段二：AI 精修集成

**目标：** 接入 Claude API，提升反编译 HLSL 的质量。

**范围：**
- 接入 Claude API（Anthropic SDK for .NET）
- 设计 prompt 模板（HLSL + 元数据 → 精修 HLSL）
- 变量名还原、Unity 宏补全
- 处理 API 调用的错误重试和 token 限制
- 结果缓存机制（避免重复调用）

**验收标准：**
- 精修后的 HLSL 变量名与 Properties 一致
- 包含正确的 Unity include 和宏
- 代码可读性显著提升

**预估工作量：中等** — API 调用简单，难点在 prompt 工程和结果质量调优

### 阶段三：完善 ShaderLab 还原

**目标：** 完整还原所有 ShaderLab 元素。

**范围：**
- 完整 RenderState 还原（Stencil 全部参数、所有 Blend 模式、ColorMask、Offset 等）
- 多 SubShader / 多 Pass 完整支持
- Tags 完整还原
- Fallback 和 CustomEditor
- 关键字信息注释输出
- 边界情况处理（缺失数据、异常格式）

**预估工作量：中小** — 确定性高，字段映射的体力活

### 阶段四：D3D 管线扩展

**目标：** 支持 PC 平台 D3D11/D3D12 shader。

**范围：**
- D3DDisassemble CLI 包装工具
- D3D 汇编→HLSL 的 AI 翻译 prompt 设计
- DXBC 和 DXIL 格式支持
- 与 SPIR-V 管线统一的输出格式

**预估工作量：中等** — D3DDisassemble 集成简单，AI 汇编翻译的 prompt 工程是难点

---

## 风险与注意事项

| 风险 | 影响 | 缓解措施 |
|------|------|----------|
| SPIRV-Cross 输出的 HLSL 无法直接在 Unity 编译 | 阶段一阻塞 | 提前用真实 shader 测试，了解常见问题模式 |
| AI 精修结果不稳定 | 输出质量波动 | 设计严格的 prompt、few-shot 示例、输出验证 |
| 大型 shader 超出 AI token 限制 | 无法处理复杂 shader | 分段处理策略、仅精修关键部分 |
| API 调用成本 | 大量 shader 时费用高 | 缓存机制、批量处理优化 |
| Unity 版本兼容性 | 不同版本序列化格式不同 | 参考旧代码中的版本判断逻辑 |
| D3D 汇编→HLSL 翻译质量 | AI 可能产生错误代码 | 编译验证 + 自动修复循环 |

---

## 外部依赖

| 依赖 | 用途 | 获取方式 |
|------|------|----------|
| [SPIRV-Cross](https://github.com/KhronosGroup/SPIRV-Cross) | SPIR-V → HLSL 转换 | GitHub Releases 预编译二进制 |
| [d3dcompiler_47.dll](https://learn.microsoft.com/en-us/windows/win32/direct3dhlsl/d3dcompile) | DXBC → 汇编文本 | Windows 系统自带 |
| [Anthropic Claude API](https://docs.anthropic.com/en/api) | AI 精修层 | API Key |
| Smolv（已有） | SMOL-V → SPIR-V 解压 | `Source/Smolv/` |
