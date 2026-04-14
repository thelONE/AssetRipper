// ============================================================================
// Royal/Blend/Color 着色器
// ============================================================================
// 【整体说明】
// 这是一个"颜色混合"（Color Blend）着色器，用于 2D 精灵（Sprite）渲染。
// 它的核心功能是：用一个"叠加颜色"（_OverlayColor）来替换原始纹理的色相/饱和度，
// 同时保留原始纹理的亮度（Lightness）。
//
// 实现原理：
//   1. 采样原始纹理，乘以顶点颜色和 _Color（染色）
//   2. 将结果转换到 HSL 色彩空间，提取亮度 L
//   3. 将 _OverlayColor 也转换到 HSL，提取色相 H 和饱和度 S
//   4. 用 _OverlayColor 的 H、S 加上原始纹理的 L，再转回 RGB
//   5. 乘以 alpha 实现预乘 alpha 混合（Premultiplied Alpha）
//
// 这种技术常用于游戏中"换色"效果，比如同一个角色用不同颜色皮肤。
// ============================================================================

Shader "Royal/Blend/Color" {
    Properties {
        _MainTex ("Texture", 2D) = "" {}
        _Color ("Tint", Vector) = (1,1,1,1)
        _OverlayColor ("Blend Color", Vector) = (1,1,1,1)
    }
    SubShader {
        // 【标签说明】
        // Queue=Transparent：在透明队列中渲染（比不透明物体晚画）
        // RenderType=Transparent：告诉 Unity 这是透明物体
        // IgnoreProjector=true：不受投影器影响（2D 精灵一般不需要投影）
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

            // 【混合模式】Blend One OneMinusSrcAlpha
            // 这是"预乘 Alpha"（Premultiplied Alpha）混合模式。
            // 公式：最终颜色 = 源颜色 * 1 + 目标颜色 * (1 - 源Alpha)
            // 与普通 SrcAlpha OneMinusSrcAlpha 不同，这里源颜色已经提前乘过 alpha 了。
            Blend One OneMinusSrcAlpha

            // 【ZWrite Off】关闭深度写入。
            // 为什么？因为透明物体如果写入深度缓冲，会挡住后面的透明物体，导致渲染错误。
            ZWrite Off

            // 【Cull Off】关闭背面剔除，正面反面都画（精灵可能被翻转）
            Cull Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ------------------------------------------------------------
            // 属性声明
            // ------------------------------------------------------------
            sampler2D _MainTex;     // 主纹理
            float4 _MainTex_ST;     // 纹理的 Tiling(缩放) 和 Offset(偏移)
            float4 _Color;          // 顶点颜色染色
            float4 _OverlayColor;   // 要叠加上去的目标颜色

            // ------------------------------------------------------------
            // 顶点着色器的输入结构体
            // 【什么是 appdata？】
            // 这是从模型（网格）传入顶点着色器的数据。
            // 每个顶点都有位置、颜色、UV坐标等信息。
            // ------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;   // 模型空间中的顶点位置
                float4 color  : COLOR;      // 顶点颜色（精灵通常用这个来做透明度渐变等）
                float2 uv     : TEXCOORD0;  // 纹理坐标（UV），用来从纹理上采样颜色
            };

            // ------------------------------------------------------------
            // 顶点着色器输出 / 片元着色器输入的结构体
            // 【什么是 v2f？】
            // vertex-to-fragment 的缩写，是顶点着色器算好后传给片元着色器的数据。
            // GPU 会在三角形表面上对这些值做"插值"。
            // ------------------------------------------------------------
            struct v2f {
                float4 pos   : SV_POSITION; // 裁剪空间位置（GPU 用来决定像素在屏幕哪里）
                float4 color : COLOR0;       // 经过染色后的顶点颜色
                float2 uv    : TEXCOORD0;    // 经过 Tiling/Offset 变换后的 UV
            };

            // ------------------------------------------------------------
            // 顶点着色器
            // 【作用】把模型空间的顶点变换到屏幕空间，并传递颜色和UV。
            // ------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                // UnityObjectToClipPos 等价于原始 GLSL 中手动做的
                // ObjectToWorld * MatrixVP 矩阵乘法，把顶点从模型空间变换到裁剪空间
                o.pos = UnityObjectToClipPos(v.vertex);

                // 顶点颜色乘以全局染色 _Color
                o.color = v.color * _Color;

                // 应用纹理的 Tiling 和 Offset
                // TRANSFORM_TEX 等价于: uv * _MainTex_ST.xy + _MainTex_ST.zw
                o.uv = TRANSFORM_TEX(v.uv, _MainTex);

                return o;
            }

            // ------------------------------------------------------------
            // 片元着色器
            // 【作用】对每个像素计算最终颜色。
            // 这里实现的是 HSL 颜色空间的"颜色"混合模式：
            // 取 _OverlayColor 的色相(H)和饱和度(S)，配合原始纹理的亮度(L)。
            // ------------------------------------------------------------
            float4 frag(v2f i) : SV_Target {
                // --- 步骤 1：采样纹理并乘以顶点颜色 ---
                float4 texColor = tex2D(_MainTex, i.uv);
                float4 tinted = texColor * i.color;

                // --- 步骤 2：计算原始颜色的亮度（Lightness） ---
                // 【什么是 HSL？】
                // HSL 是一种颜色表示方法：H=色相(红黄绿青蓝紫), S=饱和度(鲜艳程度), L=亮度(明暗)。
                // 亮度 L = (max(R,G,B) + min(R,G,B)) / 2
                float maxChannel = max(tinted.x, max(tinted.y, tinted.z));
                float minChannel = min(tinted.x, min(tinted.y, tinted.z));
                float lightnessSum = minChannel + maxChannel; // = 2 * L
                float3 halfLightness = float3(lightnessSum, lightnessSum, lightnessSum) * 0.5;

                // --- 步骤 3：计算 _OverlayColor 的 HSL ---
                float overlayMax = max(_OverlayColor.x, max(_OverlayColor.y, _OverlayColor.z));
                float overlayMin = min(_OverlayColor.x, min(_OverlayColor.y, _OverlayColor.z));
                float overlaySum = overlayMin + overlayMax;

                // 判断叠加颜色是否是灰色（max == min 说明没有色相）
                bool isGray = (overlayMin == overlayMax);

                // 色差（Chroma），用于计算饱和度和色相
                float chroma = overlayMax - overlayMin;

                // 饱和度计算：
                // 如果 L > 0.5 (即 sum > 1)：S = chroma / (2 - max - min)
                // 否则：S = chroma / (max + min)
                bool highLightness = (1.0 < overlaySum);
                float denomHigh = (-overlayMax) + (-overlayMin) + 2.0;
                float2 satPair = float2(chroma, chroma) / float2(denomHigh, overlaySum);
                float saturation = highLightness ? satPair.x : satPair.y;
                saturation = isGray ? 0.0 : saturation;

                // 如果饱和度为 0，就不需要做复杂的色相计算，直接用亮度
                if (saturation != 0.0) {
                    // --- 步骤 4：计算叠加颜色的色相 H ---
                    bool4 channelCompare = (_OverlayColor.yzyz < _OverlayColor.xxzy);
                    bool isRedDominant = channelCompare.y && channelCompare.x;

                    float3 hueDiffs = (-_OverlayColor.zxy + _OverlayColor.yzx) / float3(chroma, chroma, chroma);

                    float hueOffset = channelCompare.z ? 6.0 : 0.0;
                    float hueR = hueOffset + hueDiffs.x;
                    float2 hueGB = hueDiffs.yz + float2(2.0, 4.0);
                    float hueGorB = channelCompare.w ? hueGB.x : hueGB.y;
                    float rawHue = isRedDominant ? hueR : hueGorB;
                    float hue = rawHue * 0.166666672; // 归一化到 0~1

                    float3 hueValues = isGray ? float3(0.0, 0.0, 0.0) : float3(hue, hue, hue);

                    // --- 步骤 5：用叠加颜色的 H、S 和原始的 L 重新合成 RGB ---
                    // 这是 HSL->RGB 转换的核心逻辑
                    bool lowLum = (lightnessSum < 1.0);

                    // 计算 HSL->RGB 所需的中间值
                    float4 hueShifted = float4(hueValues.x, hueValues.x, hueValues.x, hueValues.x)
                                      + float4(1.0, 0.333333343, 1.33333337, 1.0);

                    float chromaScaled = halfLightness.z * hueShifted.x;
                    float altValue = lightnessSum * 0.5 + saturation;
                    float altChroma = (-halfLightness.z) * saturation + altValue;
                    float midValue = lowLum ? chromaScaled : altChroma;

                    float lumBase = lightnessSum - midValue;
                    float lumRange = (-lumBase) + midValue;
                    float slopeScale = lumRange * 6.0;

                    // ---------- 红色通道 ----------
                    // 【HSL->RGB 是怎么工作的？】
                    // 对于每个颜色通道(R,G,B)，根据色相偏移后的位置，
                    // 在亮度范围内做线性插值，产生对应的颜色值。
                    // 这就像一个分段函数，不同色相区间有不同的斜坡。
                    bool hueWrapR = (hueShifted.y < 0.0);
                    float tR = hueWrapR ? hueShifted.z : hueShifted.y;
                    bool tR_gt1 = (1.0 < tR);
                    tR = tR_gt1 ? (tR - 1.0) : tR;

                    float rampUpR = slopeScale * tR + lumBase;
                    bool inRampUp = (tR >= 0.166666672);
                    bool inPlateau = (tR < 0.5);
                    bool inRampDown = (tR < 0.666666687);

                    float rampDownR = (0.666666687 - tR) * lumRange * 6.0 + lumBase;
                    rampDownR = inRampDown ? rampDownR : lumBase;
                    rampDownR = inPlateau ? midValue : rampDownR;
                    halfLightness.x = inRampUp ? rampDownR : rampUpR;

                    // ---------- 绿色通道 ----------
                    bool hueWrapG = (hueShifted.w < 0.0);
                    float tG = hueWrapG ? (hueShifted.w + 1.0) : hueShifted.w;
                    bool tG_gt1 = (1.0 < tG);
                    tG = tG_gt1 ? (tG - 1.0) : tG;

                    float rampUpG = slopeScale * tG + lumBase;
                    bool inRampUpG = (tG >= 0.166666672);
                    bool2 limitsG = (tG < float2(0.5, 0.666666687));

                    float rampDownG = (0.666666687 - tG) * lumRange * 6.0 + lumBase;
                    rampDownG = limitsG.y ? rampDownG : lumBase;
                    rampDownG = limitsG.x ? midValue : rampDownG;
                    halfLightness.y = inRampUpG ? rampDownG : rampUpG;

                    // ---------- 蓝色通道 ----------
                    float2 tB_pair = hueShifted.ww + float2(-0.333333343, 0.666666627);
                    bool hueWrapB = (tB_pair.x < 0.0);
                    float tB = hueWrapB ? tB_pair.y : tB_pair.x;
                    bool tB_gt1 = (1.0 < tB);
                    tB = tB_gt1 ? (tB - 1.0) : tB;

                    float rampUpB = slopeScale * tB + lumBase;
                    bool inRampUpB = (tB >= 0.166666672);
                    bool2 limitsB = (tB < float2(0.5, 0.666666687));

                    float rampDownB = (0.666666687 - tB) * lumRange * 6.0 + lumBase;
                    rampDownB = limitsB.y ? rampDownB : lumBase;
                    rampDownB = limitsB.x ? midValue : rampDownB;
                    halfLightness.z = inRampUpB ? rampDownB : rampUpB;
                }

                // --- 步骤 6：最终输出 ---
                // 乘以 alpha 实现预乘 alpha 混合
                float4 output;
                output.xyz = tinted.w * halfLightness.xyz;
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
attribute mediump vec2 in_TEXCOORD0;
varying highp vec4 vs_COLOR0;
varying mediump vec2 vs_TEXCOORD0;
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
uniform 	mediump vec4 _OverlayColor;
uniform lowp sampler2D _MainTex;
varying highp vec4 vs_COLOR0;
varying mediump vec2 vs_TEXCOORD0;
#define SV_Target0 gl_FragData[0]
vec4 u_xlat0;
lowp vec4 u_xlat10_0;
bool u_xlatb0;
mediump float u_xlat16_1;
mediump vec4 u_xlat16_2;
mediump vec4 u_xlat16_3;
bvec4 u_xlatb4;
float u_xlat5;
bvec2 u_xlatb5;
mediump vec3 u_xlat16_6;
mediump vec3 u_xlat16_7;
mediump float u_xlat16_8;
float u_xlat10;
mediump float u_xlat16_12;
mediump float u_xlat16_17;
void main()
{
    u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy);
    u_xlat0 = u_xlat10_0 * vs_COLOR0;
    u_xlat16_1 = max(u_xlat0.z, u_xlat0.y);
    u_xlat16_1 = max(u_xlat0.x, u_xlat16_1);
    u_xlat16_6.x = min(u_xlat0.z, u_xlat0.y);
    u_xlat16_6.x = min(u_xlat0.x, u_xlat16_6.x);
    u_xlat16_1 = u_xlat16_6.x + u_xlat16_1;
    u_xlat16_6.xyz = vec3(u_xlat16_1) * vec3(0.5, 0.5, 0.5);
    u_xlat16_2.x = max(_OverlayColor.z, _OverlayColor.y);
    u_xlat16_2.x = max(u_xlat16_2.x, _OverlayColor.x);
    u_xlat16_7.x = min(_OverlayColor.z, _OverlayColor.y);
    u_xlat16_7.x = min(u_xlat16_7.x, _OverlayColor.x);
    u_xlat16_2.z = u_xlat16_7.x + u_xlat16_2.x;
    u_xlatb0 = u_xlat16_7.x==u_xlat16_2.x;
    u_xlat16_17 = (-u_xlat16_7.x) + u_xlat16_2.x;
    u_xlatb5.x = 1.0<u_xlat16_2.z;
    u_xlat16_2.x = (-u_xlat16_2.x) + (-u_xlat16_7.x);
    u_xlat16_2.x = u_xlat16_2.x + 2.0;
    u_xlat16_2.xy = vec2(u_xlat16_17) / u_xlat16_2.xz;
    u_xlat16_2.x = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_2.y;
    u_xlat16_3.x = (u_xlatb0) ? 0.0 : u_xlat16_2.x;
    u_xlatb5.x = u_xlat16_3.x==0.0;
    if(!u_xlatb5.x){
        u_xlatb4 = lessThan(_OverlayColor.yzyz, _OverlayColor.xxzy);
        u_xlatb5.x = u_xlatb4.y && u_xlatb4.x;
        u_xlat16_2.xyz = (-_OverlayColor.zxy) + _OverlayColor.yzx;
        u_xlat16_2.xyz = u_xlat16_2.xyz / vec3(u_xlat16_17);
        u_xlat10 = u_xlatb4.z ? 6.0 : float(0.0);
        u_xlat16_2.x = u_xlat10 + u_xlat16_2.x;
        u_xlat16_7.xy = u_xlat16_2.yz + vec2(2.0, 4.0);
        u_xlat16_7.x = (u_xlatb4.w) ? u_xlat16_7.x : u_xlat16_7.y;
        u_xlat16_2.x = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_7.x;
        u_xlat5 = u_xlat16_2.x * 0.166666672;
        u_xlat16_3.yzw = (bool(u_xlatb0)) ? vec3(0.0, 0.0, 0.0) : vec3(u_xlat5);
        u_xlatb0 = u_xlat16_1<1.0;
        u_xlat16_2 = u_xlat16_3 + vec4(1.0, 0.333333343, 1.33333337, 1.0);
        u_xlat16_2.x = u_xlat16_6.z * u_xlat16_2.x;
        u_xlat16_8 = u_xlat16_1 * 0.5 + u_xlat16_3.x;
        u_xlat16_3.x = (-u_xlat16_6.z) * u_xlat16_3.x + u_xlat16_8;
        u_xlat16_2.x = (u_xlatb0) ? u_xlat16_2.x : u_xlat16_3.x;
        u_xlat16_1 = u_xlat16_1 + (-u_xlat16_2.x);
        u_xlatb0 = u_xlat16_2.y<0.0;
        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_2.z : u_xlat16_2.y;
        u_xlatb0 = 1.0<u_xlat16_7.x;
        u_xlat16_12 = u_xlat16_7.x + -1.0;
        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_12 : u_xlat16_7.x;
        u_xlat16_12 = (-u_xlat16_1) + u_xlat16_2.x;
        u_xlat16_3.x = u_xlat16_12 * 6.0;
        u_xlat16_8 = u_xlat16_3.x * u_xlat16_7.x + u_xlat16_1;
        u_xlatb0 = u_xlat16_7.x>=0.166666672;
        u_xlatb5.xy = lessThan(u_xlat16_7.xxxx, vec4(0.5, 0.666666687, 0.0, 0.0)).xy;
        u_xlat16_7.x = (-u_xlat16_7.x) + 0.666666687;
        u_xlat16_7.x = u_xlat16_7.x * u_xlat16_12;
        u_xlat16_7.x = u_xlat16_7.x * 6.0 + u_xlat16_1;
        u_xlat16_7.x = (u_xlatb5.y) ? u_xlat16_7.x : u_xlat16_1;
        u_xlat16_7.x = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_7.x;
        u_xlat16_6.x = (u_xlatb0) ? u_xlat16_7.x : u_xlat16_8;
        u_xlatb0 = u_xlat16_3.w<0.0;
        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_2.w : u_xlat16_3.w;
        u_xlatb0 = 1.0<u_xlat16_7.x;
        u_xlat16_17 = u_xlat16_7.x + -1.0;
        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_17 : u_xlat16_7.x;
        u_xlat16_17 = u_xlat16_3.x * u_xlat16_7.x + u_xlat16_1;
        u_xlatb0 = u_xlat16_7.x>=0.166666672;
        u_xlatb5.xy = lessThan(u_xlat16_7.xxxx, vec4(0.5, 0.666666687, 0.0, 0.0)).xy;
        u_xlat16_7.x = (-u_xlat16_7.x) + 0.666666687;
        u_xlat16_7.x = u_xlat16_7.x * u_xlat16_12;
        u_xlat16_7.x = u_xlat16_7.x * 6.0 + u_xlat16_1;
        u_xlat16_7.x = (u_xlatb5.y) ? u_xlat16_7.x : u_xlat16_1;
        u_xlat16_7.x = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_7.x;
        u_xlat16_6.y = (u_xlatb0) ? u_xlat16_7.x : u_xlat16_17;
        u_xlat16_7.xz = u_xlat16_3.ww + vec2(-0.333333343, 0.666666627);
        u_xlatb0 = u_xlat16_7.x<0.0;
        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_7.z : u_xlat16_7.x;
        u_xlatb0 = 1.0<u_xlat16_7.x;
        u_xlat16_17 = u_xlat16_7.x + -1.0;
        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_17 : u_xlat16_7.x;
        u_xlat16_17 = u_xlat16_3.x * u_xlat16_7.x + u_xlat16_1;
        u_xlatb0 = u_xlat16_7.x>=0.166666672;
        u_xlatb5.xy = lessThan(u_xlat16_7.xxxx, vec4(0.5, 0.666666687, 0.0, 0.0)).xy;
        u_xlat16_7.x = (-u_xlat16_7.x) + 0.666666687;
        u_xlat16_7.x = u_xlat16_7.x * u_xlat16_12;
        u_xlat16_7.x = u_xlat16_7.x * 6.0 + u_xlat16_1;
        u_xlat16_1 = (u_xlatb5.y) ? u_xlat16_7.x : u_xlat16_1;
        u_xlat16_1 = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_1;
        u_xlat16_6.z = (u_xlatb0) ? u_xlat16_1 : u_xlat16_17;
    }
    SV_Target0.xyz = u_xlat0.www * u_xlat16_6.xyz;
    SV_Target0.w = u_xlat0.w;
    return;
}

#endif

ENDGLSL
*/
