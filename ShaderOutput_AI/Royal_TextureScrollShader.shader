// ============================================================================
// Royal/TextureScrollShader - Cg/HLSL 转换版
// ============================================================================
// 【着色器用途】
// 这是"纹理滚动"着色器的完整版本，用于弹球(Pinball)游戏中轨道/路径上的
// 多层滚动纹理效果。支持最多4层纹理图集叠加，每层独立滚动。
//
// 【与 Fallback 版本的区别】
// 1. 支持4层纹理（Fallback只有3层）
// 2. 纹理采样使用 Atlas1/2/3/4（Fallback用 Atlas1/3/4）
// 3. 支持 _RandomTimeOffset 随机时间偏移（让不同路径不同步）
// 4. 有额外的路径数据参数(PathDataA~D)和FlowMap功能（本Pass未使用）
//
// 【核心流程】
// 弯曲UV变换 → 多层滚动纹理采样 → 弯曲遮罩 → 磁铁遮罩 → 淡入淡出
// ============================================================================

Shader "Royal/TextureScrollShader" {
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
        [Toggle(PATH)] _PathingEnabled ("Enable Pathing", Float) = 0
        [HideInInspector] _MyPathIndex ("My Path Index", Float) = 0
        [HideInInspector] _PathStartOffset ("Path Start Offset", Float) = 0
        [HideInInspector] _PathLength ("Path Length", Float) = 0
        [HideInInspector] _PathDataA ("Path Data A", Vector) = (0,0,0,0)
        [HideInInspector] _PathDataB ("Path Data B", Vector) = (0,0,0,0)
        [HideInInspector] _PathDataC ("Path Data C", Vector) = (0,0,0,0)
        [HideInInspector] _PathDataD ("Path Data D", Vector) = (0,0,0,0)
        [Toggle(FLOWMAP)] _FlowMapEnabled ("Enable Flow Map", Float) = 0
        [NoScaleOffset] _FlowMap ("Flow Map", 2D) = "black" {}
        _MinFlowThreshold ("Minimum Flow Threshold", Float) = 0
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
            // 4个纹理图集 + 磁铁遮罩纹理
            // ----------------------------------------------------------
            sampler2D _TextureAtlas1;
            sampler2D _TextureAtlas2;
            sampler2D _TextureAtlas3;
            sampler2D _TextureAtlas4;
            sampler2D _MagnetMaskTex;

            float _TextureGroupCount;
            float4 _TextureSampleLengths;
            float4 _FlowSpeedArray;
            float4 _FlowDirectionArray;
            float _XFlip;
            float _IsCurved;
            float _BevelScalar;
            float _MyPathIndex;
            float _PathStartOffset;
            float _PathLength;
            float _ScrollFadeStartTime;
            float _FadeCell;
            float _RandomTimeOffset;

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
            // 与 Fallback 版本相同的辅助函数。
            // ----------------------------------------------------------
            float signedFrac(float x)
            {
                bool isPositive = x >= -x;
                float result = frac(abs(x));
                return isPositive ? result : -result;
            }

            // ----------------------------------------------------------
            // 【片元着色器】
            // 整体结构与 Fallback 版非常相似，但多了第4层纹理和
            // _RandomTimeOffset 的支持。
            // ----------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target
            {
                // =====================================================
                // 第一部分：弯曲路径的UV变换
                // =====================================================
                // 与 Fallback 版完全相同的弯曲UV逻辑。
                // 当 _IsCurved == 1 时，用极坐标+斜角变换处理UV。

                bool isCurved = (_IsCurved == 1.0);
                bool isFirstPath = (_MyPathIndex == 0.0);

                float mappedU;
                float curvedMask = 0.0;
                float curvedV = 0.0;
                float flipSign = 1.0;

                if (isCurved)
                {
                    bool isFlipped = (_XFlip == 1.0);
                    float baseU = isFlipped ? (1.0 - i.uv.x) : i.uv.x;
                    flipSign = isFlipped ? -1.0 : 1.0;

                    // 斜角变换
                    float beveledU = exp2(log2(baseU) * _BevelScalar);
                    float beveledV = exp2(log2(i.uv.y) * _BevelScalar);

                    // 圆形裁剪距离
                    float distFromCorner = (baseU < i.uv.y)
                        ? sqrt(beveledU * beveledU + i.uv.y * i.uv.y)
                        : sqrt(baseU * baseU + beveledV * beveledV);
                    curvedMask = (distFromCorner >= 1.0) ? 0.0 : 1.0;

                    // 手动 atan2 近似（快速多项式版本）
                    float absU = abs(baseU);
                    float absV = abs(i.uv.y);
                    float minVal = min(absU, absV);
                    float maxVal = max(absU, absV);
                    float ratio = minVal / maxVal;
                    float ratioSq = ratio * ratio;

                    float atanApprox = ratioSq * 0.0208351 + (-0.0851330);
                    atanApprox = ratioSq * atanApprox + 0.180141;
                    atanApprox = ratioSq * atanApprox + (-0.3303);
                    atanApprox = ratioSq * atanApprox + 0.999866;
                    float atanResult = atanApprox * ratio;

                    float piOver2Correction = atanResult * (-2.0) + 1.5707964;
                    piOver2Correction = (absU < absV) ? piOver2Correction : 0.0;
                    float angle = ratio * atanApprox + piOver2Correction;
                    float piCorrection = (baseU < -baseU) ? -3.1415927 : 0.0;
                    angle = piCorrection + angle;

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
                float linearWeight = 1.0 - _IsCurved;
                float finalU = _IsCurved * curvedMask * flipSign + mappedU * linearWeight;
                float blendedV = linearWeight * i.uv.y + _IsCurved * curvedV;
                float vScale = _IsCurved * 1.215 + linearWeight;
                float scaledV = blendedV * vScale;

                // =====================================================
                // 第三部分：4层滚动纹理采样与叠加
                // =====================================================
                // 与 Fallback 的关键区别：
                // 1. 使用 _RandomTimeOffset 偏移每层的滚动时间
                // 2. 纹理图集按顺序使用 Atlas1/2/3/4
                // 3. 最多4层叠加
                float4 accumulatedColor = float4(0, 0, 0, 0);
                int layerIndex = 0;
                bool prevLayerActive = false;

                // --- 第1层 (Atlas1) ---
                if (_TextureGroupCount > 0.0)
                {
                    float scrollTime = signedFrac(_Time.y * _FlowSpeedArray.x);
                    float pathBase = _MyPathIndex + _PathStartOffset;
                    float pathOffset = (blendedV * vScale + pathBase) / _TextureSampleLengths.x;
                    // 注意：完整版多了 _RandomTimeOffset
                    float scrollOffset = scrollTime * _FlowDirectionArray.x + _RandomTimeOffset;
                    float2 uv1 = float2(finalU, -scrollOffset + pathOffset);
                    float4 tex1 = tex2D(_TextureAtlas1, uv1);
                    accumulatedColor = tex1.a * tex1;
                    layerIndex = 1;
                }

                // --- 第2层 (Atlas2) ---
                // Fallback 版跳过了 Atlas2，但完整版使用它
                prevLayerActive = ((float)layerIndex < _TextureGroupCount);
                if (prevLayerActive)
                {
                    float scrollTime = signedFrac(_Time.y * _FlowSpeedArray.y);
                    float pathBase = _MyPathIndex + _PathStartOffset;
                    float pathOffset = (blendedV * vScale + pathBase) / _TextureSampleLengths.y;
                    float scrollOffset = scrollTime * _FlowDirectionArray.y + _RandomTimeOffset;
                    float2 uv2 = float2(finalU, -scrollOffset + pathOffset);
                    float4 tex2 = tex2D(_TextureAtlas2, uv2);
                    accumulatedColor += tex2 * tex2.a;
                    layerIndex = 2;
                }

                // --- 第3层 (Atlas3) ---
                bool canAddLayer3 = ((float)layerIndex < _TextureGroupCount) && prevLayerActive;
                if (canAddLayer3)
                {
                    float scrollTime = signedFrac(_Time.y * _FlowSpeedArray.z);
                    float pathBase = _MyPathIndex + _PathStartOffset;
                    float pathOffset = (blendedV * vScale + pathBase) / _TextureSampleLengths.z;
                    float scrollOffset = scrollTime * _FlowDirectionArray.z + _RandomTimeOffset;
                    float2 uv3 = float2(finalU, -scrollOffset + pathOffset);
                    float4 tex3 = tex2D(_TextureAtlas3, uv3);
                    accumulatedColor += tex3 * tex3.a;
                    layerIndex = 3;
                }

                // --- 第4层 (Atlas4) ---
                // 这是完整版独有的第4层
                bool canAddLayer4 = ((float)layerIndex < _TextureGroupCount) && canAddLayer3;
                if (canAddLayer4)
                {
                    float scrollTime = signedFrac(_Time.y * _FlowSpeedArray.w);
                    float pathBase = _MyPathIndex + _PathStartOffset;
                    float pathOffset = (blendedV * vScale + pathBase) / _TextureSampleLengths.w;
                    float scrollOffset = scrollTime * _FlowDirectionArray.w + _RandomTimeOffset;
                    float2 uv4 = float2(finalU, -scrollOffset + pathOffset);
                    float4 tex4 = tex2D(_TextureAtlas4, uv4);
                    accumulatedColor += tex4 * tex4.a;
                }

                // =====================================================
                // 第四部分：弯曲遮罩
                // =====================================================
                float edgeMask = isCurved ? 0.0 : (1.0 - curvedMask);
                float finalMask = edgeMask + curvedMask;
                float4 maskedColor = finalMask * accumulatedColor;

                // =====================================================
                // 第五部分：磁铁遮罩（与 Fallback 版逻辑相同）
                // =====================================================
                float lastPathIndex = _PathLength - 1.0;
                bool isLastPath = (lastPathIndex == _MyPathIndex) && (_MyPathIndex != 0.0);
                float2 magnetFlip = isLastPath ? float2(1.0, -1.0) : float2(0.0, 1.0);
                float2 magnetUV = magnetFlip.y * float2(mappedU, i.uv.y) + magnetFlip.x;
                float magnetMask = tex2D(_MagnetMaskTex, magnetUV).r;

                float pathFirstMask = isFirstPath ? 1.0 : 0.0;
                float combinedPathMask = lastPathIndex + pathFirstMask;
                combinedPathMask = 1.0 - min(combinedPathMask, 1.0);
                float invertedMagnet = 1.0 - magnetMask;
                float magnetBlend = combinedPathMask * invertedMagnet + magnetMask;

                maskedColor *= magnetBlend;

                // =====================================================
                // 第六部分：时间淡入淡出（与 Fallback 版逻辑相同）
                // =====================================================
                bool hasFadeCell = (_FadeCell != 0.0);
                bool isFadeCellNegative = !(_FadeCell >= 0.0) && hasFadeCell;

                float2 fadeDir = isFadeCellNegative ? float2(1.0, 0.0) : float2(0.0, 1.0);

                float fadeTimeDuration = _IsCurved * 0.025 + 0.26;
                float fadeProgress = signedFrac((_Time.y - _ScrollFadeStartTime) / fadeTimeDuration);

                float invertedScaledV = 1.0 - blendedV * vScale;
                float positionFade = fadeDir.x * invertedScaledV + fadeDir.y * scaledV;

                float fadeThreshold = fadeProgress - 0.05;
                float fadeFactor = saturate((positionFade - fadeThreshold) / (fadeProgress - fadeThreshold));
                float smoothFade = fadeFactor * fadeFactor * (3.0 - 2.0 * fadeFactor);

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
uniform 	vec4 _FlowSpeedArray;
uniform 	vec4 _FlowDirectionArray;
uniform 	mediump float _XFlip;
uniform 	mediump float _IsCurved;
uniform 	mediump float _BevelScalar;
uniform 	mediump float _MyPathIndex;
uniform 	mediump float _PathStartOffset;
uniform 	mediump float _PathLength;
uniform 	float _ScrollFadeStartTime;
uniform 	mediump float _FadeCell;
uniform 	mediump float _RandomTimeOffset;
uniform lowp sampler2D _TextureAtlas1;
uniform lowp sampler2D _TextureAtlas2;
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
int u_xlati4;
bool u_xlatb4;
mediump float u_xlat16_5;
lowp vec4 u_xlat10_5;
mediump vec2 u_xlat16_6;
vec2 u_xlat7;
int u_xlati7;
bool u_xlatb7;
mediump float u_xlat16_9;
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
float u_xlat24;
bool u_xlatb24;
float u_xlat25;
bool u_xlatb25;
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
        u_xlat16_2.x = _MyPathIndex + _PathStartOffset;
        u_xlat11 = u_xlat14 * u_xlat15 + u_xlat16_2.x;
        u_xlat11 = u_xlat11 / _TextureSampleLengths.x;
        u_xlat4 = u_xlat4 * _FlowDirectionArray.x + _RandomTimeOffset;
        u_xlat3.y = (-u_xlat4) + u_xlat11;
        u_xlat10_2 = texture2D(_TextureAtlas1, u_xlat3.xy);
        u_xlat16_2 = u_xlat10_2.wwww * u_xlat10_2;
        u_xlati4 = 1;
    } else {
        u_xlat16_2.x = float(0.0);
        u_xlat16_2.y = float(0.0);
        u_xlat16_2.z = float(0.0);
        u_xlat16_2.w = float(0.0);
        u_xlati4 = 0;
    }
    u_xlat16_5 = float(u_xlati4);
    u_xlatb11 = u_xlat16_5<_TextureGroupCount;
    if(u_xlatb11){
        u_xlat18 = _Time.y * _FlowSpeedArray.y;
        u_xlatb25 = u_xlat18>=(-u_xlat18);
        u_xlat18 = fract(abs(u_xlat18));
        u_xlat18 = (u_xlatb25) ? u_xlat18 : (-u_xlat18);
        u_xlat16_5 = _MyPathIndex + _PathStartOffset;
        u_xlat25 = u_xlat14 * u_xlat15 + u_xlat16_5;
        u_xlat25 = u_xlat25 / _TextureSampleLengths.y;
        u_xlat18 = u_xlat18 * _FlowDirectionArray.y + _RandomTimeOffset;
        u_xlat3.z = (-u_xlat18) + u_xlat25;
        u_xlat10_5 = texture2D(_TextureAtlas2, u_xlat3.xz);
        u_xlat16_2 = u_xlat10_5 * u_xlat10_5.wwww + u_xlat16_2;
        u_xlati4 = 2;
    }
    u_xlat16_6.x = float(u_xlati4);
    u_xlatb17 = u_xlat16_6.x<_TextureGroupCount;
    u_xlatb17 = u_xlatb17 && u_xlatb11;
    if(u_xlatb17){
        u_xlat11 = _Time.y * _FlowSpeedArray.z;
        u_xlatb18 = u_xlat11>=(-u_xlat11);
        u_xlat11 = fract(abs(u_xlat11));
        u_xlat11 = (u_xlatb18) ? u_xlat11 : (-u_xlat11);
        u_xlat16_6.x = _MyPathIndex + _PathStartOffset;
        u_xlat18 = u_xlat14 * u_xlat15 + u_xlat16_6.x;
        u_xlat18 = u_xlat18 / _TextureSampleLengths.z;
        u_xlat11 = u_xlat11 * _FlowDirectionArray.z + _RandomTimeOffset;
        u_xlat3.w = (-u_xlat11) + u_xlat18;
        u_xlat10_5 = texture2D(_TextureAtlas3, u_xlat3.xw);
        u_xlat16_2 = u_xlat10_5 * u_xlat10_5.wwww + u_xlat16_2;
        u_xlati4 = 3;
    }
    u_xlat16_6.x = float(u_xlati4);
    u_xlatb24 = u_xlat16_6.x<_TextureGroupCount;
    u_xlatb17 = u_xlatb24 && u_xlatb17;
    if(u_xlatb17){
        u_xlat17 = _Time.y * _FlowSpeedArray.w;
        u_xlatb24 = u_xlat17>=(-u_xlat17);
        u_xlat17 = fract(abs(u_xlat17));
        u_xlat17 = (u_xlatb24) ? u_xlat17 : (-u_xlat17);
        u_xlat16_6.x = _MyPathIndex + _PathStartOffset;
        u_xlat24 = u_xlat14 * u_xlat15 + u_xlat16_6.x;
        u_xlat24 = u_xlat24 / _TextureSampleLengths.w;
        u_xlat17 = u_xlat17 * _FlowDirectionArray.w + _RandomTimeOffset;
        u_xlat3.y = (-u_xlat17) + u_xlat24;
        u_xlat10_3 = texture2D(_TextureAtlas4, u_xlat3.xy);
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
