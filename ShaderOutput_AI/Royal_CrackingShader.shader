// ============================================================================
// Royal/CrackingShader 着色器
// ============================================================================
// 【整体说明】
// 这是一个"裂缝扩散"动画着色器，用于在 UI 或 2D 场景中显示裂缝出现和扩散的效果。
//
// 工作原理：
//   1. 使用一张裂缝纹理 (_FirstCracks)，根据 _CryptexWidth/_CryptexHeight 缩放 UV
//   2. 通过一个"圆形遮罩"（Circle Fade）控制裂缝从指定中心点向外扩散
//   3. 扩散是"阶梯式"的——裂缝分多步（_CrackStepCount）依次展开
//   4. 每一步的扩散半径随时间增加，使用 smoothstep 实现平滑过渡
//   5. _CrackReveal 控制裂缝是否可见（开关）
//   6. 最终在两个阶段（当前步和下一步）之间混合，避免突变
//
// 常见用途：游戏中的破碎效果、密码箱（Cryptex）解锁动画等。
// ============================================================================

Shader "Royal/CrackingShader" {
    Properties {
        _FirstCracks ("First Cracks", 2D) = "white" {}
        _CrackThickness ("Crack Thickness", Range(-0.5, 0.2)) = 0.05
        _CrackReveal ("Crack Reveal", Float) = 0
        _CrackRevealStartTime ("_CrackRevealStartTime", Float) = 0
        _CryptexHeight ("Crack Height", Float) = 0
        _CryptexWidth ("Crack Width", Float) = 0
        _CrackStepCount ("Crack Step Count", Float) = 5
        _CrackAnimationDuration ("Crack Animation Duration", Float) = 0.6
        _CircleFade_PosX_1 ("_CircleFade_PosX_1", Range(-1, 2)) = 0.5
        _CircleFade_PosY_1 ("_CircleFade_PosY_1", Range(-1, 2)) = 0.5
        _CircleFade_Dist_1 ("_CircleFade_Dist_1", Range(0, 1)) = 0.02
        [HideInInspector] _StencilComp ("Stencil Comparison", Float) = 8
        [HideInInspector] _Stencil ("Stencil ID", Float) = 0
        [HideInInspector] _StencilOp ("Stencil Operation", Float) = 0
        [HideInInspector] _StencilWriteMask ("Stencil Write Mask", Float) = 255
        [HideInInspector] _StencilReadMask ("Stencil Read Mask", Float) = 255
        [HideInInspector] _ColorMask ("Color Mask", Float) = 15
    }
    SubShader {
        Tags {
            "CanUseSpriteAtlas" = "true"
            "IgnoreProjector" = "true"
            "PreviewType" = "Quad"
            "Queue" = "Transparent"
            "RenderType" = "Transparent"
        }
        Pass {
            Tags {
                "CanUseSpriteAtlas" = "true"
                "IgnoreProjector" = "true"
                "PreviewType" = "Quad"
                "Queue" = "Transparent"
                "RenderType" = "Transparent"
            }

            // 【混合模式】SrcAlpha OneMinusSrcAlpha = 标准透明混合
            // 与 Blend One OneMinusSrcAlpha（预乘alpha）不同，
            // 这里源颜色还没有乘过 alpha。
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // --- 属性 ---
            sampler2D _FirstCracks;     // 裂缝纹理
            float _CircleFade_PosX_1;   // 圆形遮罩中心 X
            float _CircleFade_PosY_1;   // 圆形遮罩中心 Y
            float _CircleFade_Dist_1;   // 圆形遮罩过渡距离（越小边缘越锐利）
            int _CrackStepCount;        // 裂缝扩散总步数
            float _CrackAnimationDuration; // 动画总时长
            float _CrackRevealStartTime;   // 动画开始时间
            float _CryptexHeight;       // 密码箱高度（用于 UV 缩放）
            float _CryptexWidth;        // 密码箱宽度（用于 UV 缩放）
            int _CrackReveal;           // 裂缝可见开关（0=隐藏, 非0=显示）
            // 注意：_Time 由 UnityCG.cginc 自动提供，不需要手动声明

            // --- 辅助函数 ---
            // 【什么是 trunc？】截断函数，去掉小数部分，只保留整数部分。
            // 例如 trunc(2.7) = 2, trunc(-1.3) = -1
            // HLSL 内置了 trunc()，但为了与原始 GLSL 行为完全一致，我们显式定义。
            // 实际上 Cg/HLSL 已经有 trunc，这里保留以确保数学等价。

            struct appdata {
                float4 vertex : POSITION;
                float2 uv     : TEXCOORD0;
                float4 color  : COLOR;
            };

            struct v2f {
                float4 pos   : SV_POSITION;
                float2 uv    : TEXCOORD0;
                float4 color : COLOR0;
            };

            v2f vert(appdata v) {
                v2f o;
                // 传递 UV（这个着色器不做 Tiling/Offset 变换）
                o.uv = v.uv;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.color = v.color;
                return o;
            }

            float4 frag(v2f i) : SV_Target {
                // --- 步骤 1：计算时间和动画进度 ---
                // 每一步的时间长度
                float stepCount = (float)_CrackStepCount;
                float stepDuration = _CrackAnimationDuration / stepCount;

                // 加一点余量（*1.05）避免边界问题
                float expandedStep = stepDuration * 1.04999995;

                // 从动画开始到现在经过了多少时间（clamp 到 0~1）
                float elapsed = _Time.y - _CrackRevealStartTime;
                elapsed = saturate(elapsed);

                // 当前处于第几步（截断取整）
                float currentStepFloat = trunc(elapsed / expandedStep);
                float currentStepTime = expandedStep * currentStepFloat;

                // 当前步是否已经开始？（时间 >= 该步的起始时间）
                bool stepStarted = (elapsed >= currentStepTime);
                float stepMask = stepStarted ? 1.0 : 0.0;

                // --- 步骤 2：计算圆形遮罩半径 ---
                // 【什么是圆形遮罩？】
                // 想象一个从中心点向外扩展的圆圈。
                // 圆圈内部显示裂缝，外部不显示。
                // 每一步圆圈变大一点。
                float maxDim = max(_CryptexHeight, _CryptexWidth);
                float2 radiusParams = float2(0.300000012, 0.75) / float2(maxDim, maxDim);

                float radiusRange = (-radiusParams.y) + 0.639999986;
                float radiusPerStep = radiusRange / stepCount;

                // 当前步的半径增量
                float radiusOffset = radiusPerStep * stepMask;
                float baseRadius = (-radiusParams.x) + radiusParams.y;
                float currentRadius = radiusOffset * currentStepFloat + baseRadius;

                // --- 步骤 3：计算像素到遮罩中心的距离 ---
                float2 toCenter = float2(_CircleFade_PosX_1, _CircleFade_PosY_1) - i.uv;
                float dist = sqrt(dot(toCenter, toCenter));

                // --- 步骤 4：用 smoothstep 做平滑过渡 ---
                // 【什么是 smoothstep？】
                // smoothstep 是一个"平滑阶梯函数"，在两个值之间做平滑过渡。
                // 这里我们手动实现：先线性映射，再用 3t^2 - 2t^3 曲线平滑。
                // 效果：圆圈边缘不会是锐利的线，而是有一个渐变过渡带。
                float fadeFactor = (dist - currentRadius) / _CircleFade_Dist_1;
                fadeFactor = saturate(fadeFactor);
                float smoothFade = fadeFactor * -2.0 + 3.0; // smoothstep 的多项式部分
                fadeFactor = fadeFactor * fadeFactor;
                float circleAlpha = 1.0 - smoothFade * fadeFactor; // 反转：圆内=1, 圆外=0

                // --- 步骤 5：采样裂缝纹理 ---
                // UV 缩放：把像素坐标映射到裂缝纹理的正确位置
                float uvOffsetY = (-_CryptexHeight) * 0.0454545468 + 0.5;
                float scaledY = i.uv.y * _CryptexHeight * 0.0909090936 + uvOffsetY;

                float uvOffsetX = (-_CryptexWidth) * 0.055555556 + 0.5;
                float scaledX = i.uv.x * _CryptexWidth * 0.111111112 + uvOffsetX;

                float4 crackTex = tex2D(_FirstCracks, float2(scaledX, scaledY));

                // --- 步骤 6：组合当前步的裂缝 ---
                // 把圆形遮罩应用到裂缝纹理的 alpha 上
                float4 crackWithAlpha;
                crackWithAlpha.xyz = crackTex.xyz;
                crackWithAlpha.w = circleAlpha * crackTex.w;

                // 乘以 _CrackReveal 控制可见性，alpha 加倍增强效果
                float revealFloat = (float)_CrackReveal;
                float4 revealedCrack = crackWithAlpha * revealFloat;
                revealedCrack = revealedCrack * float4(1.0, 1.0, 1.0, 2.0);

                // --- 步骤 7：计算下一步的圆形遮罩（用于混合） ---
                float nextStepFloat = trunc(elapsed / stepDuration);
                float nextStepTime = stepDuration * nextStepFloat;
                bool nextStepStarted = (elapsed >= nextStepTime);
                float nextStepMask = nextStepStarted ? 1.0 : 0.0;

                float nextRadius = radiusPerStep * nextStepMask;
                nextRadius = nextRadius * nextStepFloat + radiusParams.y;
                float nextFade = (dist - nextRadius) / _CircleFade_Dist_1;
                nextFade = saturate(nextFade);
                float nextSmooth = nextFade * -2.0 + 3.0;
                nextFade = nextFade * nextFade;
                float nextCircleAlpha = 1.0 - nextSmooth * nextFade;

                // 下一步的裂缝
                float4 nextCrack;
                nextCrack.xyz = crackTex.xyz;
                nextCrack.w = nextCircleAlpha * crackTex.w;
                float4 nextRevealed = revealFloat * nextCrack;

                // --- 步骤 8：根据阈值在两个阶段之间选择 ---
                // 如果 alpha >= 0.24，说明裂缝比较明显，用"下一步"的版本
                // 否则用"当前步"的版本（带更强的 alpha）
                // 这样可以在两个扩散阶段之间平滑过渡
                bool isVisible = (nextRevealed.w >= 0.239999995);
                float earlyMask = isVisible ? 0.0 : 1.0;
                float lateMask = isVisible ? 1.0 : 0.0;

                float4 output = revealedCrack * earlyMask + nextRevealed * lateMask;

                return output;
            }
            ENDCG
        }
    }
}

