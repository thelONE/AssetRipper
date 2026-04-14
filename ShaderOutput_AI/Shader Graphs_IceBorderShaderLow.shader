// ============================================================================
// Shader Graphs/IceBorderShaderLow
// ============================================================================
//
// [Shader Graph 自动生成的着色器 - 冰面边缘效果（低配版）]
//
// 这是一个由 Unity Shader Graph 生成的 Unlit 透明着色器。
// Shader Graph 是 Unity 提供的可视化着色器编辑器，美术人员可以通过拖拽节点来创建效果。
//
// 功能说明：
// - 用于渲染冰面（Ice）的边缘装饰效果
// - 使用 "世界坐标到遮罩坐标" 的自定义矩阵 (_WorldToMask) 进行UV映射
// - 通过多层纹理采样 + Blend 运算模拟冰面折射/晶莹的视觉效果
// - 使用 _Time 实现纹理滚动动画，让冰面看起来有流动感
// - 最终输出固定的浅蓝色 (0.708, 0.954, 1.0)，仅通过 alpha 控制可见度
//
// 多 Pass 说明：
// - Pass 1 ("Pass"): 主渲染 Pass，计算冰面边缘的透明度
// - Pass 2 ("ShadowCaster"): 阴影投射 Pass，用于在阴影贴图中渲染深度
// ============================================================================

