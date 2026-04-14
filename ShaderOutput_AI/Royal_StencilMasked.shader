// ============================================================================
// Royal/StencilMasked - Cg/HLSL 转换版
// ============================================================================
// 【着色器用途】
// 这是一个"模板遮罩精灵"着色器，用于配合 Stencil Buffer（模板缓冲区）
// 来裁剪精灵的可见区域。常见用途：在UI中实现圆角裁剪、窗口遮罩等效果。
//
// 【特殊功能】
// 1. PixelSnap（像素对齐）：顶点着色器中会将顶点位置"吸附"到最近的像素
//    位置，避免亚像素偏移导致的模糊（对像素风格游戏非常重要）
// 2. 预乘Alpha：片元着色器输出时用 alpha * color，这是 Unity 中
//    Blend One OneMinusSrcAlpha 混合模式所要求的格式
// ============================================================================

Shader "Royal/StencilMasked" {
    Properties {
        [PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Tint", Vector) = (1,1,1,1)
        [MaterialToggle] PixelSnap ("Pixel snap", Float) = 0
        _StencilRef ("Stencil Reference", Float) = 1
        [Enum(UnityEngine.Rendering.CompareFunction)] _StencilComp ("Stencil Comparison", Float) = 8
    }
    SubShader {
        Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
        Pass {
            Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend One OneMinusSrcAlpha
            ZWrite Off
            Cull Off
            Stencil {
                Comp Disabled
            }

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------
            // 【Uniform 变量声明】
            // _Color: 叠加在精灵上的着色(Tint)颜色
            // _MainTex: 精灵纹理
            // ----------------------------------------------------------
            sampler2D _MainTex;
            float4 _Color;

            // ----------------------------------------------------------
            // 【顶点输入结构体】
            // ----------------------------------------------------------
            struct appdata
            {
                float4 vertex : POSITION;
                float4 color : COLOR;
                float2 texcoord : TEXCOORD0;
            };

            // ----------------------------------------------------------
            // 【顶点到片元的传递结构体】
            // ----------------------------------------------------------
            struct v2f
            {
                float4 pos : SV_POSITION;
                float4 color : COLOR0;
                float2 uv : TEXCOORD0;
            };

            // ----------------------------------------------------------
            // 【辅助函数：像素对齐的四舍五入】
            // 为什么需要自己写 roundEven？
            // 因为原始GLSL代码手动实现了银行家舍入法（向最近偶数舍入），
            // 用于像素对齐时避免0.5边界上的跳动。
            // 例如：2.5 → 2，3.5 → 4（总是舍入到偶数）
            // ----------------------------------------------------------
            float roundEven(float x)
            {
                float y = floor(x + 0.5);
                return (y - x == 0.5) ? floor(0.5 * y) * 2.0 : y;
            }

            float2 roundEven2(float2 a)
            {
                return float2(roundEven(a.x), roundEven(a.y));
            }

            // ----------------------------------------------------------
            // 【顶点着色器】
            // 这个着色器比普通的精灵着色器多了一步：像素对齐(Pixel Snap)。
            //
            // 过程：
            // 1. 先做标准的 模型空间→裁剪空间 变换
            // 2. 将裁剪空间坐标转换为屏幕像素坐标
            // 3. 四舍五入到最近的整数像素
            // 4. 再转换回裁剪空间
            //
            // 为什么不用 UnityObjectToClipPos？
            // 因为我们需要在"中间步骤"插入像素对齐操作，
            // 所以必须手动做矩阵变换。
            // ----------------------------------------------------------
            v2f vert(appdata v)
            {
                v2f o;

                // 手动执行 ObjectToWorld * MatrixVP 矩阵变换
                float4 worldPos = mul(unity_ObjectToWorld, v.vertex);
                float4 clipPos = mul(UNITY_MATRIX_VP, worldPos);

                // 像素对齐：把裁剪空间XY转到屏幕像素坐标，四舍五入后再转回来
                float2 halfScreen = _ScreenParams.xy * 0.5;
                float2 screenPos = clipPos.xy / clipPos.w;  // NDC 坐标
                screenPos = screenPos * halfScreen;          // 转为像素坐标
                screenPos = roundEven2(screenPos);           // 对齐到整数像素
                screenPos = screenPos / halfScreen;          // 转回 NDC
                clipPos.xy = clipPos.w * screenPos;          // 转回裁剪空间

                o.pos = clipPos;

                // 顶点颜色与材质Tint颜色相乘
                o.color = v.color * _Color;
                o.uv = v.texcoord;
                return o;
            }

            // ----------------------------------------------------------
            // 【片元着色器】
            // 执行预乘Alpha(Premultiplied Alpha)输出。
            //
            // 为什么要预乘？
            // 因为混合模式是 Blend One OneMinusSrcAlpha，
            // 这要求输出的RGB已经乘以了Alpha值。
            // 公式：最终颜色 = srcColor * 1 + dstColor * (1 - srcAlpha)
            // 所以 srcColor 必须是 RGB * A 的形式。
            // ----------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target
            {
                fixed4 texColor = tex2D(_MainTex, i.uv);
                fixed4 tintedColor = texColor * i.color;

                // 预乘Alpha: RGB乘以Alpha，Alpha保持不变
                fixed4 result;
                result.rgb = tintedColor.a * tintedColor.rgb;
                result.a = tintedColor.a;
                return result;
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

uniform 	vec4 _ScreenParams;
uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
uniform 	mediump vec4 _Color;
attribute highp vec4 in_POSITION0;
attribute highp vec4 in_COLOR0;
attribute highp vec2 in_TEXCOORD0;
varying mediump vec4 vs_COLOR0;
varying highp vec2 vs_TEXCOORD0;
vec4 u_xlat0;
vec4 u_xlat1;
float unity_roundEven(float x) { float y = floor(x + 0.5); return (y - x == 0.5) ? floor(0.5*y) * 2.0 : y; }
vec2 unity_roundEven(vec2 a) { a.x = unity_roundEven(a.x); a.y = unity_roundEven(a.y); return a; }
vec3 unity_roundEven(vec3 a) { a.x = unity_roundEven(a.x); a.y = unity_roundEven(a.y); a.z = unity_roundEven(a.z); return a; }
vec4 unity_roundEven(vec4 a) { a.x = unity_roundEven(a.x); a.y = unity_roundEven(a.y); a.z = unity_roundEven(a.z); a.w = unity_roundEven(a.w); return a; }

void main()
{
    u_xlat0 = in_POSITION0.yyyy * hlslcc_mtx4x4unity_ObjectToWorld[1];
    u_xlat0 = hlslcc_mtx4x4unity_ObjectToWorld[0] * in_POSITION0.xxxx + u_xlat0;
    u_xlat0 = hlslcc_mtx4x4unity_ObjectToWorld[2] * in_POSITION0.zzzz + u_xlat0;
    u_xlat0 = u_xlat0 + hlslcc_mtx4x4unity_ObjectToWorld[3];
    u_xlat1 = u_xlat0.yyyy * hlslcc_mtx4x4unity_MatrixVP[1];
    u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[0] * u_xlat0.xxxx + u_xlat1;
    u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[2] * u_xlat0.zzzz + u_xlat1;
    u_xlat0 = hlslcc_mtx4x4unity_MatrixVP[3] * u_xlat0.wwww + u_xlat1;
    u_xlat0.xy = u_xlat0.xy / u_xlat0.ww;
    u_xlat1.xy = _ScreenParams.xy * vec2(0.5, 0.5);
    u_xlat0.xy = u_xlat0.xy * u_xlat1.xy;
    u_xlat0.xy = unity_roundEven(u_xlat0.xy);
    u_xlat0.xy = u_xlat0.xy / u_xlat1.xy;
    gl_Position.xy = u_xlat0.ww * u_xlat0.xy;
    gl_Position.zw = u_xlat0.zw;
    u_xlat0 = in_COLOR0 * _Color;
    vs_COLOR0 = u_xlat0;
    vs_TEXCOORD0.xy = in_TEXCOORD0.xy;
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
uniform lowp sampler2D _MainTex;
varying mediump vec4 vs_COLOR0;
varying highp vec2 vs_TEXCOORD0;
#define SV_Target0 gl_FragData[0]
mediump vec4 u_xlat16_0;
lowp vec4 u_xlat10_0;
void main()
{
    u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy);
    u_xlat16_0 = u_xlat10_0 * vs_COLOR0;
    SV_Target0.xyz = u_xlat16_0.www * u_xlat16_0.xyz;
    SV_Target0.w = u_xlat16_0.w;
    return;
}

#endif

ENDGLSL
*/