/*
=== 原始反编译 GLSL 代码（供参考）===
以下是从游戏资源中提取的原始 GLES GLSL 着色器代码。
上方的 Cg/HLSL 版本是基于此代码转换而来，功能完全等价。

GLSLPROGRAM
#ifdef VERTEX
#version 100

uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
attribute highp vec4 in_POSITION0;
attribute highp vec2 in_TEXCOORD0;
attribute highp vec4 in_COLOR0;
varying highp vec2 vs_TEXCOORD0;
varying highp vec4 vs_COLOR0;
vec4 u_xlat0;
vec4 u_xlat1;
void main()
{
    vs_TEXCOORD0.xy = in_TEXCOORD0.xy;
    u_xlat0 = in_POSITION0.yyyy * hlslcc_mtx4x4unity_ObjectToWorld[1];
    u_xlat0 = hlslcc_mtx4x4unity_ObjectToWorld[0] * in_POSITION0.xxxx + u_xlat0;
    u_xlat0 = hlslcc_mtx4x4unity_ObjectToWorld[2] * in_POSITION0.zzzz + u_xlat0;
    u_xlat0 = u_xlat0 + hlslcc_mtx4x4unity_ObjectToWorld[3];
    u_xlat1 = u_xlat0.yyyy * hlslcc_mtx4x4unity_MatrixVP[1];
    u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[0] * u_xlat0.xxxx + u_xlat1;
    u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[2] * u_xlat0.zzzz + u_xlat1;
    gl_Position = hlslcc_mtx4x4unity_MatrixVP[3] * u_xlat0.wwww + u_xlat1;
    vs_COLOR0 = in_COLOR0;
    return;
}

#endif
#ifdef FRAGMENT
#version 100

#ifdef GL_FRAGMENT_PRECISION_HIGH
    precision highp float;
#else
    precision mediump float;
#endif
precision highp int;
uniform 	vec4 _Time;
uniform 	float _CircleFade_PosX_1;
uniform 	float _CircleFade_PosY_1;
uniform 	float _CircleFade_Dist_1;
uniform 	int _CrackStepCount;
uniform 	float _CrackAnimationDuration;
uniform 	float _CrackRevealStartTime;
uniform 	float _CryptexHeight;
uniform 	float _CryptexWidth;
uniform 	int _CrackReveal;
uniform lowp sampler2D _FirstCracks;
varying highp vec2 vs_TEXCOORD0;
#define SV_Target0 gl_FragData[0]
vec4 u_xlat0;
vec2 u_xlat1;
bool u_xlatb1;
vec4 u_xlat2;
lowp vec4 u_xlat10_2;
vec4 u_xlat3;
vec4 u_xlat4;
float u_xlat5;
bool u_xlatb5;
vec2 u_xlat6;
float u_xlat10;
bool u_xlatb10;
float u_xlat12;
float u_xlat15;
float u_xlat16;
float trunc(float x) { return sign(x)*floor(abs(x)); }
vec2 trunc(vec2 x) { return sign(x)*floor(abs(x)); }
vec3 trunc(vec3 x) { return sign(x)*floor(abs(x)); }
vec4 trunc(vec4 x) { return sign(x)*floor(abs(x)); }

void main()
{
    u_xlat0.x = float(_CrackStepCount);
    u_xlat5 = _CrackAnimationDuration / u_xlat0.x;
    u_xlat10 = u_xlat5 * 1.04999995;
    u_xlat15 = _Time.y + (-_CrackRevealStartTime);
    u_xlat15 = clamp(u_xlat15, 0.0, 1.0);
    u_xlat1.x = u_xlat15 / u_xlat10;
    u_xlat1.x = trunc(u_xlat1.x);
    u_xlat10 = u_xlat10 * u_xlat1.x;
    u_xlatb10 = u_xlat15>=u_xlat10;
    u_xlat10 = u_xlatb10 ? 1.0 : float(0.0);
    u_xlat6.x = max(_CryptexHeight, _CryptexWidth);
    u_xlat6.xy = vec2(0.300000012, 0.75) / u_xlat6.xx;
    u_xlat16 = (-u_xlat6.y) + 0.639999986;
    u_xlat0.x = u_xlat16 / u_xlat0.x;
    u_xlat10 = u_xlat0.x * u_xlat10;
    u_xlat6.x = (-u_xlat6.x) + u_xlat6.y;
    u_xlat10 = u_xlat10 * u_xlat1.x + u_xlat6.x;
    u_xlat1.xy = (-vs_TEXCOORD0.xy) + vec2(_CircleFade_PosX_1, _CircleFade_PosY_1);
    u_xlat1.x = dot(u_xlat1.xy, u_xlat1.xy);
    u_xlat1.x = sqrt(u_xlat1.x);
    u_xlat10 = (-u_xlat10) + u_xlat1.x;
    u_xlat6.x = float(1.0) / _CircleFade_Dist_1;
    u_xlat10 = u_xlat10 * u_xlat6.x;
    u_xlat10 = clamp(u_xlat10, 0.0, 1.0);
    u_xlat16 = u_xlat10 * -2.0 + 3.0;
    u_xlat10 = u_xlat10 * u_xlat10;
    u_xlat10 = (-u_xlat16) * u_xlat10 + 1.0;
    u_xlat16 = (-_CryptexHeight) * 0.0454545468 + 0.5;
    u_xlat2.x = vs_TEXCOORD0.y * _CryptexHeight;
    u_xlat2.y = u_xlat2.x * 0.0909090936 + u_xlat16;
    u_xlat16 = (-_CryptexWidth) * 0.055555556 + 0.5;
    u_xlat12 = vs_TEXCOORD0.x * _CryptexWidth;
    u_xlat2.x = u_xlat12 * 0.111111112 + u_xlat16;
    u_xlat10_2 = texture2D(_FirstCracks, u_xlat2.xy);
    u_xlat3.w = u_xlat10 * u_xlat10_2.w;
    u_xlat3.xyz = u_xlat10_2.xyz;
    u_xlat10 = float(_CrackReveal);
    u_xlat4 = u_xlat3 * vec4(u_xlat10);
    u_xlat4 = u_xlat4 * vec4(1.0, 1.0, 1.0, 2.0);
    u_xlat16 = u_xlat15 / u_xlat5;
    u_xlat16 = trunc(u_xlat16);
    u_xlat5 = u_xlat5 * u_xlat16;
    u_xlatb5 = u_xlat15>=u_xlat5;
    u_xlat5 = u_xlatb5 ? 1.0 : float(0.0);
    u_xlat0.x = u_xlat0.x * u_xlat5;
    u_xlat0.x = u_xlat0.x * u_xlat16 + u_xlat6.y;
    u_xlat0.x = (-u_xlat0.x) + u_xlat1.x;
    u_xlat0.x = u_xlat6.x * u_xlat0.x;
    u_xlat0.x = clamp(u_xlat0.x, 0.0, 1.0);
    u_xlat5 = u_xlat0.x * -2.0 + 3.0;
    u_xlat0.x = u_xlat0.x * u_xlat0.x;
    u_xlat0.x = (-u_xlat5) * u_xlat0.x + 1.0;
    u_xlat3.w = u_xlat0.x * u_xlat10_2.w;
    u_xlat0 = vec4(u_xlat10) * u_xlat3;
    u_xlatb1 = u_xlat0.w>=0.239999995;
    u_xlat6.x = (u_xlatb1) ? 0.0 : 1.0;
    u_xlat1.x = u_xlatb1 ? 1.0 : float(0.0);
    u_xlat2 = u_xlat4 * u_xlat6.xxxx;
    u_xlat0 = u_xlat1.xxxx * u_xlat0 + u_xlat2;
    SV_Target0 = u_xlat0;
    return;
}

#endif

ENDGLSL
*/
