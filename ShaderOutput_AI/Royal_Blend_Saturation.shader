// ============================================================================
// Royal/Blend/Saturation 着色器
// ============================================================================
// 【整体说明】
// 这是一个"饱和度混合"（Saturation Blend）着色器，用于 2D 精灵渲染。
// 它的核心功能是：用 _BlendColor 的饱和度(S) 替换原始纹理的饱和度，
// 同时保留原始纹理的色相(H) 和亮度(L)。
//
// 与 Color Blend 的区别：
//   - Color Blend：取叠加颜色的 H+S，保留原始 L
//   - Saturation Blend：取叠加颜色的 S，保留原始 H+L
//
// 最后还根据 _BlendColor.a 的平方做强度混合，alpha 越大效果越强。
// 这常用于动态调整精灵的鲜艳程度（比如变灰、变鲜艳）。
// ============================================================================

Shader "Royal/Blend/Saturation" {
    Properties {
        _MainTex ("Texture", 2D) = "" {}
        _Color ("Tint", Vector) = (1,1,1,1)
        _BlendColor ("Blend Color", Vector) = (1,1,1,1)
    }
    SubShader {
        Tags {
            "CanUseSpriteAtlas" = "true"
            "IgnoreProjector" = "true"
            "PreviewType" = "Plane"
            "Queue" = "Transparent"
            "RenderType" = "Transparent"
        }
        Pass {
            Tags {
                "CanUseSpriteAtlas" = "true"
                "IgnoreProjector" = "true"
                "PreviewType" = "Plane"
                "Queue" = "Transparent"
                "RenderType" = "Transparent"
            }

            // 预乘 Alpha 混合
            Blend One OneMinusSrcAlpha
            ZWrite Off
            Cull Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // 属性声明
            sampler2D _MainTex;
            float4 _MainTex_ST;
            float4 _Color;
            float4 _BlendColor;    // 混合颜色，alpha 的平方控制混合强度

            struct appdata {
                float4 vertex : POSITION;
                float4 color  : COLOR;
                float2 uv     : TEXCOORD0;
            };

            struct v2f {
                float4 pos   : SV_POSITION;
                float4 color : COLOR0;
                float2 uv    : TEXCOORD0;
            };

            // ------------------------------------------------------------
            // 顶点着色器（和 Color Blend 完全一样）
            // ------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.color = v.color * _Color;
                o.uv = TRANSFORM_TEX(v.uv, _MainTex);
                return o;
            }

            // ------------------------------------------------------------
            // 片元着色器
            // 核心：用 _BlendColor 的饱和度替换原始颜色的饱和度，
            // 然后根据 _BlendColor.a^2 做线性插值混合
            // ------------------------------------------------------------
            float4 frag(v2f i) : SV_Target {
                // --- 采样并染色 ---
                float4 texColor = tex2D(_MainTex, i.uv);
                float4 tinted = texColor * i.color;

                // --- 计算原始颜色的 HSL ---
                float maxVal = max(tinted.x, max(tinted.y, tinted.z));
                float minVal = min(tinted.x, min(tinted.y, tinted.z));
                float lumSum = minVal + maxVal;  // = 2L
                float3 halfLum = float3(lumSum, lumSum, lumSum) * 0.5;

                // --- 计算 _BlendColor 的饱和度 ---
                float blendMax = max(_BlendColor.x, max(_BlendColor.y, _BlendColor.z));
                float blendMin = min(_BlendColor.x, min(_BlendColor.y, _BlendColor.z));
                float blendSum = blendMax + blendMin;
                bool isBlendGray = (blendMax == blendMin);
                float blendChroma = blendMax - blendMin;

                // 饱和度公式（根据亮度高低用不同分母）
                bool blendHighLum = (1.0 < blendSum);
                float denomH = (-blendMax) + (-blendMin) + 2.0;
                float satH = blendChroma / denomH;
                float satL = blendChroma / blendSum;
                float blendSat = blendHighLum ? satH : satL;
                blendSat = isBlendGray ? 0.0 : blendSat;

                // 如果饱和度不为 0，需要计算原始色相并用新饱和度重建颜色
                if (blendSat != 0.0) {
                    // --- 计算原始颜色的色相和饱和度 ---
                    bool origIsGray = (minVal == maxVal);
                    float origChroma = maxVal - minVal;

                    bool4 cmpChannels = (tinted.yzyz < tinted.xxzy);
                    bool isRedMax = cmpChannels.y && cmpChannels.x;

                    // 色相差值计算
                    float3 hueDiffs = (texColor.yzx * i.color.yzx - tinted.zxy) / float3(origChroma, origChroma, origChroma);

                    float hueOfs = cmpChannels.z ? 6.0 : 0.0;
                    float hueR = hueOfs + hueDiffs.x;
                    float2 hueGB = hueDiffs.yz + float2(2.0, 4.0);
                    float hueGorB = cmpChannels.w ? hueGB.x : hueGB.y;
                    float rawHue = isRedMax ? hueR : hueGorB;
                    float hue = rawHue * 0.166666672;
                    hue = origIsGray ? 0.0 : hue;

                    // --- HSL -> RGB 重建（用原始 H、新 S、原始 L） ---
                    bool lowLum = (lumSum < 1.0);
                    float newChroma = blendSat + 1.0;
                    newChroma = newChroma * halfLum.z;
                    float altVal = lumSum * 0.5 + blendSat;
                    float altChroma = (-halfLum.z) * blendSat + altVal;
                    float midVal = lowLum ? newChroma : altChroma;
                    float lumBase = lumSum - midVal;
                    float lumRange = (-lumBase) + midVal;
                    float slopeScale = lumRange * 6.0;

                    // 对 R、G、B 三个通道分别做 HSL->RGB 转换
                    float4 hueShifted = float4(hue, hue, hue, hue)
                                      + float4(0.333333343, 1.33333337, 1.0, -0.333333343);

                    // ---------- 红色通道 ----------
                    bool2 wrapR = (hueShifted.xw < float2(0.0, 0.0));
                    float tR = wrapR.x ? hueShifted.y : hueShifted.x;
                    tR = (1.0 < tR) ? (tR - 1.0) : tR;
                    float rampUpR = slopeScale * tR + lumBase;
                    bool inRampUpR = (tR >= 0.166666672);
                    bool2 limitsR = (float2(tR, tR) < float2(0.5, 0.666666687));
                    float rampDownR = (0.666666687 - tR) * lumRange * 6.0 + lumBase;
                    rampDownR = limitsR.y ? rampDownR : lumBase;
                    rampDownR = limitsR.x ? midVal : rampDownR;
                    halfLum.x = inRampUpR ? rampDownR : rampUpR;

                    // ---------- 绿色通道 ----------
                    float tG = hue;
                    tG = (tG < 0.0) ? (tG + 1.0) : tG;
                    tG = (1.0 < tG) ? (tG - 1.0) : tG;
                    float rampUpG = slopeScale * tG + lumBase;
                    bool inRampUpG = (tG >= 0.166666672);
                    bool2 limitsG = (float2(tG, tG) < float2(0.5, 0.666666687));
                    float rampDownG = (0.666666687 - tG) * lumRange * 6.0 + lumBase;
                    rampDownG = limitsG.y ? rampDownG : lumBase;
                    rampDownG = limitsG.x ? midVal : rampDownG;
                    halfLum.y = inRampUpG ? rampDownG : rampUpG;

                    // ---------- 蓝色通道 ----------
                    // 【为什么要检查 wrapR.y？】
                    // 色相是一个"圆环"（0~1 循环），偏移后可能超出范围，
                    // 所以需要把负值加 1 或者大于 1 的值减 1，让它回到 0~1 范围内。
                    float tB_raw = hue + 0.666666627;
                    float tB_alt = hueShifted.w;
                    float tB = wrapR.y ? tB_raw : tB_alt;
                    tB = (1.0 < tB) ? (tB - 1.0) : tB;
                    float rampUpB = slopeScale * tB + lumBase;
                    bool inRampUpB = (tB >= 0.166666672);
                    bool2 limitsB = (float2(tB, tB) < float2(0.5, 0.666666687));
                    float rampDownB = (0.666666687 - tB) * lumRange * 6.0 + lumBase;
                    rampDownB = limitsB.y ? rampDownB : lumBase;
                    rampDownB = limitsB.x ? midVal : rampDownB;
                    halfLum.z = inRampUpB ? rampDownB : rampUpB;
                }

                // --- 最终混合 ---
                // 【混合强度】用 _BlendColor.a 的平方来控制
                // alpha = 0 时完全保留原色，alpha = 1 时完全用新色
                float blendStrength = _BlendColor.w * _BlendColor.w;
                float3 diff = halfLum.xyz - texColor.xyz * i.color.xyz;
                float3 finalRGB = blendStrength * diff + tinted.xyz;

                // 预乘 alpha 输出
                float4 output;
                output.xyz = tinted.w * finalRGB;
                output.w = tinted.w;
                return output;
            }
            ENDCG
        }
    }
    Fallback "Sprites/Default"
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
uniform 	mediump vec4 _MainTex_ST;
uniform 	mediump vec4 _Color;
attribute highp vec4 in_POSITION0;
attribute highp vec4 in_COLOR0;
attribute highp vec2 in_TEXCOORD0;
varying highp vec4 vs_COLOR0;
varying highp vec2 vs_TEXCOORD0;
vec4 u_xlat0;
vec4 u_xlat1;
void main()
{
    u_xlat0 = in_POSITION0.yyyy * hlslcc_mtx4x4unity_ObjectToWorld[1];
    u_xlat0 = hlslcc_mtx4x4unity_ObjectToWorld[0] * in_POSITION0.xxxx + u_xlat0;
    u_xlat0 = hlslcc_mtx4x4unity_ObjectToWorld[2] * in_POSITION0.zzzz + u_xlat0;
    u_xlat0 = u_xlat0 + hlslcc_mtx4x4unity_ObjectToWorld[3];
    u_xlat1 = u_xlat0.yyyy * hlslcc_mtx4x4unity_MatrixVP[1];
    u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[0] * u_xlat0.xxxx + u_xlat1;
    u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[2] * u_xlat0.zzzz + u_xlat1;
    gl_Position = hlslcc_mtx4x4unity_MatrixVP[3] * u_xlat0.wwww + u_xlat1;
    vs_COLOR0 = in_COLOR0 * _Color;
    vs_TEXCOORD0.xy = in_TEXCOORD0.xy * _MainTex_ST.xy + _MainTex_ST.zw;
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
uniform 	mediump vec4 _BlendColor;
uniform lowp sampler2D _MainTex;
varying highp vec4 vs_COLOR0;
varying highp vec2 vs_TEXCOORD0;
#define SV_Target0 gl_FragData[0]
lowp vec4 u_xlat10_0;
vec4 u_xlat1;
mediump vec3 u_xlat16_2;
mediump vec3 u_xlat16_3;
mediump vec4 u_xlat16_4;
bvec4 u_xlatb4;
float u_xlat5;
bvec3 u_xlatb5;
mediump vec3 u_xlat16_6;
mediump vec3 u_xlat16_9;
mediump float u_xlat16_11;
float u_xlat12;
mediump float u_xlat16_13;
mediump float u_xlat16_16;
bool u_xlatb21;
mediump float u_xlat16_23;
mediump float u_xlat16_24;
void main()
{
    u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy);
    u_xlat1 = u_xlat10_0 * vs_COLOR0;
    u_xlat16_2.x = max(u_xlat1.z, u_xlat1.y);
    u_xlat16_2.x = max(u_xlat1.x, u_xlat16_2.x);
    u_xlat16_9.x = min(u_xlat1.z, u_xlat1.y);
    u_xlat16_9.x = min(u_xlat1.x, u_xlat16_9.x);
    u_xlat16_16 = u_xlat16_9.x + u_xlat16_2.x;
    u_xlat16_3.xyz = vec3(u_xlat16_16) * vec3(0.5, 0.5, 0.5);
    u_xlat16_23 = max(_BlendColor.z, _BlendColor.y);
    u_xlat16_23 = max(u_xlat16_23, _BlendColor.x);
    u_xlat16_24 = min(_BlendColor.z, _BlendColor.y);
    u_xlat16_24 = min(u_xlat16_24, _BlendColor.x);
    u_xlat16_4.x = u_xlat16_23 + u_xlat16_24;
    u_xlatb21 = u_xlat16_23==u_xlat16_24;
    u_xlat16_11 = u_xlat16_23 + (-u_xlat16_24);
    u_xlatb5.x = 1.0<u_xlat16_4.x;
    u_xlat16_23 = (-u_xlat16_23) + (-u_xlat16_24);
    u_xlat16_23 = u_xlat16_23 + 2.0;
    u_xlat16_23 = u_xlat16_11 / u_xlat16_23;
    u_xlat16_24 = u_xlat16_11 / u_xlat16_4.x;
    u_xlat16_23 = (u_xlatb5.x) ? u_xlat16_23 : u_xlat16_24;
    u_xlat16_23 = (u_xlatb21) ? 0.0 : u_xlat16_23;
    u_xlatb21 = u_xlat16_23==0.0;
    if(!u_xlatb21){
        u_xlatb21 = u_xlat16_9.x==u_xlat16_2.x;
        u_xlat16_2.x = (-u_xlat16_9.x) + u_xlat16_2.x;
        u_xlatb4 = lessThan(u_xlat1.yzyz, u_xlat1.xxzy);
        u_xlatb5.x = u_xlatb4.y && u_xlatb4.x;
        u_xlat16_6.xyz = u_xlat10_0.yzx * vs_COLOR0.yzx + (-u_xlat1.zxy);
        u_xlat16_6.xyz = u_xlat16_6.xyz / u_xlat16_2.xxx;
        u_xlat12 = u_xlatb4.z ? 6.0 : float(0.0);
        u_xlat16_2.x = u_xlat12 + u_xlat16_6.x;
        u_xlat16_6.xy = u_xlat16_6.yz + vec2(2.0, 4.0);
        u_xlat16_9.x = (u_xlatb4.w) ? u_xlat16_6.x : u_xlat16_6.y;
        u_xlat16_2.x = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_9.x;
        u_xlat5 = u_xlat16_2.x * 0.166666672;
        u_xlat16_2.x = (u_xlatb21) ? 0.0 : u_xlat5;
        u_xlatb21 = u_xlat16_16<1.0;
        u_xlat16_9.x = u_xlat16_23 + 1.0;
        u_xlat16_9.x = u_xlat16_9.x * u_xlat16_3.z;
        u_xlat16_24 = u_xlat16_16 * 0.5 + u_xlat16_23;
        u_xlat16_23 = (-u_xlat16_3.z) * u_xlat16_23 + u_xlat16_24;
        u_xlat16_9.x = (u_xlatb21) ? u_xlat16_9.x : u_xlat16_23;
        u_xlat16_16 = (-u_xlat16_9.x) + u_xlat16_16;
        u_xlat16_4 = u_xlat16_2.xxxx + vec4(0.333333343, 1.33333337, 1.0, -0.333333343);
        u_xlatb5.xy = lessThan(u_xlat16_4.xwxx, vec4(0.0, 0.0, 0.0, 0.0)).xy;
        u_xlat16_23 = (u_xlatb5.x) ? u_xlat16_4.y : u_xlat16_4.x;
        u_xlatb21 = 1.0<u_xlat16_23;
        u_xlat16_24 = u_xlat16_23 + -1.0;
        u_xlat16_23 = (u_xlatb21) ? u_xlat16_24 : u_xlat16_23;
        u_xlat16_24 = (-u_xlat16_16) + u_xlat16_9.x;
        u_xlat16_6.x = u_xlat16_24 * 6.0;
        u_xlat16_13 = u_xlat16_6.x * u_xlat16_23 + u_xlat16_16;
        u_xlatb21 = u_xlat16_23>=0.166666672;
        u_xlatb5.xz = lessThan(vec4(u_xlat16_23), vec4(0.5, 0.0, 0.666666687, 0.0)).xz;
        u_xlat16_23 = (-u_xlat16_23) + 0.666666687;
        u_xlat16_23 = u_xlat16_23 * u_xlat16_24;
        u_xlat16_23 = u_xlat16_23 * 6.0 + u_xlat16_16;
        u_xlat16_23 = (u_xlatb5.z) ? u_xlat16_23 : u_xlat16_16;
        u_xlat16_23 = (u_xlatb5.x) ? u_xlat16_9.x : u_xlat16_23;
        u_xlat16_3.x = (u_xlatb21) ? u_xlat16_23 : u_xlat16_13;
        u_xlatb21 = u_xlat16_2.x<0.0;
        u_xlat16_23 = (u_xlatb21) ? u_xlat16_4.z : u_xlat16_2.x;
        u_xlatb21 = 1.0<u_xlat16_23;
        u_xlat16_13 = u_xlat16_23 + -1.0;
        u_xlat16_23 = (u_xlatb21) ? u_xlat16_13 : u_xlat16_23;
        u_xlat16_13 = u_xlat16_6.x * u_xlat16_23 + u_xlat16_16;
        u_xlatb21 = u_xlat16_23>=0.166666672;
        u_xlatb5.xz = lessThan(vec4(u_xlat16_23), vec4(0.5, 0.0, 0.666666687, 0.0)).xz;
        u_xlat16_23 = (-u_xlat16_23) + 0.666666687;
        u_xlat16_23 = u_xlat16_23 * u_xlat16_24;
        u_xlat16_23 = u_xlat16_23 * 6.0 + u_xlat16_16;
        u_xlat16_23 = (u_xlatb5.z) ? u_xlat16_23 : u_xlat16_16;
        u_xlat16_23 = (u_xlatb5.x) ? u_xlat16_9.x : u_xlat16_23;
        u_xlat16_3.y = (u_xlatb21) ? u_xlat16_23 : u_xlat16_13;
        u_xlat16_2.x = u_xlat16_2.x + 0.666666627;
        u_xlat16_2.x = (u_xlatb5.y) ? u_xlat16_2.x : u_xlat16_4.w;
        u_xlatb21 = 1.0<u_xlat16_2.x;
        u_xlat16_23 = u_xlat16_2.x + -1.0;
        u_xlat16_2.x = (u_xlatb21) ? u_xlat16_23 : u_xlat16_2.x;
        u_xlat16_23 = u_xlat16_6.x * u_xlat16_2.x + u_xlat16_16;
        u_xlatb21 = u_xlat16_2.x>=0.166666672;
        u_xlatb5.xy = lessThan(u_xlat16_2.xxxx, vec4(0.5, 0.666666687, 0.0, 0.0)).xy;
        u_xlat16_2.x = (-u_xlat16_2.x) + 0.666666687;
        u_xlat16_2.x = u_xlat16_2.x * u_xlat16_24;
        u_xlat16_2.x = u_xlat16_2.x * 6.0 + u_xlat16_16;
        u_xlat16_2.x = (u_xlatb5.y) ? u_xlat16_2.x : u_xlat16_16;
        u_xlat16_2.x = (u_xlatb5.x) ? u_xlat16_9.x : u_xlat16_2.x;
        u_xlat16_3.z = (u_xlatb21) ? u_xlat16_2.x : u_xlat16_23;
    }
    u_xlat16_2.x = _BlendColor.w * _BlendColor.w;
    u_xlat16_9.xyz = (-u_xlat10_0.xyz) * vs_COLOR0.xyz + u_xlat16_3.xyz;
    u_xlat16_2.xyz = u_xlat16_2.xxx * u_xlat16_9.xyz + u_xlat1.xyz;
    SV_Target0.xyz = u_xlat1.www * u_xlat16_2.xyz;
    SV_Target0.w = u_xlat1.w;
    return;
}

#endif

ENDGLSL
*/
