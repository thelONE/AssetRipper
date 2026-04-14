// =============================================================================
// Royal/PinItemFakeLightShaderAlt
// =============================================================================
// 【着色器功能概述】
// 这是 PinItemFakeLightShader 的"替代版本"（Alt = Alternative）。
// 和原版的区别在于片元着色器的光照计算方式：
//
//   原版：finalColor = texture × (NdotL × intensity × lightColor × materialColor)
//   Alt版：finalColor.rgb = lightColor × NdotL × intensity + materialColor
//          finalColor.a   = texture.a（只取纹理的Alpha通道）
//
// 也就是说：
//   - Alt版把灯光颜色和材质颜色做"加法"混合而不是"乘法"混合
//   - Alt版在法线变换后额外乘了 0.3 的衰减系数
//   - Alt版只用纹理的Alpha通道，RGB完全由光照计算决定
//
// 典型用途：某些 Pin 道具需要更"平坦"的光照效果，
// 或者颜色主要由材质属性而非纹理决定的情况。
// =============================================================================

Shader "Royal/PinItemFakeLightShaderAlt" {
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
            // 和原版 PinItemFakeLightShader 完全一样的参数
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
            // ----------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float2 texcoord : TEXCOORD0;
            };

            // ----------------------------------------------------------------
            // 【顶点输出结构体】
            // 和原版完全一样：传递UV和模型空间法线
            // ----------------------------------------------------------------
            struct v2f {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 normalOS : TEXCOORD1;
            };

            // ----------------------------------------------------------------
            // 【顶点着色器】
            // 与原版相同：MVP变换 + UV变换 + 传递法线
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
            // 与原版的关键区别：
            //   1. 法线变换后额外乘以 0.3（衰减法线影响，让光照更平坦）
            //   2. 灯光颜色 × 光照因子 + 材质颜色（加法混合，不是乘法）
            //   3. 只取纹理的 Alpha 通道，RGB 完全由光照决定
            // ----------------------------------------------------------------
            float4 frag(v2f i) : SV_Target {
                // 法线从模型空间变换到世界空间（与原版相同的方法）
                float3 worldNormal;
                worldNormal.x = dot(i.normalOS, unity_WorldToObject[0].xyz);
                worldNormal.y = dot(i.normalOS, unity_WorldToObject[1].xyz);
                worldNormal.z = dot(i.normalOS, unity_WorldToObject[2].xyz);

                // 归一化世界空间法线
                float invLen = rsqrt(dot(worldNormal, worldNormal));
                worldNormal = invLen * worldNormal;

                // 【Alt版特有】法线乘以 0.3 衰减系数
                // 这会让光照变化更平缓，明暗过渡更柔和
                worldNormal = worldNormal * 0.3;

                // 归一化光照方向
                float3 lightDirNorm = normalize(_DirectionalLightDir);

                // Lambert 漫反射
                float NdotL = dot(worldNormal, lightDirNorm);

                // 用 _Threshold 钳制最小值
                NdotL = max(NdotL, _Threshold);

                // 乘以光照强度
                float lightFactor = NdotL * _Intensity;

                // 【Alt版特有】加法混合：灯光贡献 + 材质基础颜色
                // 原版是：(灯光颜色 × 材质颜色) × 光照因子 × 纹理
                // Alt版是：灯光颜色 × 光照因子 + 材质颜色
                float4 finalColor;
                finalColor.xyz = _DirectionalLightColor.xyz * lightFactor + _Color.xyz;

                // 【Alt版特有】只取纹理的 Alpha 通道
                finalColor.w = tex2D(_MainTex, i.uv).w;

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
Shader "Royal/PinItemFakeLightShaderAlt" {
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
            lowp vec4 u_xlat10_0;
            mediump vec3 u_xlat16_1;
            float u_xlat6;
            void main()
            {
                u_xlat0.x = dot(vs_TEXCOORD1.xyz, hlslcc_mtx4x4unity_WorldToObject[0].xyz);
                u_xlat0.y = dot(vs_TEXCOORD1.xyz, hlslcc_mtx4x4unity_WorldToObject[1].xyz);
                u_xlat0.z = dot(vs_TEXCOORD1.xyz, hlslcc_mtx4x4unity_WorldToObject[2].xyz);
                u_xlat6 = dot(u_xlat0.xyz, u_xlat0.xyz);
                u_xlat6 = inversesqrt(u_xlat6);
                u_xlat0.xyz = vec3(u_xlat6) * u_xlat0.xyz;
                u_xlat0.xyz = u_xlat0.xyz * vec3(0.300000012, 0.300000012, 0.300000012);
                u_xlat16_1.x = dot(_DirectionalLightDir.xyz, _DirectionalLightDir.xyz);
                u_xlat16_1.x = inversesqrt(u_xlat16_1.x);
                u_xlat16_1.xyz = u_xlat16_1.xxx * _DirectionalLightDir.xyz;
                u_xlat0.x = dot(u_xlat0.xyz, u_xlat16_1.xyz);
                u_xlat0.x = max(u_xlat0.x, _Threshold);
                u_xlat0.x = u_xlat0.x * _Intensity;
                u_xlat10_0.xyz = _DirectionalLightColor.xyz * u_xlat0.xxx + _Color.xyz;
                u_xlat10_0.w = texture2D(_MainTex, vs_TEXCOORD0.xy).w;
                SV_Target0 = u_xlat10_0;
                return;
            }

            #endif

            ENDGLSL
        }
    }
}
*/
