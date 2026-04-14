// ============================================================================
// WaterCaustics/Caustics
// ============================================================================
//
// [水面焦散（Caustics）效果着色器]
//
// 这不是 Shader Graph 生成的着色器，而是一个手写的水面焦散效果。
// 焦散是光线穿过水面时因折射产生的波纹状光斑，常见于泳池底部。
//
// 功能说明：
// - 通过多层纹理采样 + 扰动纹理（_DistTex）模拟水面的焦散光斑
// - 使用 _WaveSpd 和 _Dspd 控制波浪速度和扰动速度
// - _WaveDirection 控制波浪传播方向（可正可反）
// - 支持自定义时间 (_CustomTime + _UseCustomTime)，用于暂停或控制动画
// - _tileNum 控制 Cookie 纹理（_ShadowTex）的平铺密度
// - _Color 和顶点颜色 (in_COLOR0) 共同控制整体色调
// - 使用 Blend One One（加法混合），让焦散叠加在场景上产生明亮的光斑效果
//
// 注意：这个着色器只有一个 Pass（无 ShadowCaster），因为焦散效果
// 通常作为叠加层渲染，不需要投射阴影。
// ============================================================================

Shader "WaterCaustics/Caustics" {
    Properties {
        _MainTex ("Main Texture", 2D) = "" {}
        _Color ("Tint", Vector) = (1,1,1,1)
        _ShadowTex ("Cookie", 2D) = "" {}
        _DistTex ("Distort Texture", 2D) = "" {}
        _tileNum ("Tile Num", Float) = 10
        _WaveSpd ("Wave Speed", Range(0, 1)) = 0.15
        _Dspd ("dsp", Range(0, 1)) = 1
        _CustomTime ("Custom Time", Range(0, 1)) = 0
        _UseCustomTime ("Use CustomTime", Float) = 0
        _WaveDirection ("Wave Direction", Float) = 1
    }
    SubShader {
        Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }

        // ====================================================================
        // 唯一的渲染 Pass
        // 焦散效果是纯粹的视觉叠加，不需要阴影投射
        // ====================================================================
        Pass {
            Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
            // 加法混合：焦散光斑叠加到场景上（Src * 1 + Dst * 1 = 纯加法）
            Blend One One
            ZWrite Off
            ColorMask RGB

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------
            // 属性声明
            // ----------------------------------------------------------
            float4 _DistTex_ST;     // 扰动纹理的 Tiling/Offset（Unity 自动传入）
            float4 _Color;          // 整体色调
            float _WaveSpd;         // 波浪速度
            float _Dspd;            // 扰动速度
            float _CustomTime;      // 自定义时间值
            float _UseCustomTime;   // 是否使用自定义时间（0或1）
            float _WaveDirection;   // 波浪方向（+1 或 -1）
            float _tileNum;         // Cookie 纹理的平铺数量
            sampler2D _DistTex;     // 扰动纹理（多通道存储不同的扰动信息）
            sampler2D _ShadowTex;   // Cookie/焦散图案纹理

            // 注意：_Time 由 UnityCG.cginc 提供，无需重新声明

            struct appdata {
                float4 vertex : POSITION;    // 顶点位置
                float4 color : COLOR;        // 顶点颜色
                float2 texcoord : TEXCOORD0; // UV 坐标
            };

            struct v2f {
                float4 pos : SV_POSITION;      // 裁剪空间位置
                float4 vertexColor : COLOR0;   // 顶点颜色 * _Color（用于整体着色）
                float2 distortUV : TEXCOORD1;  // 应用了 Tiling/Offset 的扰动纹理 UV
                float4 screenPos : TEXCOORD0;  // 屏幕空间位置（本着色器未在片元中使用）
            };

            // ----------------------------------------------------------
            // 顶点着色器
            // ----------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;

                // 标准的 MVP 变换
                float4 worldPos = mul(unity_ObjectToWorld, v.vertex);
                float4 clipPos = mul(UNITY_MATRIX_VP, worldPos);

                o.pos = clipPos;
                o.screenPos = clipPos;  // 原始 GLSL 中 vs_TEXCOORD0 = clipPos

                // 顶点颜色与全局色调相乘
                o.vertexColor = v.color * _Color;

                // 应用扰动纹理的 Tiling 和 Offset
                o.distortUV = v.texcoord * _DistTex_ST.xy + _DistTex_ST.zw;

                return o;
            }

            // ----------------------------------------------------------
            // 片元着色器
            // 核心逻辑：两套独立的焦散计算 + 过渡混合
            // ----------------------------------------------------------
            float4 frag(v2f i) : SV_Target {

                // === 第一部分：计算时间驱动值 ===
                // 支持自定义时间（用于关卡暂停等场景）
                float directedTime = _Time.x * _WaveDirection;
                float customTimeOffset = (-_WaveDirection) * _Time.x + _CustomTime;
                float effectiveTime = _UseCustomTime * customTimeOffset + directedTime;

                // 分别计算扰动速度和波浪速度
                float distortSpeed = effectiveTime * _Dspd;
                float waveSpeed = effectiveTime * _WaveSpd;

                // === 第二部分：第一套焦散计算 ===
                // 这是一种常见的技巧：用多层不同频率的扰动叠加产生自然的水波效果

                // 第一层扰动采样（高频，20倍平铺，快速滚动）
                float2 distortUV1 = i.distortUV * 20.0 + float2(distortSpeed * -5.5, 0.0);
                float distort1 = tex2D(_DistTex, distortUV1).x;

                // 第二层扰动采样（低频，5倍平铺，反向滚动）
                float2 distortUV2 = i.distortUV * 5.0 + float2(-distortSpeed, 0.0);
                float distort2 = tex2D(_DistTex, distortUV2).y;

                // 第三层扰动采样（低频，5倍平铺，正向滚动）
                float2 distortUV3 = i.distortUV * 5.0 + float2(waveSpeed, 0.0);
                float distort3 = tex2D(_DistTex, distortUV3).z;

                // 组合三层扰动（权重：0.2, 1.0, 2.0）
                float combinedDistort = distort1 * 0.200000003 + distort2;
                combinedDistort = distort3 * 2.0 + combinedDistort;

                // 用扰动值偏移焦散纹理的 UV
                float2 causticUV = combinedDistort * 0.00600000005 + i.distortUV;

                // 计算焦散强度遮罩（控制整体亮度，防止过亮）
                float causticsIntensity = combinedDistort * 0.600000024;
                causticsIntensity = saturate(causticsIntensity);
                causticsIntensity = causticsIntensity * causticsIntensity;  // 平方增强对比
                causticsIntensity = causticsIntensity * 1.10000002;
                causticsIntensity = min(causticsIntensity, 1.0);

                // 采样焦散图案（Cookie 纹理），应用平铺和波浪偏移
                float2 cookieUV;
                cookieUV.x = causticUV.x * _tileNum + waveSpeed;
                cookieUV.y = causticUV.y * _tileNum;
                float4 causticPattern1 = tex2D(_ShadowTex, cookieUV);
                float4 causticsResult1 = causticsIntensity * causticPattern1;

                // === 第三部分：第二套焦散计算（偏移版本）===
                // 与第一套类似但使用不同的 UV 偏移和方向，产生双层叠加效果

                // 第一层（高频，X偏移 + 0.5）
                float2 distortUV4 = float2(i.distortUV.x * 20.0, i.distortUV.y * 20.0);
                distortUV4.x = distortSpeed * 5.19999981 + i.distortUV.x * 20.0;
                distortUV4 = float2(distortUV4.x + 0.5, i.distortUV.y * 20.0);
                float distort4 = tex2D(_DistTex, distortUV4).x;

                // 第二层（低频，反向速度）
                float2 distortUV5;
                distortUV5.x = distortSpeed * 0.5 + i.distortUV.x * 5.0 + 0.5;
                distortUV5.y = i.distortUV.y * 5.0;
                float distort5 = tex2D(_DistTex, distortUV5).y;

                float combinedDistort2 = distort4 * 0.200000003 + distort5;

                // 第三层
                float2 distortUV6;
                distortUV6.x = distortSpeed * -0.5 + i.distortUV.x * 5.0 + 0.5;
                distortUV6.y = i.distortUV.y * 5.0;
                float distort6 = tex2D(_DistTex, distortUV6).z;

                combinedDistort2 = distort6 * 2.0 + combinedDistort2;

                // 用扰动值偏移 UV
                float2 causticUV2 = combinedDistort2 * 0.00600000005 + i.distortUV;

                // 强度遮罩
                float intensity2 = combinedDistort2 * 0.600000024;
                intensity2 = saturate(intensity2);
                intensity2 = intensity2 * intensity2;
                intensity2 = intensity2 * 1.10000002;
                intensity2 = min(intensity2, 1.0);

                // 采样第二套焦散图案（偏移 0.4）
                float2 cookieUV2;
                cookieUV2.x = causticUV2.x * _tileNum + 0.400000006;
                cookieUV2.y = causticUV2.y * _tileNum + waveSpeed;
                float4 causticPattern2 = tex2D(_ShadowTex, cookieUV2);
                float4 causticsResult2 = causticPattern2 * intensity2;

                // === 第四部分：过渡混合 ===
                // 用第四层扰动纹理的 W 通道做两套焦散之间的混合过渡
                float4 blendDelta = causticsResult2 - causticsResult1;

                float2 blendUV = i.distortUV * 5.0 + float2(distortSpeed * -2.0, 0.0);
                float blendFactor = tex2D(_DistTex, blendUV).w;
                blendFactor = blendFactor * blendFactor; // 平方使过渡更柔和

                float4 finalCaustics = blendFactor * blendDelta + causticsResult1;

                // === 第五部分：应用顶点颜色和全局色调 ===
                return finalCaustics * i.vertexColor;
            }
            ENDCG
        }
    }
}

