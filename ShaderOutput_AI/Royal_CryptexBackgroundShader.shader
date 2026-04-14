// ============================================================================
// Royal/CryptexBackgroundShader - Cg/HLSL 版本
// ============================================================================
// 整体说明：
// 这是一个密码转盘（Cryptex）背景着色器。它的作用是根据转盘的宽度和高度，
// 对主纹理进行缩放和偏移采样，从而让纹理图案正确地贴合在转盘背景上。
// 你可以把它想象成：把一张大图片裁剪并移动到合适的位置，刚好覆盖住转盘。
// ============================================================================

Shader "Royal/CryptexBackgroundShader" {
    Properties {
        _MainTex ("MainTex", 2D) = "white" {}
        _CryptexHeight ("Cryptex Height", Float) = 0
        _CryptexWidth ("Cryptex Width", Float) = 0
        _PatternOffset ("PatternOffset", Float) = -0.69
    }
    SubShader {
        Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Quad" "Queue" = "Transparent" "RenderType" = "Transparent" }
        Pass {
            Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Quad" "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------------
            // 着色器属性声明
            // 这些变量与 Properties 块中的属性一一对应，Unity 会自动把面板上的值传进来
            // ----------------------------------------------------------------
            sampler2D _MainTex;       // 主纹理（转盘背景图案）
            float _PatternOffset;     // 图案水平偏移量
            float _CryptexHeight;     // 转盘高度参数
            float _CryptexWidth;      // 转盘宽度参数

            // ----------------------------------------------------------------
            // 顶点着色器的输入结构体
            // 每个顶点都会携带这些数据从模型传入 GPU
            // ----------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;    // 顶点位置（模型空间坐标）
                float2 uv : TEXCOORD0;       // 纹理坐标（UV，用来决定贴图哪个位置）
                float4 color : COLOR0;        // 顶点颜色
            };

            // ----------------------------------------------------------------
            // 顶点着色器输出 / 片元着色器输入结构体
            // 顶点着色器计算完的数据通过这个结构体传给片元着色器
            // GPU 会在三角形内部自动对这些值做插值（就像渐变一样平滑过渡）
            // ----------------------------------------------------------------
            struct v2f {
                float4 pos : SV_POSITION;    // 裁剪空间坐标（GPU 用来决定像素在屏幕哪里）
                float2 uv : TEXCOORD0;       // 纹理坐标（传递给片元着色器使用）
                float4 color : COLOR0;        // 顶点颜色
            };

            // ----------------------------------------------------------------
            // 顶点着色器
            // 作用：把模型空间的顶点变换到屏幕空间，并把 UV 和颜色传递下去
            // 这是所有着色器都需要的基本步骤，就像"告诉 GPU 这个三角形画在屏幕哪里"
            // ----------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                o.uv = v.uv;
                // UnityObjectToClipPos 是 Unity 内置函数，
                // 它把模型空间坐标 → 世界空间 → 视图空间 → 裁剪空间，一步到位
                o.pos = UnityObjectToClipPos(v.vertex);
                o.color = v.color;
                return o;
            }

            // ----------------------------------------------------------------
            // 片元着色器
            // 作用：决定每个像素最终显示什么颜色
            // 这里的核心逻辑是：根据转盘尺寸重新计算 UV，然后采样纹理
            // ----------------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target {
                // 第一步：根据转盘宽高计算纹理可见区域的像素尺寸
                // 140 是缩放系数，520/420 是基准偏移量
                // 想象成：转盘越宽/越高，显示的纹理区域就越大
                float2 scaledSize = float2(_CryptexWidth, _CryptexHeight) * 140.0 + float2(-520.0, -420.0);

                // 第二步：恢复到正数范围（加回之前减去的偏移）
                float2 adjustedSize = scaledSize + float2(520.0, 420.0);

                // 第三步：将 UV 乘以调整后的尺寸，再归一化
                // 0.00192... = 1/520，0.00238... = 1/420
                // 这相当于把像素坐标转换回 0~1 的 UV 范围
                float2 scaledUV = adjustedSize * i.uv;
                scaledUV = scaledUV * float2(0.00192307692, 0.00238095247);

                // 第四步：减去缩放偏移，让纹理居中显示
                float2 centeredUV;
                centeredUV.x = scaledSize.x * (-0.000961538462) + scaledUV.x;
                centeredUV.y = scaledSize.y * (-0.00119047624) + scaledUV.y;

                // 第五步：水平方向加上图案偏移量（_PatternOffset 控制左右移动）
                float finalU = centeredUV.x + _PatternOffset;

                // 第六步：采样纹理并输出
                fixed4 col = tex2D(_MainTex, float2(finalU, centeredUV.y));
                return col;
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
uniform 	float _PatternOffset;
uniform 	float _CryptexHeight;
uniform 	float _CryptexWidth;
uniform lowp sampler2D _MainTex;
varying highp vec2 vs_TEXCOORD0;
#define SV_Target0 gl_FragData[0]
vec3 u_xlat0;
lowp vec4 u_xlat10_0;
mediump vec2 u_xlat16_1;
vec2 u_xlat4;
void main()
{
    u_xlat0.xy = vec2(_CryptexWidth, _CryptexHeight) * vec2(140.0, 140.0) + vec2(-520.0, -420.0);
    u_xlat16_1.xy = u_xlat0.xy + vec2(520.0, 420.0);
    u_xlat4.xy = u_xlat16_1.xy * vs_TEXCOORD0.xy;
    u_xlat4.xy = u_xlat4.xy * vec2(0.00192307692, 0.00238095247);
    u_xlat0.yz = u_xlat0.xy * vec2(-0.000961538462, -0.00119047624) + u_xlat4.xy;
    u_xlat0.x = u_xlat0.y + _PatternOffset;
    u_xlat10_0 = texture2D(_MainTex, u_xlat0.xz);
    SV_Target0 = u_xlat10_0;
    return;
}

#endif

ENDGLSL
*/