Shader "Shader Graphs/IceBorderShaderLow" {
    Properties {
        [NoScaleOffset] _AlphaTex ("MaskTexture", 2D) = "white" {}
        [NoScaleOffset] _AddTex ("EdgeMaskTexture", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_99c5eb79fca74507a3f8b9ad44fcadc3_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_a3cbfeac23c84eb5922f75d847eaee77_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_2d50ed8c5ff247218df3c6b7f83b4d48_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_daaed3129afb43fb9c61494f1a9630b1_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_70ba44d9dbe949f99bf9f77ccb718301_Texture_1 ("Texture2D", 2D) = "white" {}
        [HideInInspector] _BUILTIN_QueueOffset ("Float", Float) = 0
        [HideInInspector] _BUILTIN_QueueControl ("Float", Float) = -1
    }
    SubShader {
        Tags { "BuiltInMaterialType" = "Unlit" "Queue" = "Transparent" "RenderType" = "Transparent" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }

        // ====================================================================
        // Pass 1: 主渲染 Pass (ForwardBase)
        // 计算冰面边缘的颜色（固定浅蓝色）和透明度（通过多层纹理混合）
        // ====================================================================
        Pass {
            Name "Pass"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "FORWARDBASE" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            Blend SrcAlpha OneMinusSrcAlpha, One OneMinusSrcAlpha
            ZTest Always
            ZWrite Off
            ColorMask RGB

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------
            // 属性声明
            // _WorldToMask: 自定义矩阵，将世界坐标转换为遮罩纹理的 UV 坐标
            // 多个纹理用于多层混合，模拟冰面的复杂光学效果
            // ----------------------------------------------------------
            float4x4 _WorldToMask;
            sampler2D _AddTex;
            sampler2D _SampleTexture2D_99c5eb79fca74507a3f8b9ad44fcadc3_Texture_1;
            sampler2D _SampleTexture2D_a3cbfeac23c84eb5922f75d847eaee77_Texture_1;
            sampler2D _SampleTexture2D_2d50ed8c5ff247218df3c6b7f83b4d48_Texture_1;
            sampler2D _SampleTexture2D_daaed3129afb43fb9c61494f1a9630b1_Texture_1;
            sampler2D _SampleTexture2D_70ba44d9dbe949f99bf9f77ccb718301_Texture_1;
            sampler2D _AlphaTex;

            // 注意：_Time 由 UnityCG.cginc 提供，无需重新声明

            struct appdata {
                float3 vertex : POSITION;
                float4 texcoord : TEXCOORD0;
            };

            struct v2f {
                float4 pos : SV_POSITION;
                float3 worldPos : TEXCOORD0;  // 世界空间位置（用于 _WorldToMask 变换）
                float4 uv : TEXCOORD1;        // UV 坐标
            };

            // ----------------------------------------------------------
            // 顶点着色器
            // 计算裁剪空间位置，并传递世界空间位置和 UV
            // ----------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                // 模型空间 -> 世界空间
                float3 worldPos = mul(unity_ObjectToWorld, float4(v.vertex, 1.0)).xyz;

                // 世界空间 -> 裁剪空间
                float4 vpPos = float4(worldPos, 1.0);
                vpPos = mul(UNITY_MATRIX_VP, vpPos);

                o.worldPos = worldPos;
                o.pos = vpPos;
                o.uv = v.texcoord;
                return o;
            }

            // ----------------------------------------------------------
            // 片元着色器
            // 核心逻辑：使用多层纹理混合计算透明度，输出固定浅蓝色
            // ----------------------------------------------------------
            float4 frag(v2f i) : SV_Target {

                // === 第一部分：世界坐标转遮罩 UV ===
                // 使用自定义矩阵将世界坐标映射到纹理空间
                float2 maskUV;
                maskUV = i.worldPos.yy * _WorldToMask[1].xy;
                maskUV = _WorldToMask[0].xy * i.worldPos.xx + maskUV;
                maskUV = _WorldToMask[2].xy * i.worldPos.zz + maskUV;
                maskUV = maskUV + _WorldToMask[3].xy;

                // === 第二部分：扰动纹理采样（产生冰面微小的扰动效果）===
                float distortSample = tex2D(_SampleTexture2D_99c5eb79fca74507a3f8b9ad44fcadc3_Texture_1, i.uv.xy).x;
                float distortAmount = distortSample * 0.0199999996;
                maskUV = maskUV * float2(1.0, 2.0) + distortAmount;

                // === 第三部分：带时间动画的多层纹理采样 ===
                // _Time.y 是以秒为单位的时间，乘以速度产生滚动效果
                float4 timeOffset;
                timeOffset.yw = _Time.yy * float2(0.0399999991, -0.0399999991);
                timeOffset.x = 0.0;
                timeOffset.z = 0.0;

                // 两组 UV，分别用正向和反向时间偏移（让冰面看起来有流动感）
                float4 scrollUV_A = maskUV.xyxy * 2.0 + timeOffset;
                float4 scrollUV_B = maskUV.xyxy * 2.0 + timeOffset.yxwz;

                // --- 第一层混合（Blend）：两张纹理做 Photoshop 风格的混合 ---
                float layerA1 = tex2D(_SampleTexture2D_70ba44d9dbe949f99bf9f77ccb718301_Texture_1, scrollUV_A.zw).x;
                float layerA2 = tex2D(_SampleTexture2D_daaed3129afb43fb9c61494f1a9630b1_Texture_1, scrollUV_A.xy).x;

                float2 invLayer = 1.0 - float2(layerA1, layerA2);
                float multiplyBlend = layerA1 * layerA2;
                bool isBase = (0.5 >= layerA2);
                float doubleInv = invLayer.y + invLayer.y;
                float screenBlend = (-doubleInv) * invLayer.x + 1.0;
                float selectScreen = isBase ? 0.0 : 1.0;
                float selectMultiply = isBase ? 1.0 : 0.0;
                screenBlend = screenBlend * selectScreen;
                float blendResult1 = multiplyBlend * selectMultiply + screenBlend;
                float invBlend1 = 1.0 - blendResult1;

                // --- 第二层混合：另外两张纹理 ---
                float layerB1 = tex2D(_SampleTexture2D_2d50ed8c5ff247218df3c6b7f83b4d48_Texture_1, scrollUV_B.zw).x;
                float layerB2 = tex2D(_SampleTexture2D_a3cbfeac23c84eb5922f75d847eaee77_Texture_1, scrollUV_B.xy).x;

                float2 invLayerB = 1.0 - float2(layerB1, layerB2);
                float multBlendB = layerB1 * layerB2;
                bool isBaseB = (0.5 >= layerB2);
                float dblInvB = invLayerB.y + invLayerB.y;
                float screenB = (-dblInvB) * invLayerB.x + 1.0;
                float selScreenB = isBaseB ? 0.0 : 1.0;
                float selMultB = isBaseB ? 1.0 : 0.0;
                screenB = screenB * selScreenB;
                float blendResult2 = multBlendB * selMultB + screenB;

                // --- 第三层：将前两层混合结果再次合成 ---
                float invBlend2 = 1.0 - blendResult2;
                invBlend2 = invBlend2 + invBlend2;
                float overlayBase = (-invBlend2) * invBlend1 + 1.0;
                bool isBaseC = (0.5 >= blendResult2);
                float crossBlend = blendResult1 * blendResult2;
                float selScreenC = isBaseC ? 0.0 : 1.0;
                float selMultC = isBaseC ? 1.0 : 0.0;
                overlayBase = overlayBase * selScreenC;
                float finalBlend = crossBlend * selMultC + overlayBase;

                // 调整对比度：映射到 [0.5, 0.8] 范围
                finalBlend = finalBlend * 0.300000012 + 0.5;

                // === 第四部分：边缘遮罩和 Alpha 遮罩 ===
                // _AddTex 是边缘遮罩纹理，控制效果在边缘处的强度
                float edgeMask = tex2D(_AddTex, i.uv.xy).x;
                edgeMask = edgeMask * 3.0;
                edgeMask = edgeMask * edgeMask;  // 平方增强对比
                finalBlend = finalBlend * edgeMask;

                // _AlphaTex 是总体的 Alpha 遮罩
                float alphaMask = tex2D(_AlphaTex, i.uv.xy).x;
                float finalAlpha = alphaMask * finalBlend;

                // === 第五部分：输出 ===
                // 固定输出浅蓝色（冰的颜色），仅 alpha 变化
                return float4(0.707760334, 0.953839242, 0.99999994, finalAlpha);
            }
            ENDCG
        }

        // ====================================================================
        // Pass 2: 阴影投射 Pass (ShadowCaster)
        // 用于渲染阴影贴图。这个 Pass 比较简单，只做基本的深度输出。
        // 即使是 ZWrite Off 的透明着色器，Shader Graph 也会生成 ShadowCaster Pass。
        // ====================================================================
        Pass {
            Name "ShadowCaster"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "SHADOWCASTER" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            Blend SrcAlpha OneMinusSrcAlpha, One OneMinusSrcAlpha
            ColorMask 0

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // 阴影相关 Unity 内置变量
            float4 _LightPositionRange;
            float4 unity_LightShadowBias;

            struct appdata {
                float3 vertex : POSITION;
                float4 texcoord : TEXCOORD0;
            };

            struct v2f {
                float4 pos : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                float4 uv : TEXCOORD1;
            };

            // 顶点着色器：标准的 MVP 变换 + 世界坐标传递
            v2f vert(appdata v) {
                v2f o;
                float4 worldPos = mul(unity_ObjectToWorld, float4(v.vertex, 1.0));
                o.pos = mul(UNITY_MATRIX_VP, worldPos);
                // ShadowCaster Pass 也计算了世界坐标和 UV（虽然片元中未使用）
                o.worldPos = mul(unity_ObjectToWorld, float4(v.vertex, 1.0)).xyz;
                o.uv = v.texcoord;
                return o;
            }

            // 片元着色器：输出阴影偏移，用于防止阴影伪影
            float4 frag(v2f i) : SV_Target {
                return _LightPositionRange.wwww * unity_LightShadowBias.xxxx;
            }
            ENDCG
        }
    }
    Fallback "Hidden/Shader Graph/FallbackError"
    CustomEditor "UnityEditor.ShaderGraph.GenericShaderGraphMaterialGUI"
}

