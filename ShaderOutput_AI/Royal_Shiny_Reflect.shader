// ============================================================================
// Royal/Shiny_Reflect - Cg/HLSL 转换版
// ============================================================================
// 【着色器用途】
// 这是一个"闪亮反射"着色器，用于在2D精灵图上产生一道扫过的高光反射效果。
// 与 ShinyFXRotatable 不同，这个着色器的闪光是基于时间自动循环的，
// 不需要外部控制位置。
//
// 【核心原理】
// 1. 用 _Time 驱动闪光位置，经过 _SpeedMultiplier 和 _Speed 控制速度
// 2. 用 frac() 让时间循环，配合 _Interval 控制每次循环的间隔
// 3. 计算像素的"亮度位置"（基于UV对角线 + 灰度值）
// 4. 用 smoothstep 式的 falloff 产生平滑的闪光带
// 5. 最后用 _Transparency 和 _Alpha 混合闪光和原始颜色
// ============================================================================

Shader "Royal/Shiny_Reflect" {
    Properties {
        _MainTex ("Base (RGB)", 2D) = "white" {}
        _Color ("_Color", Vector) = (1,1,1,1)
        _Distortion ("Distortion", Range(0, 1)) = 0
        _FalloffRange ("FalloffRange", Range(0, 10)) = 0
        _Intensity ("Intensity", Range(0, 1)) = 0
        _Transparency ("Transparency", Range(0, 1)) = 1
        _Interval ("Interval", Range(0, 10)) = 3
        _StartOffset ("StartOffset", Range(0, 5)) = 2.4
        _SpeedMultiplier ("SpeedMultiplier", Range(0, 10)) = 3
        _Alpha ("Alpha", Range(0, 1)) = 1
        _StencilComp ("Stencil Comparison", Float) = 8
        _Stencil ("Stencil ID", Float) = 0
        _StencilOp ("Stencil Operation", Float) = 0
        _StencilWriteMask ("Stencil Write Mask", Float) = 255
        _StencilReadMask ("Stencil Read Mask", Float) = 255
        _ColorMask ("Color Mask", Float) = 15
        [HideInInspector] _TimeOffset ("_TimeOffset", Float) = 0
        [HideInInspector] _Speed ("_Speed", Float) = 0
    }
    SubShader {
        Tags { "IgnoreProjector" = "true" "Queue" = "Transparent" "RenderType" = "Transparent" }
        Pass {
            Tags { "IgnoreProjector" = "true" "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Off
            Stencil {
                ReadMask 0
                WriteMask 0
                Comp Disabled
            }

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------
            // 【Uniform 变量声明】
            // _FalloffRange: 闪光衰减宽度
            // _Intensity: 闪光强度
            // _Transparency: 最终透明度混合系数
            // _Alpha: 控制精灵整体透明度（1-_Alpha会被应用）
            // _TimeOffset: 时间偏移，让不同实例的闪光不同步
            // _Speed: 速度开关（0=停止）
            // _Interval: 循环间隔
            // _StartOffset: 起始偏移位置
            // _SpeedMultiplier: 速度倍率
            // ----------------------------------------------------------
            sampler2D _MainTex;
            float _FalloffRange;
            float _Intensity;
            float _Transparency;
            float _Alpha;
            float _TimeOffset;
            float _Speed;
            float _Interval;
            float _StartOffset;
            float _SpeedMultiplier;

            struct appdata
            {
                float4 vertex : POSITION;
                float4 color : COLOR;
                float2 texcoord : TEXCOORD0;
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float4 color : COLOR0;
            };

            // ----------------------------------------------------------
            // 【顶点着色器】
            // 标准变换，传递UV和顶点颜色。
            // ----------------------------------------------------------
            v2f vert(appdata v)
            {
                v2f o;
                o.uv = v.texcoord;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.color = v.color;
                return o;
            }

            // ----------------------------------------------------------
            // 【片元着色器】
            // 这个着色器的逻辑比较复杂，我们一步一步来看。
            // ----------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target
            {
                // --- 步骤1: 计算循环时间位置 ---
                // 用当前时间减去偏移，乘以速度参数，然后对 _Interval 取模
                // 这样闪光就会周期性地从一端扫到另一端
                float timeVal = (_Time.y - _TimeOffset) * _SpeedMultiplier * _Speed;
                float normalizedTime = timeVal / _Interval;

                // 手动实现带符号的 frac（保持正负号）
                // 为什么不直接用 fmod？因为原始代码需要处理负数情况
                bool isPositive = normalizedTime >= -normalizedTime;
                float fracTime = frac(abs(normalizedTime));
                fracTime = isPositive ? fracTime : -fracTime;

                // 闪光带的中心位置
                float shinePos = _StartOffset - fracTime * _Interval;
                shinePos += _FalloffRange * 0.5;

                // --- 步骤2: 计算像素的"亮度坐标" ---
                // 对角线公式: (-x + y + 1) 产生从左上到右下的梯度
                // 再乘以顶点颜色的R通道作为权重
                float diagonalGradient = (-i.uv.x + i.uv.y + 1.0) * i.color.r;

                // 采样主纹理
                fixed4 texColor = tex2D(_MainTex, i.uv);

                // 纹理颜色与顶点颜色混合
                float4 tintedColor = texColor * i.color;

                // 计算灰度值（人眼感知加权: R*0.299 + G*0.587 + B*0.114）
                float luminance = dot(tintedColor.rgb, float3(0.299, 0.587, 0.114));

                // 混合对角线梯度和灰度值
                float pixelPosition = diagonalGradient * 0.5 + luminance;

                // --- 步骤3: 用 smoothstep 衰减产生闪光强度 ---
                // 计算像素到闪光带的距离，用 FalloffRange 控制衰减
                float distToShine = shinePos - pixelPosition;
                float inverseFalloff = 1.0 / _FalloffRange;
                float falloffFactor = saturate(inverseFalloff * distToShine);

                // 手动 smoothstep: t^2 * (3 - 2t)
                float smoothVal = falloffFactor * falloffFactor * (3.0 - 2.0 * falloffFactor);

                // --- 步骤4: 生成最终的闪光 "帐篷" 形状 ---
                // 先反转smoothstep产生的值，取绝对值，再反转
                // 效果是产生一个中间最亮、两边衰减的"帐篷"形状
                float invertedSmooth = 1.0 - smoothVal * falloffFactor;
                float shineRamp = smoothVal * falloffFactor - invertedSmooth;
                float shineAmount = (1.0 - abs(shineRamp)) * _Intensity;

                // --- 步骤5: 混合闪光和原始颜色 ---
                float3 litColor = texColor.rgb * i.color.rgb + shineAmount;
                float alphaFactor = 1.0 - _Alpha;
                float modifiedAlpha = alphaFactor * tintedColor.a;
                float shineAlpha = shineAmount * modifiedAlpha;

                // 构建带闪光的颜色
                float4 withShine = float4(litColor, shineAlpha);

                // 用 _Transparency 在"带闪光颜色"和"白色+完全不透明"之间插值
                // 这里 lerp(withShine, float4(1,1,1,1), 0) 就是 withShine 本身
                // _Transparency 越大，越接近白色（越透明/越亮）
                float4 blendTarget = float4(1.0, 1.0, 1.0, shineAlpha);
                float4 finalColor = withShine + _Transparency * (blendTarget - withShine);

                return finalColor;
            }

            ENDCG
        }
    }
    Fallback "Sprites/Default"
}

// ============================================================================
// 【原始 GLSL 代码保留】
// 以下是 AssetRipper 导出的原始 GLSLPROGRAM 代码，供参考对照。
// ============================================================================
/*
GLSLPROGRAM
#ifdef VERTEX
#version 100

uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
attribute highp vec4 in_POSITION0;
attribute highp vec4 in_COLOR0;
attribute highp vec2 in_TEXCOORD0;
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
uniform 	float _FalloffRange;
uniform 	float _Intensity;
uniform 	float _Transparency;
uniform 	float _Alpha;
uniform 	float _TimeOffset;
uniform 	float _Speed;
uniform 	float _Interval;
uniform 	float _StartOffset;
uniform 	float _SpeedMultiplier;
uniform lowp sampler2D _MainTex;
varying highp vec2 vs_TEXCOORD0;
varying highp vec4 vs_COLOR0;
#define SV_Target0 gl_FragData[0]
vec4 u_xlat0;
vec4 u_xlat1;
lowp vec4 u_xlat10_1;
vec4 u_xlat2;
float u_xlat3;
bool u_xlatb3;
float u_xlat6;
void main()
{
    u_xlat0.x = _Time.y + (-_TimeOffset);
    u_xlat0.x = u_xlat0.x * _SpeedMultiplier;
    u_xlat0.x = u_xlat0.x * _Speed;
    u_xlat0.x = u_xlat0.x / _Interval;
    u_xlatb3 = u_xlat0.x>=(-u_xlat0.x);
    u_xlat0.x = fract(abs(u_xlat0.x));
    u_xlat0.x = (u_xlatb3) ? u_xlat0.x : (-u_xlat0.x);
    u_xlat0.x = (-u_xlat0.x) * _Interval + _StartOffset;
    u_xlat0.x = _FalloffRange * 0.5 + u_xlat0.x;
    u_xlat3 = (-vs_TEXCOORD0.x) + vs_TEXCOORD0.y;
    u_xlat3 = u_xlat3 + 1.0;
    u_xlat3 = u_xlat3 * vs_COLOR0.x;
    u_xlat10_1 = texture2D(_MainTex, vs_TEXCOORD0.xy);
    u_xlat2 = u_xlat10_1 * vs_COLOR0;
    u_xlat6 = dot(u_xlat2.xyz, vec3(0.298999995, 0.587000012, 0.114));
    u_xlat3 = u_xlat3 * 0.5 + u_xlat6;
    u_xlat0.x = (-u_xlat3) + u_xlat0.x;
    u_xlat3 = float(1.0) / _FalloffRange;
    u_xlat0.x = u_xlat3 * u_xlat0.x;
    u_xlat0.x = clamp(u_xlat0.x, 0.0, 1.0);
    u_xlat3 = u_xlat0.x * -2.0 + 3.0;
    u_xlat0.x = u_xlat0.x * u_xlat0.x;
    u_xlat6 = (-u_xlat3) * u_xlat0.x + 1.0;
    u_xlat0.x = u_xlat3 * u_xlat0.x + (-u_xlat6);
    u_xlat0.x = -abs(u_xlat0.x) + 1.0;
    u_xlat0.x = abs(u_xlat0.x) * _Intensity;
    u_xlat1.xyz = u_xlat10_1.xyz * vs_COLOR0.xyz + u_xlat0.xxx;
    u_xlat3 = (-_Alpha) + 1.0;
    u_xlat1.w = u_xlat3 * u_xlat2.w;
    u_xlat0.w = u_xlat0.x * u_xlat1.w;
    u_xlat0.x = float(1.0);
    u_xlat0.y = float(1.0);
    u_xlat0.z = float(1.0);
    u_xlat0 = (-u_xlat1) + u_xlat0;
    SV_Target0 = vec4(vec4(_Transparency, _Transparency, _Transparency, _Transparency)) * u_xlat0 + u_xlat1;
    return;
}

#endif

ENDGLSL
*/
