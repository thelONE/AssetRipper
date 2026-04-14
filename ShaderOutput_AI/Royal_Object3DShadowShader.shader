// ============================================================================
// Royal/Object3DShadowShader - Cg/HLSL 版本
// ============================================================================
// 整体说明：
// 这是一个 3D 物体阴影着色器，使用了 Stencil Buffer（模板缓冲区）技术。
// 它有两个 Pass（渲染通道）：
//
// Pass 1 - 绘制阴影：
//   采样精灵纹理，乘以颜色属性输出。同时在模板缓冲区标记已绘制区域。
//   Stencil 设置：只在模板值不等于 128 的区域绘制，绘制后写入 128。
//   这样确保同一个像素不会被重复绘制（避免半透明叠加变深）。
//
// Pass 2 - 清除模板：
//   输出全透明颜色（0,0,0,0），仅用于把模板值重置为 0。
//   这样其他物体可以正常使用模板缓冲区。
//
// 想象一下：你在纸上画阴影，第一遍画阴影并做标记，第二遍把标记擦掉。
// 这个技巧常用于防止多个半透明阴影叠加时颜色变得过深。
// ============================================================================

Shader "Royal/Object3DShadowShader" {
    Properties {
        _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Color", Vector) = (1,1,1,1)
    }
    SubShader {
        Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }

        // ====================================================================
        // Pass 1：绘制阴影
        // Stencil 条件：模板值 != 128 时才绘制，绘制后写入 128
        // 作用：防止同一像素被多次绘制导致颜色过深
        // ====================================================================
        Pass {
            Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Stencil {
                Ref 128
                ReadMask 128
                WriteMask 128
                Comp NotEqual
                Pass Replace
            }

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------------
            // 属性声明
            // ----------------------------------------------------------------
            sampler2D _MainTex;    // 精灵纹理（阴影的形状来源）
            float4 _Color;         // 颜色修正（通常用于调整阴影的颜色和透明度）

            // ----------------------------------------------------------------
            // 结构体定义
            // ----------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;     // 顶点位置
                float4 color : COLOR0;         // 顶点颜色
                float2 uv : TEXCOORD0;        // 纹理坐标
            };

            struct v2f {
                float4 pos : SV_POSITION;     // 裁剪空间位置
                float2 uv : TEXCOORD0;        // 纹理坐标
                float4 color : COLOR0;         // 顶点颜色（传递给片元着色器，虽然这里没用到）
            };

            // ----------------------------------------------------------------
            // 顶点着色器
            // ----------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                o.uv = v.uv;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.color = v.color;
                return o;
            }

            // ----------------------------------------------------------------
            // 片元着色器：采样纹理并乘以颜色
            // 非常简单——纹理颜色 * _Color = 最终阴影颜色
            // ----------------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target {
                fixed4 texColor = tex2D(_MainTex, i.uv);
                return texColor * _Color;
            }
            ENDCG
        }

        // ====================================================================
        // Pass 2：清除模板缓冲区
        // Stencil 条件：模板值 == 128 时执行，执行后写入 0
        // 输出全透明（不画任何东西），仅仅是为了重置模板值
        // ====================================================================
        Pass {
            Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Stencil {
                Ref 128
                ReadMask 128
                WriteMask 128
                Comp Equal
                Pass Zero
            }

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------------
            // 结构体定义
            // ----------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;
                float4 color : COLOR0;
                float2 uv : TEXCOORD0;
            };

            struct v2f {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float4 color : COLOR0;
            };

            // ----------------------------------------------------------------
            // 顶点着色器
            // ----------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                o.uv = v.uv;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.color = v.color;
                return o;
            }

            // ----------------------------------------------------------------
            // 片元着色器：输出全透明
            // 这个 Pass 的唯一目的是让 Stencil 操作执行（把 128 清零）
            // 输出 (0,0,0,0) 因为使用了 SrcAlpha 混合模式，所以不会影响画面
            // ----------------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target {
                return fixed4(0.0, 0.0, 0.0, 0.0);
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
uniform 	mediump vec4 _Color;
uniform lowp sampler2D _MainTex;
varying highp vec2 vs_TEXCOORD0;
#define SV_Target0 gl_FragData[0]
lowp vec4 u_xlat10_0;
void main()
{
    u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy);
    SV_Target0 = u_xlat10_0 * _Color;
    return;
}

#endif

ENDGLSL

--- Pass 2 ---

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
#define SV_Target0 gl_FragData[0]
void main()
{
    SV_Target0 = vec4(0.0, 0.0, 0.0, 0.0);
    return;
}

#endif

ENDGLSL
*/