/*
// ============================================================================
// 原始 GLSL 代码（由 AssetRipper 从 Unity 资源中提取）
// ============================================================================

Shader "Shader Graphs/IceBorderShaderLow" {
    Properties {
        [NoScaleOffset] _AlphaTex ("MaskTexture", 2D) = "white" {}
        [NoScaleOffset] _AddTex ("EdgeMaskTexture", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_99c5eb79fca74507a3f8b9ad44fcadc3_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_a3cbfeac23c84eb5922f75d847eaee77_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_2d50ed8c5ff247218df3c6b7f83b4d48_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_daaed3129afb43fb9c61494f1a9630b1_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_70ba44d9dbe949f99bf9f77ccb718301_Texture_1 ("Texture2D", 2D) = "white" {}
        [HideInInspector] _BUILTIN_QueueOffset ("Float", Float) = 0
        [HideInInspector] _BUILTIN_QueueControl ("Float", Float) = -1
    }
    SubShader {
        Tags { "BuiltInMaterialType" = "Unlit" "Queue" = "Transparent" "RenderType" = "Transparent" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
        Pass {
            Name "Pass"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "FORWARDBASE" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            Blend SrcAlpha OneMinusSrcAlpha, One OneMinusSrcAlpha
            ZTest Always
            ZWrite Off
            ColorMask RGB
            GLSLPROGRAM
            #ifdef VERTEX
            #version 100

            uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
            attribute highp vec3 in_POSITION0;
            attribute highp vec4 in_TEXCOORD0;
            varying highp vec3 vs_INTERP0;
            varying highp vec4 vs_INTERP1;
            vec3 u_xlat0;
            vec4 u_xlat1;
            void main()
            {
                u_xlat0.xyz = in_POSITION0.yyy * hlslcc_mtx4x4unity_ObjectToWorld[1].xyz;
                u_xlat0.xyz = hlslcc_mtx4x4unity_ObjectToWorld[0].xyz * in_POSITION0.xxx + u_xlat0.xyz;
                u_xlat0.xyz = hlslcc_mtx4x4unity_ObjectToWorld[2].xyz * in_POSITION0.zzz + u_xlat0.xyz;
                u_xlat0.xyz = u_xlat0.xyz + hlslcc_mtx4x4unity_ObjectToWorld[3].xyz;
                u_xlat1 = u_xlat0.yyyy * hlslcc_mtx4x4unity_MatrixVP[1];
                u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[0] * u_xlat0.xxxx + u_xlat1;
                u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[2] * u_xlat0.zzzz + u_xlat1;
                vs_INTERP0.xyz = u_xlat0.xyz;
                gl_Position = u_xlat1 + hlslcc_mtx4x4unity_MatrixVP[3];
                vs_INTERP1 = in_TEXCOORD0;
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
            uniform 	vec4 hlslcc_mtx4x4_WorldToMask[4];
            uniform lowp sampler2D _AddTex;
            uniform lowp sampler2D _SampleTexture2D_99c5eb79fca74507a3f8b9ad44fcadc3_Texture_1;
            uniform lowp sampler2D _SampleTexture2D_a3cbfeac23c84eb5922f75d847eaee77_Texture_1;
            uniform lowp sampler2D _SampleTexture2D_2d50ed8c5ff247218df3c6b7f83b4d48_Texture_1;
            uniform lowp sampler2D _SampleTexture2D_daaed3129afb43fb9c61494f1a9630b1_Texture_1;
            uniform lowp sampler2D _SampleTexture2D_70ba44d9dbe949f99bf9f77ccb718301_Texture_1;
            uniform lowp sampler2D _AlphaTex;
            varying highp vec3 vs_INTERP0;
            varying highp vec4 vs_INTERP1;
            #define SV_TARGET0 gl_FragData[0]
            vec4 u_xlat0;
            lowp vec3 u_xlat10_0;
            bool u_xlatb0;
            vec4 u_xlat1;
            lowp vec2 u_xlat10_1;
            vec4 u_xlat2;
            vec3 u_xlat3;
            lowp float u_xlat10_3;
            float u_xlat4;
            bool u_xlatb4;
            float u_xlat6;
            lowp float u_xlat10_6;
            bool u_xlatb6;
            vec2 u_xlat7;
            float u_xlat9;
            float u_xlat10;
            void main()
            {
                u_xlat0.xy = vs_INTERP0.yy * hlslcc_mtx4x4_WorldToMask[1].xy;
                u_xlat0.xy = hlslcc_mtx4x4_WorldToMask[0].xy * vs_INTERP0.xx + u_xlat0.xy;
                u_xlat0.xy = hlslcc_mtx4x4_WorldToMask[2].xy * vs_INTERP0.zz + u_xlat0.xy;
                u_xlat0.xy = u_xlat0.xy + hlslcc_mtx4x4_WorldToMask[3].xy;
                u_xlat10_6 = texture2D(_SampleTexture2D_99c5eb79fca74507a3f8b9ad44fcadc3_Texture_1, vs_INTERP1.xy).x;
                u_xlat6 = u_xlat10_6 * 0.0199999996;
                u_xlat0.xy = u_xlat0.xy * vec2(1.0, 2.0) + vec2(u_xlat6);
                u_xlat1.yw = _Time.yy * vec2(0.0399999991, -0.0399999991);
                u_xlat1.x = float(0.0);
                u_xlat1.z = float(0.0);
                u_xlat2 = u_xlat0.xyxy * vec4(2.0, 2.0, 2.0, 2.0) + u_xlat1;
                u_xlat0 = u_xlat0.xyxy * vec4(2.0, 2.0, 2.0, 2.0) + u_xlat1.yxwz;
                u_xlat10_1.x = texture2D(_SampleTexture2D_70ba44d9dbe949f99bf9f77ccb718301_Texture_1, u_xlat2.zw).x;
                u_xlat10_1.y = texture2D(_SampleTexture2D_daaed3129afb43fb9c61494f1a9630b1_Texture_1, u_xlat2.xy).x;
                u_xlat7.xy = (-u_xlat10_1.xy) + vec2(1.0, 1.0);
                u_xlat1.x = dot(u_xlat10_1.xx, u_xlat10_1.yy);
                u_xlatb4 = 0.5>=u_xlat10_1.y;
                u_xlat10 = u_xlat7.y + u_xlat7.y;
                u_xlat7.x = (-u_xlat10) * u_xlat7.x + 1.0;
                u_xlat10 = (u_xlatb4) ? 0.0 : 1.0;
                u_xlat4 = u_xlatb4 ? 1.0 : float(0.0);
                u_xlat7.x = u_xlat7.x * u_xlat10;
                u_xlat1.x = u_xlat1.x * u_xlat4 + u_xlat7.x;
                u_xlat4 = (-u_xlat1.x) + 1.0;
                u_xlat10_0.z = texture2D(_SampleTexture2D_2d50ed8c5ff247218df3c6b7f83b4d48_Texture_1, u_xlat0.zw).x;
                u_xlat10_0.x = texture2D(_SampleTexture2D_a3cbfeac23c84eb5922f75d847eaee77_Texture_1, u_xlat0.xy).x;
                u_xlat3.xz = (-u_xlat10_0.zx) + vec2(1.0, 1.0);
                u_xlat6 = dot(u_xlat10_0.zz, u_xlat10_0.xx);
                u_xlatb0 = 0.5>=u_xlat10_0.x;
                u_xlat9 = u_xlat3.z + u_xlat3.z;
                u_xlat3.x = (-u_xlat9) * u_xlat3.x + 1.0;
                u_xlat9 = (u_xlatb0) ? 0.0 : 1.0;
                u_xlat0.x = u_xlatb0 ? 1.0 : float(0.0);
                u_xlat3.x = u_xlat3.x * u_xlat9;
                u_xlat0.x = u_xlat6 * u_xlat0.x + u_xlat3.x;
                u_xlat3.x = (-u_xlat0.x) + 1.0;
                u_xlat3.x = u_xlat3.x + u_xlat3.x;
                u_xlat3.x = (-u_xlat3.x) * u_xlat4 + 1.0;
                u_xlatb6 = 0.5>=u_xlat0.x;
                u_xlat0.x = dot(u_xlat1.xx, u_xlat0.xx);
                u_xlat9 = (u_xlatb6) ? 0.0 : 1.0;
                u_xlat6 = u_xlatb6 ? 1.0 : float(0.0);
                u_xlat3.x = u_xlat3.x * u_xlat9;
                u_xlat0.x = u_xlat0.x * u_xlat6 + u_xlat3.x;
                u_xlat0.x = u_xlat0.x * 0.300000012 + 0.5;
                u_xlat10_3 = texture2D(_AddTex, vs_INTERP1.xy).x;
                u_xlat3.x = u_xlat10_3 * 3.0;
                u_xlat3.x = u_xlat3.x * u_xlat3.x;
                u_xlat0.x = u_xlat0.x * u_xlat3.x;
                u_xlat10_3 = texture2D(_AlphaTex, vs_INTERP1.xy).x;
                u_xlat0.x = u_xlat10_3 * u_xlat0.x;
                SV_TARGET0.w = u_xlat0.x;
                SV_TARGET0.xyz = vec3(0.707760334, 0.953839242, 0.99999994);
                return;
            }

            #endif

            ENDGLSL
        }
        Pass {
            Name "ShadowCaster"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "SHADOWCASTER" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            Blend SrcAlpha OneMinusSrcAlpha, One OneMinusSrcAlpha
            ColorMask 0
            GLSLPROGRAM
            #ifdef VERTEX
            #version 100

            uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
            attribute highp vec3 in_POSITION0;
            attribute highp vec4 in_TEXCOORD0;
            varying highp vec3 vs_INTERP0;
            varying highp vec4 vs_INTERP1;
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
                u_xlat0.xyz = in_POSITION0.yyy * hlslcc_mtx4x4unity_ObjectToWorld[1].xyz;
                u_xlat0.xyz = hlslcc_mtx4x4unity_ObjectToWorld[0].xyz * in_POSITION0.xxx + u_xlat0.xyz;
                u_xlat0.xyz = hlslcc_mtx4x4unity_ObjectToWorld[2].xyz * in_POSITION0.zzz + u_xlat0.xyz;
                vs_INTERP0.xyz = u_xlat0.xyz + hlslcc_mtx4x4unity_ObjectToWorld[3].xyz;
                vs_INTERP1 = in_TEXCOORD0;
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
            uniform 	vec4 _LightPositionRange;
            uniform 	vec4 unity_LightShadowBias;
            #define SV_TARGET0 gl_FragData[0]
            vec4 u_xlat0;
            void main()
            {
                u_xlat0 = _LightPositionRange.wwww * unity_LightShadowBias.xxxx;
                SV_TARGET0 = u_xlat0;
                return;
            }

            #endif

            ENDGLSL
        }
    }
    Fallback "Hidden/Shader Graph/FallbackError"
    CustomEditor "UnityEditor.ShaderGraph.GenericShaderGraphMaterialGUI"
}
*/
