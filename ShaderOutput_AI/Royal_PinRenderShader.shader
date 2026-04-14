// =============================================================================
// Royal/PinRenderShader
// =============================================================================
// 【着色器功能概述】
// 这是一个图像模糊（Box Blur）着色器，用于对 Pin（图钉/标记）的渲染
// 纹理做后处理模糊。
//
// 核心算法：
//   以当前像素为中心，在 [-_Depth, +_Depth] 的正方形区域内
//   对所有邻近像素进行采样，然后取平均值。这就是经典的"盒式模糊"。
//   模糊半径由 _Depth 控制，采样步长由 _Resolution 决定。
//
// 注意：这是一个 O(n^2) 的暴力模糊，_Depth 越大性能越差。
// 但对于小尺寸的 Pin 渲染纹理来说，通常足够用了。
//
// 混合模式 Blend One OneMinusSrcAlpha 表示预乘Alpha混合，
// 适用于半透明叠加。
// =============================================================================

Shader "Royal/PinRenderShader" {
    Properties {
        _MainTex ("Texture", 2D) = "white" {}
        _Resolution ("Resolution", Vector) = (512,512,0,0)
        _Depth ("Depth", Float) = 2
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
            // _MainTex：需要被模糊处理的输入纹理
            // _Resolution：纹理分辨率（xy分量），用来计算采样步长
            // _Depth：模糊半径（整数），值越大模糊越强但越耗性能
            // ----------------------------------------------------------------
            sampler2D _MainTex;
            float2 _Resolution;
            int _Depth;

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
            // 非常简单：MVP变换 + 直接传递UV（不做 Tiling/Offset 变换）
            // 因为这是后处理着色器，UV通常已经是0~1范围
            // ----------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                o.uv = v.texcoord;
                o.pos = UnityObjectToClipPos(v.vertex);
                return o;
            }

            // ----------------------------------------------------------------
            // 【片元着色器】
            // 盒式模糊算法：
            //   1. 计算每个像素的采样步长 = 0.2 / 分辨率
            //      （0.2 是一个经验系数，控制模糊的"扩散程度"）
            //   2. 双重循环遍历 [-_Depth, +_Depth] 的正方形区域
            //   3. 累加所有采样点的 RGB 颜色，同时记录采样次数
            //   4. 最终 RGB = 累加颜色 / 采样次数（取平均）
            //   5. Alpha 通道直接从原始像素采样（不参与模糊）
            // ----------------------------------------------------------------
            float4 frag(v2f i) : SV_Target {
                // 计算采样步长：0.2 / 分辨率
                // 这意味着相邻采样点之间间隔 0.2 个像素
                float2 texelSize = float2(0.2, 0.2) / _Resolution.xy;

                // 负的深度值，用于循环起始
                int negDepth = 0 - _Depth;

                // 累加器：存储所有采样点颜色之和
                float3 colorSum = float3(0.0, 0.0, 0.0);

                // 采样计数器
                int sampleCount = 0;

                // 双重循环：遍历以当前像素为中心的正方形区域
                // 外层循环：x方向 [-_Depth, +_Depth]
                for (int x = negDepth; x <= _Depth; x++)
                {
                    // 内层循环：y方向 [-_Depth, +_Depth]
                    for (int y = negDepth; y <= _Depth; y++)
                    {
                        // 计算偏移后的UV坐标
                        float2 offset = float2(x, y) * texelSize;
                        float2 sampleUV = i.uv + offset;

                        // 采样并累加
                        float3 sampleColor = tex2D(_MainTex, sampleUV).xyz;
                        colorSum += sampleColor;

                        // 计数+1
                        sampleCount++;
                    }
                }

                // 取平均值：累加颜色 / 采样次数
                float4 result;
                result.xyz = colorSum / (float)sampleCount;

                // Alpha 通道直接从原始像素采样（不参与模糊）
                result.w = tex2D(_MainTex, i.uv).w;

                return result;
            }

            ENDCG
        }
    }
}

// =============================================================================
// 【原始 GLSL 代码】（由 AssetRipper 反编译导出，保留作参考）
// =============================================================================
/*
Shader "Royal/PinRenderShader" {
    Properties {
        _MainTex ("Texture", 2D) = "white" {}
        _Resolution ("Resolution", Vector) = (512,512,0,0)
        _Depth ("Depth", Float) = 2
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
            uniform 	vec2 _Resolution;
            uniform 	int _Depth;
            uniform lowp sampler2D _MainTex;
            varying highp vec2 vs_TEXCOORD0;
            #define SV_Target0 gl_FragData[0]
            vec2 u_xlat0;
            lowp float u_xlat10_0;
            mediump vec3 u_xlat16_1;
            int u_xlati2;
            vec2 u_xlat3;
            vec3 u_xlat4;
            mediump vec3 u_xlat16_4;
            vec2 u_xlat5;
            lowp vec3 u_xlat10_5;
            bool u_xlatb5;
            bool u_xlatb8;
            int u_xlati12;
            ivec2 u_xlati15;
            int u_xlati18;
            void main()
            {
                u_xlat0.xy = vec2(0.200000003, 0.200000003) / _Resolution.xy;
                u_xlati12 = 0 - _Depth;
                u_xlat16_1.x = float(0.0);
                u_xlat16_1.y = float(0.0);
                u_xlat16_1.z = float(0.0);
                u_xlati18 = 0;
                for(int u_xlati_loop_1 = u_xlati12 ; _Depth>=u_xlati_loop_1 ; u_xlati_loop_1++)
                {
                    u_xlat3.x = float(u_xlati_loop_1);
                    u_xlat16_4.xyz = u_xlat16_1.xyz;
                    u_xlati15.x = u_xlati18;
                    u_xlati15.y = u_xlati12;
                    for(int u_xlati_while_true_0 = 0 ; u_xlati_while_true_0 < 0x7FFF ; u_xlati_while_true_0++){
                        u_xlatb5 = _Depth<u_xlati15.y;
                        if(u_xlatb5){break;}
                        u_xlat3.y = float(u_xlati15.y);
                        u_xlat5.xy = u_xlat3.xy * u_xlat0.xy + vs_TEXCOORD0.xy;
                        u_xlat10_5.xyz = texture2D(_MainTex, u_xlat5.xy).xyz;
                        u_xlat4.xyz = u_xlat16_4.xyz + u_xlat10_5.xyz;
                        u_xlati15.xy = u_xlati15.xy + ivec2(1, 1);
                        u_xlat16_4.xyz = u_xlat4.xyz;
                    }
                    u_xlat16_1.xyz = u_xlat16_4.xyz;
                    u_xlati18 = u_xlati15.x;
                }
                u_xlat16_4.x = float(u_xlati18);
                SV_Target0.xyz = u_xlat16_1.xyz / u_xlat16_4.xxx;
                u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy).w;
                SV_Target0.w = u_xlat10_0;
                return;
            }

            #endif

            ENDGLSL
        }
    }
}
*/
