// =============================================================================
// Royal/PinItemFakeLightShader
// =============================================================================
// 【着色器功能概述】
// 这是一个"假灯光"着色器，用于在不使用 Unity 实时灯光系统的情况下，
// 模拟一个方向光对物体的照明效果。
//
// 核心思路：
//   1. 把法线从模型空间变换到世界空间
//   2. 计算法线与自定义光照方向的点积（Lambert 漫反射模型）
//   3. 用 _Threshold 限制最暗处不会太黑（相当于环境光补偿）
//   4. 最终颜色 = 纹理 × 光照强度 × 灯光颜色 × 材质颜色
//
// 典型用途：地图上的 Pin（图钉/标记）道具，需要简单的光照效果
// 但不想走完整的 Unity 光照管线（性能考虑）。
// =============================================================================

Shader "Royal/PinItemFakeLightShader" {
    Properties {
        _MainTex ("Base (RGB)", 2D) = "white" {}
        _BumpMap ("Normal Map", 2D) = "bump" {}
        _Color ("Color", Vector) = (1,1,1,1)
        _DirectionalLightDir ("Directional Light Direction", Vector) = (0,1,0,0)
        _DirectionalLightColor ("Directional Light Color", Vector) = (1,1,1,1)
        _Intensity ("Light Intensity", Float) = 1
        _Threshold ("Light Threshold", Range(0, 1)) = 0.75
    }
    SubShader {
        Tags { "RenderType" = "Opaque" }
        LOD 100
        Pass {
            Tags { "RenderType" = "Opaque" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------------
            // 【Uniform 变量声明】
            // _Color：材质的基础颜色，与灯光颜色相乘得到最终光照色调
            // _DirectionalLightDir：自定义的光照方向（不是 Unity 内置灯光）
            // _DirectionalLightColor：自定义的灯光颜色
            // _Intensity：灯光强度乘数，控制整体明暗
            // _Threshold：最小光照值，保证暗面不会全黑
            // ----------------------------------------------------------------
            sampler2D _MainTex;
            float4 _MainTex_ST;
            float4 _Color;
            float3 _DirectionalLightDir;
            float4 _DirectionalLightColor;
            float _Intensity;
            float _Threshold;

            // ----------------------------------------------------------------
            // 【顶点输入结构体】
            //   - vertex：模型空间顶点位置
            //   - normal：模型空间法线（用于后续光照计算）
            //   - texcoord：纹理坐标
            // ----------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float2 texcoord : TEXCOORD0;
            };

            // ----------------------------------------------------------------
            // 【顶点输出结构体】
            //   - pos：裁剪空间位置
            //   - uv：经过 Tiling/Offset 变换的纹理坐标
            //   - normalOS：模型空间法线，直接传给片元着色器
            //     （注意：原始代码在片元着色器中才做空间变换，
            //      这样做虽然不常见，但数学上是等价的）
            // ----------------------------------------------------------------
            struct v2f {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 normalOS : TEXCOORD1;
            };

            // ----------------------------------------------------------------
            // 【顶点着色器】
            // 比较简单：MVP变换 + UV变换 + 传递法线
            // 注意：法线没有在这里变换到世界空间，而是在片元着色器中做。
            // ----------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.texcoord * _MainTex_ST.xy + _MainTex_ST.zw;
                o.normalOS = v.normal;
                return o;
            }

            // ----------------------------------------------------------------
            // 【片元着色器】
            // 光照计算步骤：
            //   1. 把法线从模型空间变换到世界空间
            //      原始代码用 unity_WorldToObject 的转置来做这个变换
            //      （法线变换需要用逆转置矩阵，而 WorldToObject 本身就是
            //       ObjectToWorld 的逆矩阵，所以取其转置就是正确的法线变换）
            //   2. 归一化法线（保证点积结果正确）
            //   3. 归一化光照方向（以防外部传入的不是单位向量）
            //   4. 计算 dot(法线, 光照方向)，即 Lambert 漫反射
            //   5. 用 max(dot, _Threshold) 限制最小值，模拟环境光
            //   6. 最终颜色 = 纹理 × (光照值 × 强度 × 灯光颜色 × 材质颜色)
            // ----------------------------------------------------------------
            float4 frag(v2f i) : SV_Target {
                // 法线从模型空间变换到世界空间
                // 原始代码：分别 dot 法线与 unity_WorldToObject 各行的 xyz
                // 这等价于乘以 unity_WorldToObject 的转置（即法线矩阵）
                float3 worldNormal;
                worldNormal.x = dot(i.normalOS, unity_WorldToObject[0].xyz);
                worldNormal.y = dot(i.normalOS, unity_WorldToObject[1].xyz);
                worldNormal.z = dot(i.normalOS, unity_WorldToObject[2].xyz);

                // 归一化世界空间法线
                float invLen = rsqrt(dot(worldNormal, worldNormal));
                worldNormal = invLen * worldNormal;

                // 归一化光照方向（防御性编程：即使外部传入的已经是单位向量）
                float3 lightDirNorm = normalize(_DirectionalLightDir);

                // Lambert 漫反射：法线与光照方向的点积
                float NdotL = dot(worldNormal, lightDirNorm);

                // 用 _Threshold 钳制最小值（保证暗面不会全黑）
                NdotL = max(NdotL, _Threshold);

                // 乘以光照强度
                float lightFactor = NdotL * _Intensity;

                // 灯光颜色 × 材质颜色
                float3 lightColor = _Color.xyz * _DirectionalLightColor.xyz;

                // 光照因子 × 颜色
                float3 lit = lightFactor * lightColor;

                // 采样主纹理
                float4 texColor = tex2D(_MainTex, i.uv);

                // 最终颜色 = 纹理 × 光照
                texColor.xyz = lit * texColor.xyz;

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
Shader "Royal/PinItemFakeLightShader" {
    Properties {
        _MainTex ("Base (RGB)", 2D) = "white" {}
        _BumpMap ("Normal Map", 2D) = "bump" {}
        _Color ("Color", Vector) = (1,1,1,1)
        _DirectionalLightDir ("Directional Light Direction", Vector) = (0,1,0,0)
        _DirectionalLightColor ("Directional Light Color", Vector) = (1,1,1,1)
        _Intensity ("Light Intensity", Float) = 1
        _Threshold ("Light Threshold", Range(0, 1)) = 0.75
    }
    SubShader {
        Tags { "RenderType" = "Opaque" }
        LOD 100
        Pass {
            Tags { "RenderType" = "Opaque" }
            GLSLPROGRAM
            #ifdef VERTEX
            #version 100

            uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
            uniform 	mediump vec4 _MainTex_ST;
            attribute highp vec4 in_POSITION0;
            attribute highp vec3 in_NORMAL0;
            attribute highp vec2 in_TEXCOORD0;
            varying highp vec2 vs_TEXCOORD0;
            varying highp vec3 vs_TEXCOORD1;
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
                vs_TEXCOORD0.xy = in_TEXCOORD0.xy * _MainTex_ST.xy + _MainTex_ST.zw;
                vs_TEXCOORD1.xyz = in_NORMAL0.xyz;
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
            uniform 	vec4 hlslcc_mtx4x4unity_WorldToObject[4];
            uniform 	mediump vec4 _Color;
            uniform 	mediump vec3 _DirectionalLightDir;
            uniform 	mediump vec4 _DirectionalLightColor;
            uniform 	float _Intensity;
            uniform 	float _Threshold;
            uniform lowp sampler2D _MainTex;
            varying highp vec2 vs_TEXCOORD0;
            varying highp vec3 vs_TEXCOORD1;
            #define SV_Target0 gl_FragData[0]
            vec3 u_xlat0;
            mediump vec3 u_xlat16_1;
            lowp vec4 u_xlat10_1;
            float u_xlat6;
            void main()
            {
                u_xlat0.x = dot(vs_TEXCOORD1.xyz, hlslcc_mtx4x4unity_WorldToObject[0].xyz);
                u_xlat0.y = dot(vs_TEXCOORD1.xyz, hlslcc_mtx4x4unity_WorldToObject[1].xyz);
                u_xlat0.z = dot(vs_TEXCOORD1.xyz, hlslcc_mtx4x4unity_WorldToObject[2].xyz);
                u_xlat6 = dot(u_xlat0.xyz, u_xlat0.xyz);
                u_xlat6 = inversesqrt(u_xlat6);
                u_xlat0.xyz = vec3(u_xlat6) * u_xlat0.xyz;
                u_xlat16_1.x = dot(_DirectionalLightDir.xyz, _DirectionalLightDir.xyz);
                u_xlat16_1.x = inversesqrt(u_xlat16_1.x);
                u_xlat16_1.xyz = u_xlat16_1.xxx * _DirectionalLightDir.xyz;
                u_xlat0.x = dot(u_xlat0.xyz, u_xlat16_1.xyz);
                u_xlat0.x = max(u_xlat0.x, _Threshold);
                u_xlat0.x = u_xlat0.x * _Intensity;
                u_xlat16_1.xyz = _Color.xyz * _DirectionalLightColor.xyz;
                u_xlat0.xyz = u_xlat0.xxx * u_xlat16_1.xyz;
                u_xlat10_1 = texture2D(_MainTex, vs_TEXCOORD0.xy);
                u_xlat10_1.xyz = u_xlat0.xyz * u_xlat10_1.xyz;
                SV_Target0 = u_xlat10_1;
                return;
            }

            #endif

            ENDGLSL
        }
    }
}
*/
