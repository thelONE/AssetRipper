// =============================================================================
// Royal/ParticleTextureBlend
// =============================================================================
// 【着色器功能概述】
// 这是一个粒子系统专用的纹理混合着色器。
// 它在两组UV坐标之间对同一张纹理进行采样，然后根据一个混合因子
// (TEXCOORD1) 在两次采样结果之间做线性插值，最终乘以顶点颜色
// 和 _TintColor 来输出最终颜色。
//
// 典型用途：粒子特效中实现纹理帧动画（texture sheet animation）的
// 平滑过渡，而不是生硬地跳帧。
// =============================================================================

Shader "Royal/ParticleTextureBlend" {
    Properties {
        _TintColor ("Tint Color", Vector) = (0.5,0.5,0.5,0.5)
        _MainTex ("Particle Texture", 2D) = "white" {}
    }
    SubShader {
        Tags { "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
        Pass {
            Tags { "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Off
            ColorMask RGB
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------------
            // 【Uniform 变量声明】
            // _TintColor：外部设置的粒子整体着色，用来统一调整粒子颜色。
            // _MainTex / _MainTex_ST：粒子所用的纹理及其缩放偏移参数。
            // ----------------------------------------------------------------
            float4 _TintColor;
            sampler2D _MainTex;
            float4 _MainTex_ST;

            // ----------------------------------------------------------------
            // 【顶点输入结构体】
            // 从网格/粒子系统接收原始顶点数据：
            //   - vertex：顶点位置
            //   - color：粒子顶点颜色（每个粒子可以有不同颜色）
            //   - texcoord0：纹理坐标（用于当前帧和下一帧两组UV）
            //   - blendFactor：两帧之间的混合系数（0~1）
            // ----------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;
                float4 color : COLOR;
                float4 texcoord0 : TEXCOORD0;
                float blendFactor : TEXCOORD1;
            };

            // ----------------------------------------------------------------
            // 【顶点输出 / 片元输入结构体】
            // 顶点着色器计算后传给片元着色器的数据：
            //   - pos：裁剪空间坐标（GPU用来做光栅化）
            //   - color：经过 _TintColor 调制后的顶点颜色
            //   - uv0 / uv1：两组纹理坐标（分别对应当前帧和下一帧）
            //   - blendFactor：插值系数，控制两帧之间的混合比例
            // ----------------------------------------------------------------
            struct v2f {
                float4 pos : SV_POSITION;
                float4 color : COLOR0;
                float2 uv0 : TEXCOORD0;
                float2 uv1 : TEXCOORD1;
                float blendFactor : TEXCOORD2;
            };

            // ----------------------------------------------------------------
            // 【顶点着色器】
            // 作用：
            //   1. 把顶点从模型空间变换到裁剪空间（MVP变换）
            //   2. 用 _TintColor 乘以顶点颜色，预先计算好传给片元着色器
            //   3. 对输入UV应用 _MainTex_ST 的缩放(xy)和偏移(zw)，
            //      生成两组UV坐标（当前帧uv0 和 下一帧uv1）
            //   4. 直接传递混合因子 blendFactor
            // ----------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;

                // MVP 变换：模型空间 → 裁剪空间
                // 原始 GLSL 手动用矩阵行向量做乘法，这里直接用 Unity 内置函数
                o.pos = UnityObjectToClipPos(v.vertex);

                // 顶点颜色 * 着色颜色（预计算，减少片元着色器工作量）
                o.color = v.color * _TintColor;

                // 应用纹理的 Tiling 和 Offset，生成两组UV
                // 原始代码：in_TEXCOORD0 * _MainTex_ST.xyxy + _MainTex_ST.zwzw
                // 这实际上是对 texcoord0.xy 和 texcoord0.zw 分别做同样的变换
                float4 transformedUV = v.texcoord0 * _MainTex_ST.xyxy + _MainTex_ST.zwzw;
                o.uv0 = transformedUV.xy;
                o.uv1 = transformedUV.zw;

                // 混合因子直接传递
                o.blendFactor = v.blendFactor;

                return o;
            }

            // ----------------------------------------------------------------
            // 【片元着色器】
            // 作用：
            //   1. 分别用两组UV采样同一张纹理（当前帧和下一帧）
            //   2. 根据 blendFactor 在两次采样结果间做线性插值
            //   3. 乘以顶点颜色（已包含 _TintColor）× 2
            //      乘2是因为 _TintColor 默认值是 0.5，乘2后等效于原色
            //      这是 Unity 粒子着色器的常见做法，让用户可以"加亮"粒子
            // ----------------------------------------------------------------
            float4 frag(v2f i) : SV_Target {
                // 采样下一帧纹理
                float4 texNext = tex2D(_MainTex, i.uv1);
                // 采样当前帧纹理
                float4 texCurrent = tex2D(_MainTex, i.uv0);

                // 在当前帧和下一帧之间线性插值
                // 原始代码：texNext + (-texCurrent) 然后 blendFactor * 差值 + texCurrent
                // 数学上等价于 lerp(texCurrent, texNext, blendFactor)
                float4 blendedTex = lerp(texCurrent, texNext, i.blendFactor);

                // 顶点颜色 × 2（加亮技巧），然后与混合纹理相乘
                float4 doubledColor = i.color + i.color;
                float4 finalColor = blendedTex * doubledColor;

                return finalColor;
            }

            ENDCG
        }
    }
}

