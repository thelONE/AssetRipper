// ============================================================================
// Royal/PinRenderShadowShader - Cg/HLSL 转换版
// ============================================================================
// 【着色器用途】
// 这是一个"图钉阴影渲染"着色器。它用于在UI或2D游戏中，为图钉（Pin）元素
// 渲染一个半透明的黑色阴影。原理很简单：采样主纹理的透明度(alpha)，
// 然后输出一个颜色为纯黑、透明度为原始alpha的25%的像素。
// 这样就能在图钉下方产生淡淡的阴影效果。
//
// 【为什么需要这个着色器？】
// 普通的阴影效果可能需要额外的渲染Pass或后处理，但这个着色器用一个
// 简单的Pass就搞定了——只用alpha通道来控制阴影浓度，非常高效。
// ============================================================================

Shader "Royal/PinRenderShadowShader" {
    Properties {
        _MainTex ("Texture", 2D) = "white" {}
        _Resolution ("Resolution", Vector) = (512,512,0,0)
        _Offset ("Shadow Offset", Vector) = (5,5,0,0)
    }
    SubShader {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" }
        LOD 100
        Pass {
            Tags { "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend One OneMinusSrcAlpha
            ZWrite Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------
            // 【纹理声明】
            // _MainTex: 图钉的主纹理，我们只需要它的alpha通道来确定阴影形状
            // ----------------------------------------------------------
            sampler2D _MainTex;

            // ----------------------------------------------------------
            // 【顶点输入结构体 - appdata】
            // 这是从模型网格传入顶点着色器的数据。
            // vertex: 顶点在模型空间中的位置
            // texcoord: UV坐标，用于后续采样纹理
            // ----------------------------------------------------------
            struct appdata
            {
                float4 vertex : POSITION;
                float2 texcoord : TEXCOORD0;
            };

            // ----------------------------------------------------------
            // 【顶点输出结构体 - v2f】
            // 顶点着色器处理后传给片元着色器的数据。
            // pos: 裁剪空间中的位置（GPU用它来决定像素在屏幕上的位置）
            // uv: 传递过来的UV坐标
            // ----------------------------------------------------------
            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
            };

            // ----------------------------------------------------------
            // 【顶点着色器】
            // 职责：把顶点从模型空间变换到裁剪空间，并传递UV坐标。
            // 这里用 UnityObjectToClipPos 代替了原始GLSL中手动的
            // ObjectToWorld + MatrixVP 矩阵乘法，功能完全等价但更简洁。
            // ----------------------------------------------------------
            v2f vert(appdata v)
            {
                v2f o;
                o.uv = v.texcoord;
                o.pos = UnityObjectToClipPos(v.vertex);
                return o;
            }

            // ----------------------------------------------------------
            // 【片元着色器】
            // 职责：为每个像素计算最终颜色。
            // 逻辑很简单：
            //   1. 采样主纹理的alpha值（.w 就是 .a）
            //   2. 输出颜色 = 纯黑色(0,0,0)，alpha = 原始alpha * 0.25
            // 这就产生了一个25%浓度的黑色半透明阴影。
            // ----------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target
            {
                float mainAlpha = tex2D(_MainTex, i.uv).a;
                float shadowAlpha = mainAlpha * 0.25;
                return fixed4(0.0, 0.0, 0.0, shadowAlpha);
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
uniform lowp sampler2D _MainTex;
varying highp vec2 vs_TEXCOORD0;
#define SV_Target0 gl_FragData[0]
lowp float u_xlat10_0;
void main()
{
    u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy).w;
    SV_Target0.w = u_xlat10_0 * 0.25;
    SV_Target0.xyz = vec3(0.0, 0.0, 0.0);
    return;
}

#endif

ENDGLSL
*/