/*
// ============================================================================
// 原始 GLSL 代码（由 AssetRipper 从 Unity 资源中提取）
// ============================================================================

Shader "WaterCaustics/Caustics" {
    Properties {
        _MainTex ("Main Texture", 2D) = "" {}
        _Color ("Tint", Vector) = (1,1,1,1)
        _ShadowTex ("Cookie", 2D) = "" {}
        _DistTex ("Distort Texture", 2D) = "" {}
        _tileNum ("Tile Num", Float) = 10
        _WaveSpd ("Wave Speed", Range(0, 1)) = 0.15
        _Dspd ("dsp", Range(0, 1)) = 1
        _CustomTime ("Custom Time", Range(0, 1)) = 0
        _UseCustomTime ("Use CustomTime", Float) = 0
        _WaveDirection ("Wave Direction", Float) = 1
    }
    SubShader {
        Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
        Pass {
            Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
            Blend One One
            ZWrite Off
            ColorMask RGB
            GLSLPROGRAM
            #ifdef VERTEX
            #version 100

            uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
            uniform 	vec4 _DistTex_ST;
            uniform 	vec4 _Color;
            attribute highp vec4 in_POSITION0;
            attribute highp vec4 in_COLOR0;
            attribute highp vec2 in_TEXCOORD0;
            varying highp vec4 vs_COLOR0;
            varying highp vec2 vs_TEXCOORD1;
            varying highp vec4 vs_TEXCOORD0;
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
                u_xlat0 = hlslcc_mtx4x4unity_MatrixVP[3] * u_xlat0.wwww + u_xlat1;
                gl_Position = u_xlat0;
                vs_TEXCOORD0 = u_xlat0;
                vs_COLOR0 = in_COLOR0 * _Color;
                vs_TEXCOORD1.xy = in_TEXCOORD0.xy * _DistTex_ST.xy + _DistTex_ST.zw;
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
            uniform 	float _WaveSpd;
            uniform 	float _Dspd;
            uniform 	float _CustomTime;
            uniform 	float _UseCustomTime;
            uniform 	float _WaveDirection;
            uniform 	float _tileNum;
            uniform lowp sampler2D _DistTex;
            uniform lowp sampler2D _ShadowTex;
            varying highp vec4 vs_COLOR0;
            varying highp vec2 vs_TEXCOORD1;
            #define SV_Target0 gl_FragData[0]
            vec4 u_xlat0;
            lowp float u_xlat10_0;
            vec4 u_xlat1;
            lowp float u_xlat10_1;
            vec4 u_xlat2;
            lowp vec4 u_xlat10_2;
            vec3 u_xlat3;
            lowp vec4 u_xlat10_3;
            vec2 u_xlat4;
            lowp float u_xlat10_4;
            float u_xlat5;
            vec2 u_xlat6;
            lowp float u_xlat10_6;
            vec2 u_xlat8;
            void main()
            {
                u_xlat0.y = float(0.0);
                u_xlat8.y = float(0.0);
                u_xlat1.x = _Time.x * _WaveDirection;
                u_xlat5 = (-_WaveDirection) * _Time.x + _CustomTime;
                u_xlat1.x = _UseCustomTime * u_xlat5 + u_xlat1.x;
                u_xlat1.xy = u_xlat1.xx * vec2(_Dspd, _WaveSpd);
                u_xlat0.x = u_xlat1.x * -5.5;
                u_xlat0.xy = vs_TEXCOORD1.xy * vec2(20.0, 20.0) + u_xlat0.xy;
                u_xlat10_0 = texture2D(_DistTex, u_xlat0.xy).x;
                u_xlat8.x = (-u_xlat1.x);
                u_xlat4.xy = vs_TEXCOORD1.xy * vec2(5.0, 5.0) + u_xlat8.xy;
                u_xlat10_4 = texture2D(_DistTex, u_xlat4.xy).y;
                u_xlat0.x = u_xlat10_0 * 0.200000003 + u_xlat10_4;
                u_xlat1.z = 0.0;
                u_xlat4.xy = vs_TEXCOORD1.xy * vec2(5.0, 5.0) + u_xlat1.xz;
                u_xlat10_4 = texture2D(_DistTex, u_xlat4.xy).z;
                u_xlat0.x = u_xlat10_4 * 2.0 + u_xlat0.x;
                u_xlat4.xy = u_xlat0.xx * vec2(0.00600000005, 0.00600000005) + vs_TEXCOORD1.xy;
                u_xlat0.x = u_xlat0.x * 0.600000024;
                u_xlat0.x = u_xlat0.x;
                u_xlat0.x = clamp(u_xlat0.x, 0.0, 1.0);
                u_xlat0.x = u_xlat0.x * u_xlat0.x;
                u_xlat0.x = u_xlat0.x * 1.10000002;
                u_xlat0.x = min(u_xlat0.x, 1.0);
                u_xlat2.x = u_xlat4.x * _tileNum + u_xlat1.y;
                u_xlat2.z = u_xlat4.y * _tileNum;
                u_xlat10_2 = texture2D(_ShadowTex, u_xlat2.xz);
                u_xlat0 = u_xlat0.xxxx * u_xlat10_2;
                u_xlat2.zw = vs_TEXCOORD1.yy * vec2(20.0, 5.0);
                u_xlat3.xy = vs_TEXCOORD1.xx * vec2(20.0, 5.0);
                u_xlat2.xy = u_xlat1.xx * vec2(5.19999981, 0.5) + u_xlat3.xy;
                u_xlat3.x = u_xlat1.x * -0.5 + u_xlat3.y;
                u_xlat2 = u_xlat2.xzyw + vec4(0.5, 0.0, 0.5, 0.0);
                u_xlat10_2.x = texture2D(_DistTex, u_xlat2.xy).x;
                u_xlat10_6 = texture2D(_DistTex, u_xlat2.zw).y;
                u_xlat2.x = u_xlat10_2.x * 0.200000003 + u_xlat10_6;
                u_xlat3.y = vs_TEXCOORD1.y * 5.0;
                u_xlat6.xy = u_xlat3.xy + vec2(0.5, 0.0);
                u_xlat10_6 = texture2D(_DistTex, u_xlat6.xy).z;
                u_xlat2.x = u_xlat10_6 * 2.0 + u_xlat2.x;
                u_xlat6.xy = u_xlat2.xx * vec2(0.00600000005, 0.00600000005) + vs_TEXCOORD1.xy;
                u_xlat2.x = u_xlat2.x * 0.600000024;
                u_xlat2.x = u_xlat2.x;
                u_xlat2.x = clamp(u_xlat2.x, 0.0, 1.0);
                u_xlat2.x = u_xlat2.x * u_xlat2.x;
                u_xlat2.x = u_xlat2.x * 1.10000002;
                u_xlat2.x = min(u_xlat2.x, 1.0);
                u_xlat3.z = u_xlat6.y * _tileNum + u_xlat1.y;
                u_xlat3.x = u_xlat6.x * _tileNum;
                u_xlat6.xy = u_xlat3.xz + vec2(0.400000006, 0.0);
                u_xlat10_3 = texture2D(_ShadowTex, u_xlat6.xy);
                u_xlat2 = u_xlat10_3 * u_xlat2.xxxx + (-u_xlat0);
                u_xlat1.w = u_xlat1.x * -2.0;
                u_xlat1.xy = vs_TEXCOORD1.xy * vec2(5.0, 5.0) + u_xlat1.wz;
                u_xlat10_1 = texture2D(_DistTex, u_xlat1.xy).w;
                u_xlat1.x = u_xlat10_1 * u_xlat10_1;
                u_xlat0 = u_xlat1.xxxx * u_xlat2 + u_xlat0;
                SV_Target0 = u_xlat0 * vs_COLOR0;
                return;
            }

            #endif

            ENDGLSL
        }
    }
}
*/