// =============================================================================
// 【原始 GLSL 代码】（由 AssetRipper 反编译导出，保留作参考）
// =============================================================================
/*
Shader "Royal/ParticleTextureBlend" {
    Properties {
        _TintColor ("Tint Color", Vector) = (0.5,0.5,0.5,0.5)
        _MainTex ("Particle Texture", 2D) = "white" {}
    }
    SubShader {
        Tags { "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
        Pass {
            Tags { "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Off
            ColorMask RGB
            GLSLPROGRAM
            #ifdef VERTEX
            #version 100

            uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
            uniform 	mediump vec4 _TintColor;
            uniform 	vec4 _MainTex_ST;
            attribute highp vec4 in_POSITION0;
            attribute mediump vec4 in_COLOR0;
            attribute highp vec4 in_TEXCOORD0;
            attribute highp float in_TEXCOORD1;
            varying mediump vec4 vs_COLOR0;
            varying highp vec2 vs_TEXCOORD0;
            highp  vec4 phase0_Output0_2;
            varying highp vec2 vs_TEXCOORD1;
            varying mediump float vs_TEXCOORD2;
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
                vs_COLOR0 = in_COLOR0 * _TintColor;
                phase0_Output0_2 = in_TEXCOORD0 * _MainTex_ST.xyxy + _MainTex_ST.zwzw;
                vs_TEXCOORD2 = in_TEXCOORD1;
            vs_TEXCOORD0 = phase0_Output0_2.xy;
            vs_TEXCOORD1 = phase0_Output0_2.zw;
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
            varying highp vec2 vs_TEXCOORD1;
            varying mediump float vs_TEXCOORD2;
            #define SV_Target0 gl_FragData[0]
            vec4 u_xlat0;
            mediump vec4 u_xlat16_0;
            lowp vec4 u_xlat10_0;
            vec4 u_xlat1;
            lowp vec4 u_xlat10_1;
            void main()
            {
                u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD1.xy);
                u_xlat10_1 = texture2D(_MainTex, vs_TEXCOORD0.xy);
                u_xlat16_0 = u_xlat10_0 + (-u_xlat10_1);
                u_xlat16_0 = vec4(vs_TEXCOORD2) * u_xlat16_0 + u_xlat10_1;
                u_xlat1 = vs_COLOR0 + vs_COLOR0;
                u_xlat0 = u_xlat16_0 * u_xlat1;
                SV_Target0 = u_xlat0;
                return;
            }

            #endif

            ENDGLSL
        }
    }
}
*/
