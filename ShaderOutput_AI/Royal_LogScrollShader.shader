// ============================================================================
// Royal/LogScrollShader - Cg/HLSL 版本
// ============================================================================
// 整体说明：
// 这是一个卷轴日志（Log Scroll）着色器，用于模拟游戏中打开卷轴/书卷的效果。
// 它综合使用了 6 张纹理来实现丰富的视觉效果：
//   - _ScrollTexture: 卷轴主体纹理（内容）
//   - _LogMask: 日志区域遮罩（决定哪些区域可见）
//   - _Highlight: 高光纹理（点亮效果）
//   - _HeadMask: 卷轴头部遮罩（控制卷轴边缘形状）
//   - _HeadScrollMask: 头部滚动遮罩（控制卷轴展开动画）
//   - _HeadShadow: 头部阴影纹理（让卷边看起来有立体感）
//
// 核心逻辑：
// 1. 根据 _Width（宽度）参数，把卷轴两侧边缘做弯曲处理（模拟卷起的效果）
// 2. 卷轴内容会根据时间滚动（_TurnEnabled 控制是否启用）
// 3. 多层纹理叠加：内容 + 高光 + 阴影 + 遮罩 = 最终效果
// ============================================================================

Shader "Royal/LogScrollShader" {
    Properties {
        _ScrollTexture ("Scroll Texture", 2D) = "white" {}
        _LogMask ("Log Mask", 2D) = "white" {}
        _Highlight ("Highlight", 2D) = "white" {}
        _HeadMask ("Head Mask", 2D) = "white" {}
        _HeadScrollMask ("Head Scroll Mask", 2D) = "white" {}
        _HeadShadow ("Head Shadow", 2D) = "white" {}
        _Width ("Width", Float) = 1
        _TurnEnabled ("_TurnEnabled", Float) = 0
        _StartTime ("_StartTime", Float) = 0
        _ShadowFadeOutEnabled ("_ShadowFadeOutEnabled", Float) = 0
        _ShadowFadeOutStartTime ("_ShadowFadeOutStartTime", Float) = 0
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

            // ----------------------------------------------------------------
            // 属性声明
            // ----------------------------------------------------------------
            sampler2D _ScrollTexture;     // 卷轴主体纹理
            sampler2D _LogMask;           // 日志遮罩
            sampler2D _Highlight;         // 高光纹理
            sampler2D _HeadMask;          // 头部遮罩
            sampler2D _HeadScrollMask;    // 头部滚动遮罩
            sampler2D _HeadShadow;        // 头部阴影
            int _Width;                   // 卷轴宽度（整数，用于控制卷曲分段数）
            int _TurnEnabled;             // 是否启用翻页/滚动动画
            float _StartTime;             // 动画开始时间
            int _ShadowFadeOutEnabled;    // 是否启用阴影淡出
            float _ShadowFadeOutStartTime; // 阴影淡出开始时间
            // 注意：_Time 由 UnityCG.cginc 自动提供

            // ----------------------------------------------------------------
            // 结构体定义
            // ----------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
            };

            struct v2f {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
            };

            // ----------------------------------------------------------------
            // 顶点着色器：标准空间变换
            // ----------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                o.uv = v.uv;
                o.pos = UnityObjectToClipPos(v.vertex);
                return o;
            }

            // ----------------------------------------------------------------
            // 片元着色器：卷轴效果的核心逻辑
            // ----------------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target {
                // === 第一步：类型转换 ===
                // 原始代码把 int 转成 float 来做计算
                float widthF = (float)_Width;
                float turnF = (float)_TurnEnabled;
                float shadowFadeF = (float)_ShadowFadeOutEnabled;

                // === 第二步：卷轴边缘弯曲 UV 计算 ===
                // halfEdge 是卷轴边缘的宽度（UV 空间中）
                // 比如 _Width=10 时，halfEdge=0.05，表示左右各 5% 是"卷起"的区域
                float halfEdge = 0.5 / widthF;
                float rightThreshold = 1.0 - halfEdge;

                // 判断当前像素是否在左边缘或右边缘
                bool isLeftEdge = halfEdge >= i.uv.x;
                bool isRightEdge = i.uv.x >= rightThreshold;
                bool isAnyEdge = isLeftEdge || isRightEdge;

                float rightMask = isRightEdge ? 1.0 : 0.0;
                float leftMask = isLeftEdge ? 1.0 : 0.0;

                // 左边缘：UV 乘以宽度，实现"卷起"的压缩效果
                float leftUV = leftMask * i.uv.x;
                // 中间区域：固定在 0.5（卷轴展开的中央部分）
                float midUV = isAnyEdge ? 0.0 : 0.5;
                float edgeUV = leftUV * widthF + midUV;

                // 右边缘：从右侧开始的镜像卷曲
                float rightOffset = i.uv.x - 0.899999976;
                float rightBase = 1.0 - widthF * 0.100000001;
                float rightUV = rightOffset * widthF + rightBase;

                // 最终卷曲 UV 的 X 坐标
                float curledX = rightMask * rightUV + edgeUV;

                // === 第三步：采样头部纹理 ===
                // 头部阴影和头部遮罩用卷曲后的 X 坐标 + 原始 Y 坐标
                float2 headUV = float2(curledX, i.uv.y);
                float4 headShadowColor = tex2D(_HeadShadow, headUV);
                float headMaskValue = tex2D(_HeadMask, headUV).x;

                // === 第四步：计算滚动偏移 ===
                // 动画进度：时间差 * 速度 1.6，取小数部分实现循环
                float scrollProgress = (_Time.y - _StartTime) * 1.60000002;
                scrollProgress = frac(scrollProgress);
                // 只有 _TurnEnabled 开启时才有滚动
                float scrollAmount = turnF * scrollProgress;

                // 两个不同速率的滚动 UV（用于不同纹理层）
                float scrollUV_A = i.uv.y * 0.333333343 + scrollAmount;
                float scrollUV_B = i.uv.y * 0.434782624 + scrollAmount;

                // === 第五步：采样头部滚动遮罩 ===
                float2 headScrollUV = float2(curledX, scrollUV_A + 1.67999995);
                float headScrollMaskValue = tex2D(_HeadScrollMask, headScrollUV).x;

                // === 第六步：采样卷轴主体纹理 ===
                // X 坐标 = 宽度 * UV.x * 0.25（让纹理在卷轴上正确铺展）
                float scrollTexU = widthF * i.uv.x * 0.25;
                float2 scrollTexUV = float2(scrollTexU, scrollUV_B + 0.289999992);
                float3 scrollColor = tex2D(_ScrollTexture, scrollTexUV).xyz;

                // === 第七步：采样高光纹理并混合 ===
                float4 highlightColor = tex2D(_Highlight, i.uv);
                // 用高光的 alpha 在卷轴颜色和高光颜色之间插值
                // 这就是 lerp 的手动实现：result = a + alpha * (b - a)
                float3 blendedContent = highlightColor.www * (highlightColor.xyz - scrollColor) + scrollColor;

                // === 第八步：叠加阴影 ===
                float3 shadowDiff = headShadowColor.xyz - blendedContent;
                float shadowIntensity = headShadowColor.w * 1.20000005;

                // 阴影淡出：随时间减弱阴影效果
                float fadeProgress = shadowFadeF * (_Time.y - _ShadowFadeOutStartTime);
                fadeProgress = min(fadeProgress, 1.0);
                fadeProgress = (1.0 - fadeProgress) * 0.699999988 + 0.300000012;
                float finalShadow = fadeProgress * shadowIntensity;

                // 混合阴影和内容
                float4 result;
                result.xyz = finalShadow * shadowDiff + blendedContent;
                result.w = 1.0;

                // === 第九步：应用日志遮罩 ===
                // 日志遮罩决定哪些区域是可见的
                float logMaskU = i.uv.x * 0.0909090936;
                float logMaskScrollU = logMaskU * widthF + scrollAmount;
                float2 logMaskUV = float2(logMaskScrollU, i.uv.y);
                float logMaskValue = tex2D(_LogMask, logMaskUV).x;
                result = logMaskValue * result;

                // === 第十步：应用头部遮罩和滚动遮罩 ===
                // 层层遮罩相乘，最终决定每个像素的透明度
                result = headMaskValue * result;
                result = headScrollMaskValue * result;

                return result;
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
uniform 	int _Width;
uniform 	int _TurnEnabled;
uniform 	float _StartTime;
uniform 	int _ShadowFadeOutEnabled;
uniform 	float _ShadowFadeOutStartTime;
uniform lowp sampler2D _LogMask;
uniform lowp sampler2D _HeadMask;
uniform lowp sampler2D _Highlight;
uniform lowp sampler2D _HeadShadow;
uniform lowp sampler2D _HeadScrollMask;
uniform lowp sampler2D _ScrollTexture;
varying highp vec2 vs_TEXCOORD0;
#define SV_Target0 gl_FragData[0]
vec3 u_xlat0;
mediump vec4 u_xlat16_0;
lowp float u_xlat10_0;
vec4 u_xlat1;
lowp vec4 u_xlat10_1;
bool u_xlatb1;
mediump vec4 u_xlat16_2;
lowp vec4 u_xlat10_2;
vec2 u_xlat3;
lowp vec4 u_xlat10_3;
mediump vec3 u_xlat16_4;
mediump vec3 u_xlat16_5;
float u_xlat7;
bool u_xlatb7;
float u_xlat12;
float u_xlat13;
lowp float u_xlat10_13;
float u_xlat18;
lowp float u_xlat10_18;
bool u_xlatb18;
float u_xlat19;
mediump float u_xlat16_22;
void main()
{
    u_xlat0.xyz = vec3(ivec3(_TurnEnabled, _Width, _ShadowFadeOutEnabled));
    u_xlat18 = 0.5 / u_xlat0.y;
    u_xlat1.x = (-u_xlat18) + 1.0;
    u_xlatb18 = u_xlat18>=vs_TEXCOORD0.x;
    u_xlatb1 = vs_TEXCOORD0.x>=u_xlat1.x;
    u_xlatb7 = u_xlatb18 || u_xlatb1;
    u_xlat1.x = u_xlatb1 ? 1.0 : float(0.0);
    u_xlat18 = u_xlatb18 ? 1.0 : float(0.0);
    u_xlat18 = u_xlat18 * vs_TEXCOORD0.x;
    u_xlat7 = (u_xlatb7) ? 0.0 : 0.5;
    u_xlat18 = u_xlat18 * u_xlat0.y + u_xlat7;
    u_xlat7 = vs_TEXCOORD0.x + -0.899999976;
    u_xlat13 = (-u_xlat0.y) * 0.100000001 + 1.0;
    u_xlat7 = u_xlat7 * u_xlat0.y + u_xlat13;
    u_xlat1.x = u_xlat1.x * u_xlat7 + u_xlat18;
    u_xlat1.z = vs_TEXCOORD0.y;
    u_xlat10_2 = texture2D(_HeadShadow, u_xlat1.xz);
    u_xlat10_18 = texture2D(_HeadMask, u_xlat1.xz).x;
    u_xlat13 = _Time.y + (-_StartTime);
    u_xlat13 = u_xlat13 * 1.60000002;
    u_xlat13 = fract(u_xlat13);
    u_xlat0.x = u_xlat0.x * u_xlat13;
    u_xlat3.xy = vs_TEXCOORD0.yy * vec2(0.333333343, 0.434782624) + u_xlat0.xx;
    u_xlat1.yw = u_xlat3.yx + vec2(0.289999992, 1.67999995);
    u_xlat10_13 = texture2D(_HeadScrollMask, u_xlat1.xw).x;
    u_xlat19 = u_xlat0.y * vs_TEXCOORD0.x;
    u_xlat1.x = u_xlat19 * 0.25;
    u_xlat10_1.xyw = texture2D(_ScrollTexture, u_xlat1.xy).xyz;
    u_xlat10_3 = texture2D(_Highlight, vs_TEXCOORD0.xy);
    u_xlat16_4.xyz = (-u_xlat10_1.xyw) + u_xlat10_3.xyz;
    u_xlat16_4.xyz = u_xlat10_3.www * u_xlat16_4.xyz + u_xlat10_1.xyw;
    u_xlat16_5.xyz = u_xlat10_2.xyz + (-u_xlat16_4.xyz);
    u_xlat16_22 = u_xlat10_2.w * 1.20000005;
    u_xlat1.x = _Time.y + (-_ShadowFadeOutStartTime);
    u_xlat12 = u_xlat0.z * u_xlat1.x;
    u_xlat12 = min(u_xlat12, 1.0);
    u_xlat12 = (-u_xlat12) + 1.0;
    u_xlat12 = u_xlat12 * 0.699999988 + 0.300000012;
    u_xlat12 = u_xlat12 * u_xlat16_22;
    u_xlat16_2.xyz = vec3(u_xlat12) * u_xlat16_5.xyz + u_xlat16_4.xyz;
    u_xlat16_2.w = 1.0;
    u_xlat12 = vs_TEXCOORD0.x * 0.0909090936;
    u_xlat0.x = u_xlat12 * u_xlat0.y + u_xlat0.x;
    u_xlat0.y = vs_TEXCOORD0.y;
    u_xlat10_0 = texture2D(_LogMask, u_xlat0.xy).x;
    u_xlat16_2 = vec4(u_xlat10_0) * u_xlat16_2;
    u_xlat16_0 = vec4(u_xlat10_18) * u_xlat16_2;
    SV_Target0 = vec4(u_xlat10_13) * u_xlat16_0;
    return;
}

#endif

ENDGLSL
*/
