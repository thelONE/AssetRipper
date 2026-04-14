---
name: shader-refine
description: Use when the user asks to refine, convert, or clean up decompiled Unity shader files - converts GLSL (from HLSLcc/AssetRipper) to Cg/HLSL CGPROGRAM format with meaningful variable names, Chinese comments, and original GLSL preserved
---

# Shader Refine

Convert decompiled Unity GLES GLSL shaders to clean, readable Cg/HLSL format.

## When to Use

- User has `.shader` files containing `GLSLPROGRAM/ENDGLSL` blocks with HLSLcc-generated GLSL
- User asks to "refine", "clean up", "convert to Cg", or "make readable" a shader
- Shader contains `u_xlat*` auto-generated variable names

## Input/Output

**Input:** ShaderLab `.shader` file with `GLSLPROGRAM` blocks containing compiled GLES GLSL (from AssetRipper or similar tools)

**Output:** Same ShaderLab structure with `CGPROGRAM` blocks containing clean Cg/HLSL + original GLSL in comment block at end

## Conversion Rules

### Language Conversion

| GLSL | Cg/HLSL |
|------|---------|
| `GLSLPROGRAM` / `ENDGLSL` | `CGPROGRAM` / `ENDCG` |
| `vec2/3/4` | `float2/3/4` |
| `mat2/3/4` | `float2x2/3x3/4x4` |
| `texture2D()` | `tex2D()` |
| `textureCube()` | `texCUBE()` |
| `mix()` | `lerp()` |
| `fract()` | `frac()` |
| `mod()` | `fmod()` |
| `inversesqrt()` | `rsqrt()` |
| `clamp(x, 0.0, 1.0)` | `saturate(x)` |
| `#define SV_Target0 gl_FragData[0]` | use `SV_Target` return semantic |

### Structural Conversion

1. Split `#ifdef VERTEX` / `#ifdef FRAGMENT` into separate `vert()` and `frag()` functions
2. Add `#pragma vertex vert`, `#pragma fragment frag`, `#include "UnityCG.cginc"`
3. Create `appdata` and `v2f` structs with Unity semantics:
   - `attribute highp vec4 in_POSITION0` → `float4 vertex : POSITION`
   - `attribute highp vec2 in_TEXCOORD0` → `float2 texcoord : TEXCOORD0`
   - `attribute highp vec4 in_COLOR0` → `float4 color : COLOR`
   - `varying` → fields in `v2f` struct with matching semantics
   - `gl_Position` → `SV_POSITION`
4. Remove all precision qualifiers (`mediump`, `highp`, `lowp`)
5. `_Time` is provided by UnityCG.cginc — do NOT redeclare it

### Matrix Replacement

| HLSLcc Pattern | Unity Equivalent |
|----------------|-----------------|
| `hlslcc_mtx4x4unity_ObjectToWorld[4]` manual multiply | `mul(unity_ObjectToWorld, vertex)` or `UnityObjectToClipPos(vertex)` |
| `hlslcc_mtx4x4unity_MatrixVP[4]` manual multiply | `mul(UNITY_MATRIX_VP, worldPos)` |
| `hlslcc_mtx4x4unity_WorldToObject[4]` | `unity_WorldToObject` |
| Full MVP chain (ObjectToWorld then MatrixVP) | `UnityObjectToClipPos(v.vertex)` |

### Variable Renaming

ALL `u_xlat*` / `u_xlatb*` / `u_xlati*` variables must be renamed to meaningful names based on what they compute. Trace the data flow to determine purpose:
- Distance calculations → `distToCenter`, `radius`
- UV transforms → `crackU`, `scrollOffset`
- Color operations → `baseColor`, `blendResult`
- Masks → `fadeMask`, `circleMask`
- Conditionals → `isVisible`, `aboveThreshold`

### Recognize Common Patterns

| Compiled Pattern | Meaning |
|-----------------|---------|
| `t * t * (3.0 - 2.0 * t)` | `smoothstep` polynomial |
| `1.0 - smoothstep(...)` | Inverted smoothstep (opaque inside, transparent outside) |
| `color * color.wwww` | Premultiplied alpha |
| `exp2(log2(x) * n)` | `pow(x, n)` |
| `sign(x) * floor(abs(x))` | `trunc(x)` |
| `sign(x) * frac(abs(x))` | Signed fractional (scroll wrapping) |
| `frac(seed * sin(y * bigConst))` | Hash function (pseudo-random) |
| Polynomial with ~0.33, ~0.18, ~0.085 coefficients | Fast `atan2` approximation |

## Comment Style

ALL comments must be in **Chinese (中文)**.

Write as if teaching a beginner shader developer:
- Explain **WHY** each section exists, not just what it does
- Explain shader concepts when they first appear (什么是 smoothstep, Stencil Buffer 的作用, 为什么 ZWrite Off)
- Use analogies and plain language
- Add a header comment block summarizing the shader's overall visual effect

Example:
```hlsl
// === 第一步：计算时间动画 ===
// 裂缝效果需要随时间逐步展开。我们把总动画时间分成多个"步骤"，
// 每一步裂缝会向外扩展一圈，就像石头扔进水里的波纹一样。
float stepDuration = _CrackAnimationDuration / stepCount;
```

## Original GLSL Preservation

At the very end of the file (after closing `}`), append the complete original GLSL:

```
/*
=== 原始反编译 GLSL 代码（供参考）===
以下是从游戏资源中提取的原始 GLES GLSL 着色器代码。
上方的 Cg/HLSL 版本是基于此代码转换而来，功能完全等价。

[complete original GLSLPROGRAM...ENDGLSL block]
*/
```

## ShaderLab Structure

Keep the ShaderLab wrapper **exactly as-is**:
- Properties block unchanged
- Tags unchanged
- All render states unchanged (Blend, ZWrite, ZTest, Cull, Stencil, ColorMask, etc.)
- Fallback and CustomEditor unchanged
- Only transform the code inside `GLSLPROGRAM/ENDGLSL` blocks

## Multi-Pass Shaders

Shader Graph shaders often have multiple passes (ForwardBase + ShadowCaster). Convert ALL passes independently. Each pass gets its own `vert`/`frag` pair and structs.

## Critical Rule

**Mathematical equivalence MUST be preserved.** The converted shader must produce identical visual results. Do not simplify math, change algorithms, or "optimize" the logic. Only change language syntax and variable names.

## Batch Processing

When processing multiple files, use parallel Agent calls (one per file or small batches of 5-6) for efficiency. Each agent reads the source, converts, and writes the output.
