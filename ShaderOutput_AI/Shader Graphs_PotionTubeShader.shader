// ============================================================================
// Shader Graphs/PotionTubeShader
// ============================================================================
//
// [Shader Graph 自动生成的着色器 - 药水管道特效]
//
// 这是一个由 Unity Shader Graph 生成的 Unlit 透明着色器。
// Shader Graph 允许美术人员通过节点连线的方式创建着色器，无需编写代码。
//
// 功能说明：
// - 用于渲染游戏中药水管/试管中的流动液体效果
// - 使用旋转矩阵 (_Rotation) 对 UV 进行旋转变换，模拟液面倾斜
// - 通过 _Time 和 _Speed 驱动的时间动画让多层纹理滚动，产生流动感
// - _Move 参数控制液面位置（0到1），用于表现药水被消耗/填充的过程
// - 三张纹理叠加后进行亮度控制 (_MaxBrightness)，产生发光的液体效果
// - Blend 模式为 SrcAlpha One（加法混合），使液体看起来发光/半透明
//
// 多 Pass 说明：
// - Pass 1 ("Pass"): 主渲染 Pass，计算液体的颜色和发光强度
// - Pass 2 ("ShadowCaster"): 阴影投射 Pass
// ============================================================================

Shader "Shader Graphs/PotionTubeShader" {
    Properties {
        _Rotation ("Rotation", Float) = 0
        _OffsetX ("OffsetX", Float) = 0
        _OffsetY ("OffsetY", Float) = 1
        _Speed ("Speed", Float) = 0.75
        _Move ("Move", Range(0, 1)) = 0
        _MaxBrightness ("MaxBrightness", Float) = 1
        _PositionOffset ("PositionOffset", Vector) = (0,0,0,0)
        [NoScaleOffset] _SampleTexture2D_d888eb499be549fe87abd14ae32f77cf_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_8712b1dcfb724d2eaedb88c9ad33f63e_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_3f61c4698fd04525a11a9b4cf5b7914d_Texture_1 ("Texture2D", 2D) = "white" {}
        [HideInInspector] _BUILTIN_QueueOffset ("Float", Float) = 0
        [HideInInspector] _BUILTIN_QueueControl ("Float", Float) = -1
    }
    SubShader {
        Tags { "BuiltInMaterialType" = "Unlit" "Queue" = "Transparent" "RenderType" = "Transparent" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }

        // ====================================================================
        // Pass 1: 主渲染 Pass (ForwardBase)
        // 计算药水管中流动液体的发光颜色和透明度
        // ====================================================================
        Pass {
            Name "Pass"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "FORWARDBASE" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            // 加法混合：让液体产生发光效果（源颜色 * Alpha + 目标颜色 * 1）
            Blend SrcAlpha One, One One
            ZTest Always
            ZWrite Off
            ColorMask RGB

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------
            // 属性声明
            // ----------------------------------------------------------
            float _Rotation;       // UV 旋转角度（度数），控制液面倾斜
            float _OffsetX;        // UV X 偏移
            float _OffsetY;        // UV Y 偏移（液面基准位置）
            float _Speed;          // 纹理滚动速度
            float _Move;           // 液面移动量（0~1）
            float _MaxBrightness;  // 最大亮度
            float2 _PositionOffset; // 视图空间位置偏移

            sampler2D _SampleTexture2D_d888eb499be549fe87abd14ae32f77cf_Texture_1;
            sampler2D _SampleTexture2D_8712b1dcfb724d2eaedb88c9ad33f63e_Texture_1;
            sampler2D _SampleTexture2D_3f61c4698fd04525a11a9b4cf5b7914d_Texture_1;

            // 注意：_Time 由 UnityCG.cginc 提供，无需重新声明

            struct appdata {
                float3 vertex : POSITION;
                float4 texcoord : TEXCOORD0;
            };

            struct v2f {
                float4 pos : SV_POSITION;
                float3 worldPos : TEXCOORD0;  // 世界空间位置
                float4 uv : TEXCOORD1;        // UV 坐标
            };

            // ----------------------------------------------------------
            // 顶点着色器
            // ----------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                float3 worldPos = mul(unity_ObjectToWorld, float4(v.vertex, 1.0)).xyz;
                o.pos = mul(UNITY_MATRIX_VP, float4(worldPos, 1.0));
                o.worldPos = worldPos;
                o.uv = v.texcoord;
                return o;
            }

            // ----------------------------------------------------------
            // 片元着色器
            // ----------------------------------------------------------
            float4 frag(v2f i) : SV_Target {

                // === 第一部分：将世界坐标转到视图空间，然后应用位置偏移 ===
                // 这样做是为了让效果跟随摄像机视角
                float2 viewPos;
                viewPos = i.worldPos.yy * UNITY_MATRIX_V[1].xy;
                viewPos = UNITY_MATRIX_V[0].xy * i.worldPos.xx + viewPos;
                viewPos = UNITY_MATRIX_V[2].xy * i.worldPos.zz + viewPos;
                viewPos = viewPos + UNITY_MATRIX_V[3].xy;
                viewPos = viewPos + _PositionOffset;
                // 居中到 [-0.5, 0.5]
                viewPos = viewPos + float2(-0.5, -0.5);

                // === 第二部分：UV 旋转（使用旋转矩阵）===
                // 将角度转换为弧度，然后构建 2D 旋转矩阵
                float rotRad = _Rotation * 0.0174532924; // 角度 -> 弧度
                float sinR = sin(rotRad);
                float cosR = cos(rotRad);

                // 构建旋转矩阵的列向量（带中心偏移校正）
                float3 rotCol;
                rotCol.xyz = float3(cosR, sinR, sinR) * float3(0.5, -0.5, 0.5) + float3(0.5, 0.5, 0.5);
                rotCol.xyz = rotCol.xyz * 2.0 + float3(-1.0, -1.0, -1.0);

                // 应用旋转
                float2 rotatedUV;
                rotatedUV.x = dot(viewPos, rotCol.xz);
                rotatedUV.y = dot(viewPos.yx, rotCol.xy);

                // === 第三部分：时间驱动的二次旋转（微小的自动旋转动画）===
                float timeAngle = _Time.y * 0.0349065848; // 约 2 度/秒的慢速旋转
                float cosT = cos(timeAngle);
                float sinT = sin(timeAngle);
                float3 timeRot;
                timeRot.xyz = float3(cosT, sinT, sinT) * float3(0.5, -0.5, 0.5) + float3(0.5, 0.5, 0.5);
                timeRot.xyz = timeRot.xyz * 2.0 + float3(-1.0, -1.0, -1.0);

                float finalY = dot(rotatedUV.yx, timeRot.xy);
                float finalX = dot(rotatedUV.xy, timeRot.xz);

                // === 第四部分：应用偏移量，生成多组纹理采样 UV ===
                float2 offsetUV;
                offsetUV.x = finalX + _OffsetX;
                float centeredY = finalY + 0.5;

                float2 moveOffset;
                moveOffset.y = _OffsetY + _Move;
                moveOffset.x = 0.5;
                float2 combinedUV = moveOffset + float2(offsetUV.x, centeredY);

                // 生成不同偏移的 UV 组，用于多纹理采样
                float4 multiUV = float4(offsetUV.x, combinedUV.y, offsetUV.x, combinedUV.y) + float4(1.0, 0.5, 0.75, 0.25);

                // === 第五部分：时间驱动的纹理滚动 ===
                float timeSpeed = _Time.y * _Speed;
                float2 scrollOffset = timeSpeed * float2(-0.200000003, 0.200000003);

                // 为三组纹理坐标添加滚动
                float4 scrolledUV = multiUV * 0.300000012 + float4(1.0, scrollOffset.x, 1.0, scrollOffset.y);
                float2 thirdUV = combinedUV * 0.400000006 + float2(1.0, scrollOffset.x);

                // === 第六部分：三层纹理采样和混合 ===
                // 第三层纹理（细节纹理）
                float detailSample = tex2D(_SampleTexture2D_3f61c4698fd04525a11a9b4cf5b7914d_Texture_1, thirdUV).x;
                float detailSmooth = saturate(detailSample * 0.5);

                // 第一层纹理（主纹理）- 使用 pow 2.5 增强对比
                float mainSample = tex2D(_SampleTexture2D_d888eb499be549fe87abd14ae32f77cf_Texture_1, scrolledUV.xy).x;
                // 第二层纹理（次纹理）- 使用立方运算增强
                float secondSample = tex2D(_SampleTexture2D_8712b1dcfb724d2eaedb88c9ad33f63e_Texture_1, scrolledUV.zw).x;

                float mainPow = exp2(log2(mainSample) * 2.5); // pow(mainSample, 2.5)
                float secondCubed = secondSample * secondSample * secondSample; // 不是精确立方但足够近似
                float combined = secondSample * secondSample * secondSample;
                // 修正：按原始逻辑重新计算
                float secondSquared = secondSample * secondSample;
                combined = secondSample * secondSquared + mainPow;

                // smoothstep 风格的细节混合
                float detailCurve = detailSmooth * -2.0 + 3.0;
                float detailSq = detailSmooth * detailSmooth;
                combined = detailCurve * detailSq + combined;

                // 叠加主纹理的平方项
                float totalBrightness = mainPow * mainPow + combined;
                totalBrightness = saturate(totalBrightness * 0.699999988);

                // 应用最大亮度限制
                float3 liquidColor = totalBrightness * _MaxBrightness;

                // === 第七部分：计算 Alpha（液面遮罩）===
                // 使用 UV 坐标生成液面形状和边缘渐变
                float3 alphaInputs = i.uv.xyx + float3(-0.5, -0.5, -0.882597089);
                float alphaBase = dot(alphaInputs.xy, float2(-5.96046448e-08, 1.0));
                float edgeFade = alphaInputs.z * 9.52682018;
                edgeFade = saturate(edgeFade);
                float edgeInv = 1.0 - edgeFade;

                // 多个阶梯混合，形成液面的渐变边缘
                float4 alphaSteps = alphaBase.xxxx + float4(0.449996173, 0.350003779, -7.62939453e-06, -0.350003779);
                alphaSteps = alphaSteps * float4(10.000761, 2.8570497, 2.8571744, 10.000761);
                alphaSteps = saturate(alphaSteps);

                float stepAccum = alphaSteps.x * 0.5;
                float invStep = 1.0 - alphaSteps.x * 0.5;
                stepAccum = alphaSteps.y * invStep + stepAccum;
                float halfDelta = (-stepAccum) + 0.5;
                stepAccum = alphaSteps.z * halfDelta + stepAccum;
                stepAccum = alphaSteps.w * (-stepAccum) + stepAccum;

                // 伽马校正（线性 -> sRGB）
                float gammaAlpha = log2(abs(stepAccum));
                gammaAlpha = gammaAlpha * 0.416666657;
                gammaAlpha = exp2(gammaAlpha);
                gammaAlpha = gammaAlpha * 1.05499995 + -0.0549999997;

                float2 linearAlpha = float2(stepAccum, edgeInv) * 12.9200001;
                bool useLinearA = (0.00313080009 >= stepAccum);
                gammaAlpha = useLinearA ? linearAlpha.x : gammaAlpha;

                // 边缘衰减的伽马校正
                float gammaEdge = log2(edgeInv);
                gammaEdge = gammaEdge * 0.416666657;
                gammaEdge = exp2(gammaEdge);
                gammaEdge = gammaEdge * 1.05499995 + -0.0549999997;
                bool useLinearB = (0.00313080009 >= edgeInv);
                gammaEdge = useLinearB ? linearAlpha.y : gammaEdge;

                // 最终 Alpha = 边缘衰减 * 液面形状
                float finalAlpha = gammaEdge * gammaAlpha;

                return float4(liquidColor, finalAlpha);
            }
            ENDCG
        }

        // ====================================================================
        // Pass 2: 阴影投射 Pass (ShadowCaster)
        // 用于阴影贴图渲染，只需要深度信息
        // ====================================================================
        Pass {
            Name "ShadowCaster"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "SHADOWCASTER" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            Blend SrcAlpha One, One One
            ColorMask 0

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            float4 _LightPositionRange;
            float4 unity_LightShadowBias;

            struct appdata {
                float3 vertex : POSITION;
                float4 texcoord : TEXCOORD0;
            };

            struct v2f {
                float4 pos : SV_POSITION;
                float4 uv : TEXCOORD0;
            };

            v2f vert(appdata v) {
                v2f o;
                float4 worldPos = mul(unity_ObjectToWorld, float4(v.vertex, 1.0));
                o.pos = mul(UNITY_MATRIX_VP, worldPos);
                o.uv = v.texcoord;
                return o;
            }

            // 片元着色器：输出阴影偏移值，防止阴影伪影（shadow acne）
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

Shader "Shader Graphs/PotionTubeShader" {
    Properties {
        _Rotation ("Rotation", Float) = 0
        _OffsetX ("OffsetX", Float) = 0
        _OffsetY ("OffsetY", Float) = 1
        _Speed ("Speed", Float) = 0.75
        _Move ("Move", Range(0, 1)) = 0
        _MaxBrightness ("MaxBrightness", Float) = 1
        _PositionOffset ("PositionOffset", Vector) = (0,0,0,0)
        [NoScaleOffset] _SampleTexture2D_d888eb499be549fe87abd14ae32f77cf_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_8712b1dcfb724d2eaedb88c9ad33f63e_Texture_1 ("Texture2D", 2D) = "white" {}
        [NoScaleOffset] _SampleTexture2D_3f61c4698fd04525a11a9b4cf5b7914d_Texture_1 ("Texture2D", 2D) = "white" {}
        [HideInInspector] _BUILTIN_QueueOffset ("Float", Float) = 0
        [HideInInspector] _BUILTIN_QueueControl ("Float", Float) = -1
    }
    SubShader {
        Tags { "BuiltInMaterialType" = "Unlit" "Queue" = "Transparent" "RenderType" = "Transparent" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
        Pass {
            Name "Pass"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "FORWARDBASE" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            Blend SrcAlpha One, One One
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
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixV[4];
            uniform 	float _Rotation;
            uniform 	float _OffsetX;
            uniform 	float _OffsetY;
            uniform 	float _Speed;
            uniform 	float _Move;
            uniform 	float _MaxBrightness;
            uniform 	vec2 _PositionOffset;
            uniform lowp sampler2D _SampleTexture2D_d888eb499be549fe87abd14ae32f77cf_Texture_1;
            uniform lowp sampler2D _SampleTexture2D_8712b1dcfb724d2eaedb88c9ad33f63e_Texture_1;
            uniform lowp sampler2D _SampleTexture2D_3f61c4698fd04525a11a9b4cf5b7914d_Texture_1;
            varying highp vec3 vs_INTERP0;
            varying highp vec4 vs_INTERP1;
            #define SV_TARGET0 gl_FragData[0]
            vec4 u_xlat0;
            lowp float u_xlat10_0;
            vec4 u_xlat1;
            lowp float u_xlat10_1;
            bool u_xlatb1;
            vec4 u_xlat2;
            mediump float u_xlat16_3;
            float u_xlat4;
            lowp float u_xlat10_4;
            float u_xlat5;
            mediump vec2 u_xlat16_7;
            vec2 u_xlat8;
            float u_xlat9;
            float u_xlat12;
            void main()
            {
                u_xlat0.xy = vs_INTERP0.yy * hlslcc_mtx4x4unity_MatrixV[1].xy;
                u_xlat0.xy = hlslcc_mtx4x4unity_MatrixV[0].xy * vs_INTERP0.xx + u_xlat0.xy;
                u_xlat0.xy = hlslcc_mtx4x4unity_MatrixV[2].xy * vs_INTERP0.zz + u_xlat0.xy;
                u_xlat0.xy = u_xlat0.xy + hlslcc_mtx4x4unity_MatrixV[3].xy;
                u_xlat0.xy = u_xlat0.xy + vec2(_PositionOffset.x, _PositionOffset.y);
                u_xlat0.xy = u_xlat0.xy + vec2(-0.5, -0.5);
                u_xlat8.x = _Rotation * 0.0174532924;
                u_xlat1.x = sin(u_xlat8.x);
                u_xlat2.x = cos(u_xlat8.x);
                u_xlat2.yz = u_xlat1.xx;
                u_xlat1.xyz = u_xlat2.xyz * vec3(0.5, -0.5, 0.5) + vec3(0.5, 0.5, 0.5);
                u_xlat1.xyz = u_xlat1.xyz * vec3(2.0, 2.0, 2.0) + vec3(-1.0, -1.0, -1.0);
                u_xlat2.x = dot(u_xlat0.xy, u_xlat1.xz);
                u_xlat2.y = dot(u_xlat0.yx, u_xlat1.xy);
                u_xlat0.x = _Time.y * 0.0349065848;
                u_xlat1.x = cos(u_xlat0.x);
                u_xlat0.x = sin(u_xlat0.x);
                u_xlat1.yz = u_xlat0.xx;
                u_xlat0.xyz = u_xlat1.xyz * vec3(0.5, -0.5, 0.5) + vec3(0.5, 0.5, 0.5);
                u_xlat0.xyz = u_xlat0.xyz * vec3(2.0, 2.0, 2.0) + vec3(-1.0, -1.0, -1.0);
                u_xlat4 = dot(u_xlat2.yx, u_xlat0.xy);
                u_xlat0.x = dot(u_xlat2.xy, u_xlat0.xz);
                u_xlat1.x = u_xlat0.x + _OffsetX;
                u_xlat1.y = u_xlat4 + 0.5;
                u_xlat8.y = _OffsetY + _Move;
                u_xlat8.x = 0.5;
                u_xlat1.zw = u_xlat8.xy + u_xlat1.xy;
                u_xlat0 = u_xlat1.xwxw + vec4(1.0, 0.5, 0.75, 0.25);
                u_xlat1.x = _Time.y * _Speed;
                u_xlat2.xy = u_xlat1.xx * vec2(-0.200000003, 0.200000003);
                u_xlat2.z = 1.0;
                u_xlat0 = u_xlat0 * vec4(0.300000012, 0.300000012, 0.300000012, 0.300000012) + u_xlat2.zxzy;
                u_xlat1.xy = u_xlat1.zw * vec2(0.400000006, 0.400000006) + u_xlat2.zx;
                u_xlat10_1 = texture2D(_SampleTexture2D_3f61c4698fd04525a11a9b4cf5b7914d_Texture_1, u_xlat1.xy).x;
                u_xlat1.x = u_xlat10_1 * 0.5;
                u_xlat1.x = clamp(u_xlat1.x, 0.0, 1.0);
                u_xlat10_0 = texture2D(_SampleTexture2D_d888eb499be549fe87abd14ae32f77cf_Texture_1, u_xlat0.xy).x;
                u_xlat10_4 = texture2D(_SampleTexture2D_8712b1dcfb724d2eaedb88c9ad33f63e_Texture_1, u_xlat0.zw).x;
                u_xlat0.x = log2(u_xlat10_0);
                u_xlat0.x = u_xlat0.x * 2.5;
                u_xlat0.x = exp2(u_xlat0.x);
                u_xlat8.x = u_xlat10_4 * u_xlat10_4;
                u_xlat4 = u_xlat10_4 * u_xlat8.x + u_xlat0.x;
                u_xlat8.x = u_xlat1.x * -2.0 + 3.0;
                u_xlat12 = u_xlat1.x * u_xlat1.x;
                u_xlat4 = u_xlat8.x * u_xlat12 + u_xlat4;
                u_xlat0.x = u_xlat0.x * u_xlat0.x + u_xlat4;
                u_xlat0.x = u_xlat0.x * 0.699999988;
                u_xlat0.x = clamp(u_xlat0.x, 0.0, 1.0);
                u_xlat0.xyz = u_xlat0.xxx * vec3(vec3(_MaxBrightness, _MaxBrightness, _MaxBrightness));
                u_xlat1.xyz = vs_INTERP1.xyx + vec3(-0.5, -0.5, -0.882597089);
                u_xlat1.x = dot(u_xlat1.xy, vec2(-5.96046448e-08, 1.0));
                u_xlat5 = u_xlat1.z * 9.52682018;
                u_xlat5 = clamp(u_xlat5, 0.0, 1.0);
                u_xlat1.y = (-u_xlat5) + 1.0;
                u_xlat2 = u_xlat1.xxxx + vec4(0.449996173, 0.350003779, -7.62939453e-06, -0.350003779);
                u_xlat2 = u_xlat2 * vec4(10.000761, 2.8570497, 2.8571744, 10.000761);
                u_xlat2 = clamp(u_xlat2, 0.0, 1.0);
                u_xlat1.x = u_xlat2.x * 0.5;
                u_xlat9 = (-u_xlat2.x) * 0.5 + 1.0;
                u_xlat1.x = u_xlat2.y * u_xlat9 + u_xlat1.x;
                u_xlat9 = (-u_xlat1.x) + 0.5;
                u_xlat1.x = u_xlat2.z * u_xlat9 + u_xlat1.x;
                u_xlat1.x = u_xlat2.w * (-u_xlat1.x) + u_xlat1.x;
                u_xlat16_3 = log2(abs(u_xlat1.x));
                u_xlat16_3 = u_xlat16_3 * 0.416666657;
                u_xlat16_3 = exp2(u_xlat16_3);
                u_xlat16_3 = u_xlat16_3 * 1.05499995 + -0.0549999997;
                u_xlat16_7.xy = u_xlat1.xy * vec2(12.9200001, 12.9200001);
                u_xlatb1 = 0.00313080009>=u_xlat1.x;
                u_xlat16_3 = (u_xlatb1) ? u_xlat16_7.x : u_xlat16_3;
                u_xlat16_7.x = log2(u_xlat1.y);
                u_xlat16_7.x = u_xlat16_7.x * 0.416666657;
                u_xlat16_7.x = exp2(u_xlat16_7.x);
                u_xlat16_7.x = u_xlat16_7.x * 1.05499995 + -0.0549999997;
                u_xlatb1 = 0.00313080009>=u_xlat1.y;
                u_xlat16_7.x = (u_xlatb1) ? u_xlat16_7.y : u_xlat16_7.x;
                u_xlat0.w = u_xlat16_7.x * u_xlat16_3;
                SV_TARGET0 = u_xlat0;
                return;
            }

            #endif

            ENDGLSL
        }
        Pass {
            Name "ShadowCaster"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "SHADOWCASTER" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            Blend SrcAlpha One, One One
            ColorMask 0
            GLSLPROGRAM
            #ifdef VERTEX
            #version 100

            uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
            attribute highp vec3 in_POSITION0;
            attribute highp vec4 in_TEXCOORD0;
            varying highp vec4 vs_INTERP0;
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
                vs_INTERP0 = in_TEXCOORD0;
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
