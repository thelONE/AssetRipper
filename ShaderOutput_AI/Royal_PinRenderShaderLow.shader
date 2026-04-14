// =============================================================================
// Royal/PinRenderShaderLow
// =============================================================================
// 【着色器功能概述】
// 这是 PinRenderShader 的低配版本（Low = 低质量/低性能开销）。
// 与完整版的区别：完整版做了盒式模糊后处理，而低配版完全不做模糊，
// 只是简单地采样纹理并直接输出。
//
// 这是所有着色器中最简单的一个——一个标准的"直通"(passthrough)着色器。
// 适合低端设备或者不需要模糊效果的场景。
//
// 混合模式与完整版一致（Blend One OneMinusSrcAlpha，预乘Alpha），
// 保证在切换高低画质时视觉效果的一致性。
// =============================================================================

Shader "Royal/PinRenderShaderLow" {
    Properties {
        _MainTex ("Texture", 2D) = "white" {}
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

            // ----------------------------------------------------------------
            // 【Uniform 变量声明】
            // 只有一个纹理和它的 Tiling/Offset 参数，非常简洁
            // ----------------------------------------------------------------
            sampler2D _MainTex;
            float4 _MainTex_ST;

            // ----------------------------------------------------------------
            // 【顶点输入结构体】
            // ----------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;
                float2 texcoord : TEXCOORD0;
            };

            // ----------------------------------------------------------------
            // 【顶点输出结构体】
            // ----------------------------------------------------------------
            struct v2f {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
            };

            // ----------------------------------------------------------------
            // 【顶点着色器】
            // MVP变换 + UV的 Tiling/Offset 变换
            // ----------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                o.uv = v.texcoord * _MainTex_ST.xy + _MainTex_ST.zw;
                o.pos = UnityObjectToClipPos(v.vertex);
                return o;
            }

            // ----------------------------------------------------------------
            // 【片元着色器】
            // 最简单的片元着色器：采样纹理，直接输出。
            // 没有任何光照、模糊或其他后处理。
            // 这就是所谓的"直通着色器"(passthrough shader)。
            // ----------------------------------------------------------------
            float4 frag(v2f i) : SV_Target {
                float4 texColor = tex2D(_MainTex, i.uv);
                return texColor;
            }

            ENDCG
        }
    }
}

// =============================================================================
// 【原始 GLSL 代码】（由 AssetRipper 反编译导出，保留作参考）
// =============================================================================
/*
Shader "Royal/PinRenderShaderLow" {
    Properties {
        _MainTex ("Texture", 2D) = "white" {}
    }
    SubShader {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" }
        LOD 100
        Pass {
            Tags { "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend One OneMinusSrcAlpha
            ZWrite Off
            GLSLPROGRAM
            #ifdef VERTEX
            #version 100

            uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
            uniform 	vec4 _MainTex_ST;
            attribute highp vec4 in_POSITION0;
            attribute highp vec2 in_TEXCOORD0;
            varying highp vec2 vs_TEXCOORD0;
            vec4 u_xlat0;
            vec4 u_xlat1;
            void main()
            {
                vs_TEXCOORD0.xy = in_TEXCOORD0.xy * _MainTex_ST.xy + _MainTex_ST.zw;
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
            lowp vec4 u_xlat10_0;
            void main()
            {
                u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy);
                SV_Target0 = u_xlat10_0;
                return;
            }

            #endif

            ENDGLSL
        }
    }
}
*/
