// ============================================================================
// Royal/TextureScrollFallbackShader - Cg/HLSL 转换版
// ============================================================================
// 【着色器用途】
// 这是一个"纹理滚动"着色器的低端回退(Fallback)版本。
// 用于在游戏路径/管道上显示多层滚动纹理（最多3层图集纹理叠加）。
// 常见于弹球类游戏(Pinball)中轨道上流动的光效。
//
// 【核心功能】
// 1. 弯曲路径支持：当 _IsCurved=1 时，UV会经过极坐标变换+斜角(bevel)处理
// 2. 多层纹理叠加：最多3个纹理图集(Atlas1/3/4)，每层有独立的滚动速度和方向
// 3. 磁铁遮罩：用 _MagnetMaskTex 控制路径头尾的可见性
// 4. 淡入淡出：_FadeCell 和 _ScrollFadeStartTime 控制基于时间的平滑过渡
//
// 【与完整版 TextureScrollShader 的区别】
// Fallback版本少了一层纹理（只有3层而不是4层），没有FlowMap功能，
// 也没有路径数据(PathData)参数。适用于低端设备。
// ============================================================================

Shader "Royal/TextureScrollFallbackShader" {
    Properties {
        [HideInInspector] _TextureGroupCount ("Texture Group Count", Float) = 0
        [HideInInspector] _IsCurved ("Is Curved", Float) = 0
        [HideInInspector] _XFlip ("X Flip", Float) = 0
        [HideInInspector] _VOffsetMultiplier ("V Offset", Vector) = (0,0,0,0)
        [HideInInspector] _FlowSpeedArray ("Scroll Speeds", Vector) = (0,0,0,0)
        [HideInInspector] _FlowDirectionArray ("Flow Directions", Vector) = (0,0,0,0)
        [HideInInspector] _FramesPerSecond ("Frames Per Second", Vector) = (0,0,0,0)
        [HideInInspector] _RandomTimeOffset ("Random Time Offset", Float) = 0
        [HideInInspector] _TextureAtlas1 ("Texture Atlas 1", 2D) = "white" {}
        [HideInInspector] _TextureAtlas2 ("Texture Atlas 2", 2D) = "white" {}
        [HideInInspector] _TextureAtlas3 ("Texture Atlas 3", 2D) = "white" {}
        [HideInInspector] _TextureAtlas4 ("Texture Atlas 4", 2D) = "white" {}
        [HideInInspector] _TextureSampleLengths ("Texture Atlas Data 1", Vector) = (0,0,0,0)
        _BevelScalar ("Bevel Scalar", Range(1, 19)) = 1
        [NoScaleOffset] _MagnetMaskTex ("Magnet Mask Texture", 2D) = "white" {}
        [HideInInspector] _ScrollFadeStartTime ("Head is moving", Float) = 0
        [HideInInspector] _FadeCell ("Fade Cell", Float) = 0
        [HideInInspector] _MyPathIndex ("My Path Index", Float) = 0
        [HideInInspector] _PathStartOffset ("Path Start Offset", Float) = 0
        [HideInInspector] _PathLength ("Path Length", Float) = 0
    }
    SubShader {
        Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Quad" "Queue" = "Transparent" "RenderType" = "Transparent" }
        Pass {
            Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Quad" "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend One OneMinusSrcAlpha
            ZWrite Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------
            // 【纹理和参数声明】
            // ----------------------------------------------------------
            sampler2D _TextureAtlas1;
            sampler2D _TextureAtlas3;
            sampler2D _TextureAtlas4;
            sampler2D _MagnetMaskTex;

            float _TextureGroupCount;
            float4 _TextureSampleLengths;
            float _BevelScalar;
            float _XFlip;
            float _IsCurved;
            float _MyPathIndex;
            float _PathLength;
            float _ScrollFadeStartTime;
            float _FadeCell;
            float _PathStartOffset;
            float4 _FlowDirectionArray;
            float4 _FlowSpeedArray;

            struct appdata
            {
                float4 vertex : POSITION;
                float2 texcoord : TEXCOORD0;
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
            };

            // ----------------------------------------------------------
            // 【顶点着色器】
            // 简单的标准变换，仅传递UV坐标。
            // ----------------------------------------------------------
            v2f vert(appdata v)
            {
                v2f o;
                o.uv = v.texcoord;
                o.pos = UnityObjectToClipPos(v.vertex);
                return o;
            }

            // ----------------------------------------------------------
            // 【辅助函数：带符号的 frac】
            // GLSL 中 fract() 只对正数有明确定义，
            // 原始代码手动处理了负数情况以保持符号。
            // 这在时间循环计算中很重要。
            // ----------------------------------------------------------
            float signedFrac(float x)
            {
                bool isPositive = x >= -x;
                float result = frac(abs(x));
                return isPositive ? result : -result;
            }

            // ----------------------------------------------------------
            // 【片元着色器】
            // 这是整个着色器最复杂的部分，我们分段详解。
            // ----------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target
            {
                // =====================================================
                // 第一部分：弯曲路径的UV变换
                // =====================================================
                // 当 _IsCurved == 1 时，把矩形UV映射到弯曲路径上。
                // 使用"斜角幂函数"(bevel power)来扭曲UV，
                // 然后用反正切(atan2)计算角度作为V坐标。

                bool isCurved = (_IsCurved == 1.0);
                bool isFirstPath = (_MyPathIndex == 0.0);

                float mappedU;           // 最终的U坐标分量
                float curvedMask = 0.0;  // 弯曲区域的圆形裁剪遮罩
                float curvedV = 0.0;     // 弯曲模式下的V坐标
                float flipSign = 1.0;    // X翻转符号

                if (isCurved)
                {
                    // 处理X翻转：某些路径段需要镜像
                    bool isFlipped = (_XFlip == 1.0);
                    float baseU = isFlipped ? (1.0 - i.uv.x) : i.uv.x;
                    flipSign = isFlipped ? -1.0 : 1.0;

                    // 斜角变换：pow(uv, _BevelScalar) 让边缘更陡峭
                    // 用 exp2(log2(x) * n) 代替 pow(x, n)，在GPU上更高效
                    float beveledU = exp2(log2(baseU) * _BevelScalar);
                    float beveledV = exp2(log2(i.uv.y) * _BevelScalar);

                    // 计算到原点的距离，用于圆形裁剪
                    float distFromCorner = (baseU < i.uv.y)
                        ? sqrt(beveledU * beveledU + i.uv.y * i.uv.y)
                        : sqrt(baseU * baseU + beveledV * beveledV);

                    // 如果距离 >= 1，说明在圆外，需要裁剪掉
                    curvedMask = (distFromCorner >= 1.0) ? 0.0 : 1.0;

                    // --- 反正切计算（手动实现的快速 atan2）---
                    // 为什么手动实现？因为原始GLSL用了多项式近似来避免
                    // 调用 atan()，这在移动GPU上可能更快。
                    float absU = abs(baseU);
                    float absV = abs(i.uv.y);
                    float minVal = min(absU, absV);
                    float maxVal = max(absU, absV);
                    float ratio = minVal / maxVal;
                    float ratioSq = ratio * ratio;

                    // 4阶多项式近似 atan(ratio)
                    float atanApprox = ratioSq * 0.0208351 + (-0.0851330);
                    atanApprox = ratioSq * atanApprox + 0.180141;
                    atanApprox = ratioSq * atanApprox + (-0.3303);
                    atanApprox = ratioSq * atanApprox + 0.999866;
                    float atanResult = atanApprox * ratio;

                    // 修正象限
                    float piOver2Correction = atanResult * (-2.0) + 1.5707964;
                    piOver2Correction = (absU < absV) ? piOver2Correction : 0.0;
                    float angle = ratio * atanApprox + piOver2Correction;
                    float piCorrection = (baseU < -baseU) ? -3.1415927 : 0.0;
                    angle = piCorrection + angle;

                    // 处理第三、四象限
                    float minUV = min(baseU, i.uv.y);
                    float maxUV = max(baseU, i.uv.y);
                    bool needNegate = (minUV < -minUV) && (maxUV >= -maxUV);
                    angle = needNegate ? -angle : angle;

                    curvedV = angle * 0.5;
                    mappedU = baseU;
                }
                else
                {
                    mappedU = i.uv.x;
                }

                // =====================================================
                // 第二部分：混合弯曲/平直模式的UV
                // =====================================================
                // _IsCurved 可以是0或1，用它来插值两种模式的结果
                float linearWeight = 1.0 - _IsCurved;
                float finalU = _IsCurved * curvedMask * flipSign + mappedU * linearWeight;
                float blendedV = linearWeight * i.uv.y + _IsCurved * curvedV;
                float vScale = _IsCurved * 1.215 + linearWeight;
                float scaledV = blendedV * vScale;

                // =====================================================
                // 第三部分：多层滚动纹理采样与叠加
                // =====================================================
                // 每一层纹理都有独立的滚动速度和方向。
                // 使用预乘Alpha混合：每层颜色 * 自身Alpha 后累加。
                float4 accumulatedColor = float4(0, 0, 0, 0);
                int layerCount = 0;

                // --- 第1层纹理 (Atlas1) ---
                if (_TextureGroupCount > 0.0)
                {
                    float scrollTime1 = signedFrac(_Time.y * _FlowSpeedArray.x);
                    float pathOffset1 = (_MyPathIndex + _PathStartOffset + blendedV * vScale) / _TextureSampleLengths.x;
                    float2 uv1 = float2(finalU, -scrollTime1 * _FlowDirectionArray.x + pathOffset1);
                    float4 tex1 = tex2D(_TextureAtlas1, uv1);
                    accumulatedColor = tex1.a * tex1; // 预乘Alpha
                    layerCount = 1;
                }

                // --- 第2层纹理 (Atlas3) ---
                // 为什么跳过Atlas2？因为Fallback版跳过了第二个图集
                if ((float)layerCount < _TextureGroupCount)
                {
                    float scrollTime2 = signedFrac(_Time.y * _FlowSpeedArray.y);
                    float pathOffset2 = (_MyPathIndex + _PathStartOffset + blendedV * vScale) / _TextureSampleLengths.y;
                    float2 uv2 = float2(finalU, -scrollTime2 * _FlowDirectionArray.y + pathOffset2);
                    float4 tex2 = tex2D(_TextureAtlas3, uv2);
                    accumulatedColor += tex2 * tex2.a;
                    layerCount = 2;
                }

                // --- 第3层纹理 (Atlas4) ---
                float layerCountF = (float)layerCount;
                bool canAddLayer3 = (layerCountF < _TextureGroupCount) && (layerCount == 2);
                if (canAddLayer3)
                {
                    float scrollTime3 = signedFrac(_Time.y * _FlowSpeedArray.z);
                    float pathOffset3 = (_MyPathIndex + _PathStartOffset + blendedV * vScale) / _TextureSampleLengths.z;
                    float2 uv3 = float2(finalU, -scrollTime3 * _FlowDirectionArray.z + pathOffset3);
                    float4 tex3 = tex2D(_TextureAtlas4, uv3);
                    accumulatedColor += tex3 * tex3.a;
                }

                // =====================================================
                // 第四部分：弯曲遮罩应用
                // =====================================================
                // 弯曲模式下，圆外的像素需要被裁剪
                float edgeMask = isCurved ? 0.0 : (1.0 - curvedMask);
                float finalMask = edgeMask + curvedMask;
                float4 maskedColor = finalMask * accumulatedColor;

                // =====================================================
                // 第五部分：磁铁遮罩（路径头尾的可见性控制）
                // =====================================================
                // 当路径是最后一段(_MyPathIndex == _PathLength-1)且不是第一段时，
                // UV会被翻转来采样遮罩纹理
                float lastPathIndex = _PathLength - 1.0;
                bool isLastPath = (lastPathIndex == _MyPathIndex) && (_MyPathIndex != 0.0);
                float2 magnetFlip = isLastPath ? float2(1.0, -1.0) : float2(0.0, 1.0);
                float2 magnetUV = magnetFlip.y * float2(mappedU, i.uv.y) + magnetFlip.x;
                float magnetMask = tex2D(_MagnetMaskTex, magnetUV).r;

                // 混合磁铁遮罩和路径首段遮罩
                float pathFirstMask = isFirstPath ? 1.0 : 0.0;
                float combinedPathMask = lastPathIndex + pathFirstMask;
                combinedPathMask = 1.0 - min(combinedPathMask, 1.0);
                float invertedMagnet = 1.0 - magnetMask;
                float magnetBlend = combinedPathMask * invertedMagnet + magnetMask;

                maskedColor *= magnetBlend;

                // =====================================================
                // 第六部分：时间淡入淡出
                // =====================================================
                // 当 _FadeCell != 0 时，根据时间和位置计算平滑的淡入/淡出
                bool hasFadeCell = (_FadeCell != 0.0);
                bool isFadeCellNegative = !(_FadeCell >= 0.0) && hasFadeCell;

                // 淡入方向选择：正向(_FadeCell>0)或反向(_FadeCell<0)
                float2 fadeDir = isFadeCellNegative ? float2(1.0, 0.0) : float2(0.0, 1.0);

                // 计算时间驱动的淡入进度
                float fadeTimeDuration = _IsCurved * 0.025 + 0.26;
                float fadeProgress = signedFrac((_Time.y - _ScrollFadeStartTime) / fadeTimeDuration);

                // 计算位置驱动的淡入范围
                float invertedScaledV = 1.0 - blendedV * vScale;
                float positionFade = fadeDir.x * invertedScaledV + fadeDir.y * scaledV;

                // 用 smoothstep 做平滑过渡（阈值偏移0.05）
                float fadeThreshold = fadeProgress - 0.05;
                float fadeFactor = saturate((positionFade - fadeThreshold) / (fadeProgress - fadeThreshold));
                float smoothFade = fadeFactor * fadeFactor * (3.0 - 2.0 * fadeFactor);

                // 没有 _FadeCell 时，直接显示（factor = 1）
                float noFadeFactor = hasFadeCell ? 0.0 : 1.0;
                float fadeValue = (hasFadeCell ? smoothFade : 0.0) + noFadeFactor;

                return fadeValue * maskedColor;
            }

            ENDCG
        }
    }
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
attribute highp vec2 in_TEXCOORD0;
varying highp vec2 vs_TEXCOORD0;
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
uniform 	mediump float _TextureGroupCount;
uniform 	mediump vec4 _TextureSampleLengths;
uniform 	float _BevelScalar;
uniform 	float _XFlip;
uniform 	float _IsCurved;
uniform 	float _MyPathIndex;
uniform 	float _PathLength;
uniform 	float _ScrollFadeStartTime;
uniform 	float _FadeCell;
uniform 	float _PathStartOffset;
uniform 	vec4 _FlowDirectionArray;
uniform 	vec4 _FlowSpeedArray;
uniform lowp sampler2D _TextureAtlas1;
uniform lowp sampler2D _TextureAtlas3;
uniform lowp sampler2D _TextureAtlas4;
uniform lowp sampler2D _MagnetMaskTex;
varying highp vec2 vs_TEXCOORD0;
#define SV_Target0 gl_FragData[0]
vec4 u_xlat0;
lowp float u_xlat10_0;
bvec2 u_xlatb0;
vec2 u_xlat1;
vec4 u_xlat2;
mediump vec4 u_xlat16_2;
lowp vec4 u_xlat10_2;
vec4 u_xlat3;
lowp vec4 u_xlat10_3;
bool u_xlatb3;
float u_xlat4;
bool u_xlatb4;
mediump float u_xlat16_5;
lowp vec4 u_xlat10_5;
mediump vec2 u_xlat16_6;
vec2 u_xlat7;
int u_xlati7;
bool u_xlatb7;
mediump float u_xlat16_9;
float u_xlat10;
int u_xlati10;
bool u_xlatb10;
float u_xlat11;
bool u_xlatb11;
mediump vec2 u_xlat16_13;
float u_xlat14;
bool u_xlatb14;
float u_xlat15;
float u_xlat17;
bool u_xlatb17;
float u_xlat18;
bool u_xlatb18;
float u_xlat21;
bool u_xlatb21;
float u_xlat22;
bool u_xlatb22;
void main()
{
    u_xlatb0.xy = equal(vec4(_IsCurved, _MyPathIndex, _IsCurved, _IsCurved), vec4(1.0, 0.0, 0.0, 0.0)).xy;
    if(u_xlatb0.x){
        u_xlatb14 = _XFlip==1.0;
        u_xlat21 = (-vs_TEXCOORD0.x) + 1.0;
        u_xlat1.x = (u_xlatb14) ? u_xlat21 : vs_TEXCOORD0.x;
        u_xlat16_2.x = (u_xlatb14) ? -1.0 : 1.0;
        u_xlat14 = log2(u_xlat1.x);
        u_xlat14 = u_xlat14 * _BevelScalar;
        u_xlat3.x = exp2(u_xlat14);
        u_xlat14 = log2(vs_TEXCOORD0.y);
        u_xlat14 = u_xlat14 * _BevelScalar;
        u_xlat1.y = exp2(u_xlat14);
        u_xlat14 = u_xlat1.x + (-vs_TEXCOORD0.y);
        u_xlatb14 = u_xlat14<0.0;
        u_xlat3.y = vs_TEXCOORD0.y;
        u_xlat21 = dot(u_xlat3.xy, u_xlat3.xy);
        u_xlat21 = sqrt(u_xlat21);
        u_xlat15 = dot(u_xlat1.xy, u_xlat1.xy);
        u_xlat15 = sqrt(u_xlat15);
        u_xlat14 = (u_xlatb14) ? u_xlat21 : u_xlat15;
        u_xlatb21 = u_xlat14>=1.0;
        u_xlat21 = (u_xlatb21) ? 0.0 : 1.0;
        u_xlat15 = min(abs(u_xlat1.x), abs(vs_TEXCOORD0.y));
        u_xlat22 = max(abs(u_xlat1.x), abs(vs_TEXCOORD0.y));
        u_xlat22 = float(1.0) / u_xlat22;
        u_xlat15 = u_xlat22 * u_xlat15;
        u_xlat22 = u_xlat15 * u_xlat15;
        u_xlat3.x = u_xlat22 * 0.0208350997 + -0.0851330012;
        u_xlat3.x = u_xlat22 * u_xlat3.x + 0.180141002;
        u_xlat3.x = u_xlat22 * u_xlat3.x + -0.330299497;
        u_xlat22 = u_xlat22 * u_xlat3.x + 0.999866009;
        u_xlat3.x = u_xlat22 * u_xlat15;
        u_xlatb10 = abs(u_xlat1.x)<abs(vs_TEXCOORD0.y);
        u_xlat3.x = u_xlat3.x * -2.0 + 1.57079637;
        u_xlat3.x = u_xlatb10 ? u_xlat3.x : float(0.0);
        u_xlat15 = u_xlat15 * u_xlat22 + u_xlat3.x;
        u_xlatb22 = u_xlat1.x<(-u_xlat1.x);
        u_xlat22 = u_xlatb22 ? -3.14159274 : float(0.0);
        u_xlat15 = u_xlat22 + u_xlat15;
        u_xlat22 = min(u_xlat1.x, vs_TEXCOORD0.y);
        u_xlat3.x = max(u_xlat1.x, vs_TEXCOORD0.y);
        u_xlatb22 = u_xlat22<(-u_xlat22);
        u_xlatb3 = u_xlat3.x>=(-u_xlat3.x);
        u_xlatb22 = u_xlatb22 && u_xlatb3;
        u_xlat15 = (u_xlatb22) ? (-u_xlat15) : u_xlat15;
        u_xlat15 = u_xlat15 * 0.5;
    } else {
        u_xlat1.x = vs_TEXCOORD0.x;
        u_xlat14 = float(0.0);
        u_xlat21 = float(0.0);
        u_xlat15 = 0.0;
        u_xlat16_2.x = 1.0;
    }
    u_xlat14 = u_xlat14 * _IsCurved;
    u_xlat16_9 = (-_IsCurved) + 1.0;
    u_xlat22 = u_xlat1.x * u_xlat16_9;
    u_xlat3.x = u_xlat14 * u_xlat16_2.x + u_xlat22;
    u_xlat14 = u_xlat16_9 * vs_TEXCOORD0.y;
    u_xlat14 = _IsCurved * u_xlat15 + u_xlat14;
    u_xlat15 = _IsCurved * 1.21500003 + u_xlat16_9;
    u_xlat22 = u_xlat14 * u_xlat15;
    u_xlatb4 = 0.0<_TextureGroupCount;
    if(u_xlatb4){
        u_xlat4 = _Time.y * _FlowSpeedArray.x;
        u_xlatb11 = u_xlat4>=(-u_xlat4);
        u_xlat4 = fract(abs(u_xlat4));
        u_xlat4 = (u_xlatb11) ? u_xlat4 : (-u_xlat4);
        u_xlat11 = _MyPathIndex + _PathStartOffset;
        u_xlat11 = u_xlat14 * u_xlat15 + u_xlat11;
        u_xlat11 = u_xlat11 / _TextureSampleLengths.x;
        u_xlat3.y = (-u_xlat4) * _FlowDirectionArray.x + u_xlat11;
        u_xlat10_2 = texture2D(_TextureAtlas1, u_xlat3.xy);
        u_xlat16_2 = u_xlat10_2.wwww * u_xlat10_2;
        u_xlati10 = 1;
    } else {
        u_xlat16_2.x = float(0.0);
        u_xlat16_2.y = float(0.0);
        u_xlat16_2.z = float(0.0);
        u_xlat16_2.w = float(0.0);
        u_xlati10 = 0;
    }
    u_xlat16_5 = float(u_xlati10);
    u_xlatb4 = u_xlat16_5<_TextureGroupCount;
    if(u_xlatb4){
        u_xlat11 = _Time.y * _FlowSpeedArray.y;
        u_xlatb18 = u_xlat11>=(-u_xlat11);
        u_xlat11 = fract(abs(u_xlat11));
        u_xlat11 = (u_xlatb18) ? u_xlat11 : (-u_xlat11);
        u_xlat18 = _MyPathIndex + _PathStartOffset;
        u_xlat18 = u_xlat14 * u_xlat15 + u_xlat18;
        u_xlat18 = u_xlat18 / _TextureSampleLengths.y;
        u_xlat3.z = (-u_xlat11) * _FlowDirectionArray.y + u_xlat18;
        u_xlat10_5 = texture2D(_TextureAtlas3, u_xlat3.xz);
        u_xlat16_2 = u_xlat10_5 * u_xlat10_5.wwww + u_xlat16_2;
        u_xlati10 = 2;
    }
    u_xlat16_6.x = float(u_xlati10);
    u_xlatb10 = u_xlat16_6.x<_TextureGroupCount;
    u_xlatb10 = u_xlatb10 && u_xlatb4;
    if(u_xlatb10){
        u_xlat10 = _Time.y * _FlowSpeedArray.z;
        u_xlatb17 = u_xlat10>=(-u_xlat10);
        u_xlat10 = fract(abs(u_xlat10));
        u_xlat10 = (u_xlatb17) ? u_xlat10 : (-u_xlat10);
        u_xlat17 = _MyPathIndex + _PathStartOffset;
        u_xlat17 = u_xlat14 * u_xlat15 + u_xlat17;
        u_xlat17 = u_xlat17 / _TextureSampleLengths.z;
        u_xlat3.w = (-u_xlat10) * _FlowDirectionArray.z + u_xlat17;
        u_xlat10_3 = texture2D(_TextureAtlas4, u_xlat3.xw);
        u_xlat16_2 = u_xlat10_3 * u_xlat10_3.wwww + u_xlat16_2;
    }
    u_xlat3.x = (-u_xlat21) + 1.0;
    u_xlat0.x = (u_xlatb0.x) ? 0.0 : u_xlat3.x;
    u_xlat0.x = u_xlat0.x + u_xlat21;
    u_xlat2 = u_xlat0.xxxx * u_xlat16_2;
    u_xlat16_6.x = (u_xlatb0.y) ? 1.0 : 0.0;
    u_xlat16_13.x = _PathLength + -1.0;
    u_xlatb0.x = u_xlat16_13.x==_MyPathIndex;
    u_xlatb7 = _MyPathIndex!=0.0;
    u_xlatb0.x = u_xlatb7 && u_xlatb0.x;
    u_xlat16_13.xy = (u_xlatb0.x) ? vec2(1.0, -1.0) : vec2(0.0, 1.0);
    u_xlat1.y = vs_TEXCOORD0.y;
    u_xlat0.xy = u_xlat16_13.yy * u_xlat1.xy + u_xlat16_13.xx;
    u_xlat10_0 = texture2D(_MagnetMaskTex, u_xlat0.xy).x;
    u_xlat16_6.x = u_xlat16_13.x + u_xlat16_6.x;
    u_xlat16_6.x = min(u_xlat16_6.x, 1.0);
    u_xlat16_6.x = (-u_xlat16_6.x) + 1.0;
    u_xlat7.x = (-u_xlat10_0) + 1.0;
    u_xlat0.x = u_xlat16_6.x * u_xlat7.x + u_xlat10_0;
    u_xlat2 = u_xlat0.xxxx * u_xlat2;
    u_xlatb0.x = _FadeCell!=0.0;
    u_xlati7 = int((_FadeCell>=0.0) ? -1 : 0);
    u_xlatb7 = u_xlati7==0;
    u_xlatb7 = u_xlatb7 && u_xlatb0.x;
    u_xlat16_6.xy = (bool(u_xlatb7)) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
    u_xlat7.x = _Time.y + (-_ScrollFadeStartTime);
    u_xlat21 = _IsCurved * 0.0250000004 + 0.25999999;
    u_xlat7.x = u_xlat7.x / u_xlat21;
    u_xlatb21 = u_xlat7.x>=(-u_xlat7.x);
    u_xlat7.x = fract(abs(u_xlat7.x));
    u_xlat7.x = (u_xlatb21) ? u_xlat7.x : (-u_xlat7.x);
    u_xlat14 = (-u_xlat14) * u_xlat15 + 1.0;
    u_xlat21 = u_xlat22 * u_xlat16_6.y;
    u_xlat7.y = u_xlat16_6.x * u_xlat14 + u_xlat21;
    u_xlat21 = u_xlat7.x + -0.0500000007;
    u_xlat7.xy = (-vec2(u_xlat21)) + u_xlat7.xy;
    u_xlat7.x = float(1.0) / u_xlat7.x;
    u_xlat7.x = u_xlat7.x * u_xlat7.y;
    u_xlat7.x = clamp(u_xlat7.x, 0.0, 1.0);
    u_xlat14 = u_xlat7.x * -2.0 + 3.0;
    u_xlat7.x = u_xlat7.x * u_xlat7.x;
    u_xlat7.x = u_xlat7.x * u_xlat14;
    u_xlat16_6.x = (u_xlatb0.x) ? 0.0 : 1.0;
    u_xlat0.x = u_xlatb0.x ? u_xlat7.x : float(0.0);
    u_xlat0.x = u_xlat0.x + u_xlat16_6.x;
    u_xlat0 = u_xlat0.xxxx * u_xlat2;
    SV_Target0 = u_xlat0;
    return;
}

#endif

ENDGLSL
*/
