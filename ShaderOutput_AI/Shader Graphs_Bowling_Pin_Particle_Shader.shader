// ============================================================================
// Shader Graphs/Bowling_Pin_Particle_Shader
// ============================================================================
//
// [Shader Graph 自动生成的着色器 - 保龄球瓶粒子效果]
//
// 这是一个由 Unity Shader Graph 可视化编辑器生成的着色器。
// Shader Graph 是 Unity 的节点式着色器编辑工具，让美术人员无需写代码就能创建着色器。
// 导出后会生成 GLSL 代码，我们这里将其转换为 Unity 标准的 Cg/HLSL 格式。
//
// 功能说明：
// - 这是一个 Unlit（无光照）透明着色器，用于保龄球瓶被击中时产生的粒子特效
// - 根据 UV 坐标生成彩色条纹（模拟保龄球瓶上的红色条纹图案）
// - 使用自定义光照方向 (_Light_Position) 做简单的明暗计算
// - 通过纹理采样叠加细节
//
// Shader Graph 着色器通常有多个 Pass：
// - Pass 1 ("Pass"): 主渲染 Pass，用于绘制物体的颜色和透明度
// - Pass 2 ("ShadowCaster"): 阴影投射 Pass，让物体能在场景中投射阴影
//   即使是 Unlit 着色器，也需要 ShadowCaster Pass 来正确处理阴影
// ============================================================================

Shader "Shader Graphs/Bowling_Pin_Particle_Shader" {
    Properties {
        _Light_Position ("Light Position", Vector) = (0,0,0,0)
        [NoScaleOffset] _SampleTexture2D_880b52328e774406bd394f28cf56850d_Texture_1 ("Texture2D", 2D) = "white" {}
        [HideInInspector] _BUILTIN_QueueOffset ("Float", Float) = 0
        [HideInInspector] _BUILTIN_QueueControl ("Float", Float) = -1
    }
    SubShader {
        Tags { "BuiltInMaterialType" = "Unlit" "Queue" = "Transparent" "RenderType" = "Transparent" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }

        // ====================================================================
        // Pass 1: 主渲染 Pass (ForwardBase)
        // 这是实际绘制保龄球瓶粒子颜色的 Pass
        // ====================================================================
        Pass {
            Name "Pass"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "FORWARDBASE" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            // 标准的透明混合模式：源颜色 * 源Alpha + 目标颜色 * (1 - 源Alpha)
            Blend SrcAlpha OneMinusSrcAlpha, One OneMinusSrcAlpha
            ColorMask RGB

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------
            // 属性声明
            // _Light_Position: 自定义光源位置，用于简易光照计算
            // _SampleTexture2D_...: Shader Graph 生成的纹理采样节点对应的纹理
            // ----------------------------------------------------------
            float3 _Light_Position;
            sampler2D _SampleTexture2D_880b52328e774406bd394f28cf56850d_Texture_1;

            // ----------------------------------------------------------
            // 顶点着色器输入结构体
            // 定义了从模型网格中读取哪些数据
            // ----------------------------------------------------------
            struct appdata {
                float3 vertex : POSITION;    // 顶点位置
                float3 normal : NORMAL;      // 法线方向（用于光照计算）
                float4 texcoord : TEXCOORD0; // UV 坐标（用于纹理采样和条纹生成）
            };

            // ----------------------------------------------------------
            // 顶点着色器输出 / 片元着色器输入 结构体
            // 这些数据会从顶点着色器传递到片元着色器，GPU 会自动插值
            // ----------------------------------------------------------
            struct v2f {
                float4 pos : SV_POSITION;    // 裁剪空间位置（必须有）
                float3 worldNormal : TEXCOORD0; // 世界空间法线
                float4 uv : TEXCOORD1;         // UV 坐标
            };

            // ----------------------------------------------------------
            // 顶点着色器
            // 将顶点从模型空间变换到裁剪空间，并计算世界空间法线
            // ----------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;

                // 将模型空间顶点变换到世界空间
                float3 worldPos = mul(unity_ObjectToWorld, float4(v.vertex, 1.0)).xyz;

                // 将世界空间顶点变换到裁剪空间（用于屏幕投影）
                o.pos = mul(UNITY_MATRIX_VP, float4(worldPos, 1.0));

                // 计算世界空间法线
                // 法线变换需要使用 WorldToObject 矩阵的转置（数学原理：法线不能直接用模型矩阵变换）
                float3 rawNormal;
                rawNormal.x = dot(v.normal, unity_WorldToObject[0].xyz);
                rawNormal.y = dot(v.normal, unity_WorldToObject[1].xyz);
                rawNormal.z = dot(v.normal, unity_WorldToObject[2].xyz);
                // 归一化法线
                float lenSq = dot(rawNormal, rawNormal);
                lenSq = max(lenSq, 1.17549435e-38); // 防止除以零
                o.worldNormal = rsqrt(lenSq) * rawNormal;

                o.uv = v.texcoord;
                return o;
            }

            // ----------------------------------------------------------
            // 片元着色器
            // 计算每个像素的最终颜色
            // ----------------------------------------------------------
            float4 frag(v2f i) : SV_Target {
                // === 第一部分：根据 UV 坐标生成保龄球瓶条纹图案 ===
                // 保龄球瓶上有红色条纹，这里用数学方法模拟

                // 计算条纹的基础值（基于 UV 的 Y 分量）
                float2 centeredUV = i.uv.xy + float2(-0.5, -0.5);
                float stripeBase = dot(centeredUV, float2(-5.96046448e-08, 1.0));

                // 四个阈值对应四条不同位置的条纹
                float4 stripeOffsets = stripeBase.xxxx + float4(-0.125696182, -0.174036801, -0.212703109, -0.256908476);
                float4 stripeValues = stripeOffsets * float4(20.6865368, 25.8623085, 22.6216869, 4.11367702);
                stripeValues = saturate(stripeValues);

                // 判断哪些条纹区域被激活
                bool4 stripeActive = (stripeValues >= float4(0.00999999978, 0.00999999978, 0.00999999978, 0.00999999978));

                // 根据条纹是否激活，混合白色和红色
                float3 baseColor = stripeActive.x ? float3(0.600000024, 0.0103448033, 0.0258619785) : float3(1.0, 1.0, 1.0);

                float blendFactor1 = stripeActive.y ? 1.0 : 0.0;
                float3 blendValues;
                blendValues.x = stripeActive.x ? 0.399999976 : 0.0;
                blendValues.y = stripeActive.x ? 0.989655197 : 0.0;
                blendValues.z = stripeActive.x ? 0.974138021 : 0.0;

                float activeFactor2 = stripeActive.z ? 1.0 : 0.0;
                float activeFactor3 = stripeActive.w ? 1.0 : 0.0;

                baseColor = blendFactor1 * blendValues + baseColor;
                float3 redTarget = (-baseColor) + float3(0.600000024, 0.0103448201, 0.0258620009);
                float3 colorAfterStripe2 = activeFactor2 * redTarget + baseColor;
                float3 whiteTarget = (-colorAfterStripe2) + float3(1.0, 1.0, 1.0);
                float3 finalStripeColor = activeFactor3 * whiteTarget + colorAfterStripe2;

                // === 第二部分：线性到 sRGB 色彩空间转换（伽马校正）===
                // Shader Graph 内部使用线性色彩空间，输出时需要转换
                float3 gammaColor = log2(finalStripeColor);
                gammaColor = gammaColor * 0.416666657;
                gammaColor = exp2(gammaColor);
                gammaColor = gammaColor * 1.05499995 + (-0.0549999997);

                // 将条纹颜色与保龄球瓶的红色基色混合
                float3 pinBodyColor = gammaColor * float3(1.0, 0.930817604, 0.930817604);
                float3 redDelta = (-gammaColor) * float3(1.0, 0.930817604, 0.930817604) + float3(0.796078503, 0.0941176564, 0.164705902);

                // === 第三部分：纹理采样，叠加细节纹理 ===
                float2 detailUV = i.uv.xy * float2(2.0, 1.58000004);
                float detailSample = tex2D(_SampleTexture2D_880b52328e774406bd394f28cf56850d_Texture_1, detailUV).x;
                float3 colorWithDetail = detailSample * redDelta + pinBodyColor;

                // === 第四部分：简易光照计算 ===
                // 对法线进行归一化
                float normalLen = dot(i.worldNormal, i.worldNormal);
                normalLen = sqrt(normalLen);
                normalLen = 1.0 / normalLen;
                float3 normalizedNormal = normalLen * i.worldNormal;

                // 将法线变换到物体空间再变回世界空间（确保正确归一化）
                float3 transformedNormal;
                transformedNormal.x = dot(normalizedNormal, unity_ObjectToWorld[0].xyz);
                transformedNormal.y = dot(normalizedNormal, unity_ObjectToWorld[1].xyz);
                transformedNormal.z = dot(normalizedNormal, unity_ObjectToWorld[2].xyz);
                float tLen = dot(transformedNormal, transformedNormal);
                tLen = rsqrt(tLen);
                float3 finalNormal = tLen * transformedNormal.yxz;

                // 计算光照点乘值
                float lightDot = dot(_Light_Position.yxz, finalNormal);

                // 边缘光（Rim Light）效果：使用法线的 x 分量
                float rimFactor = (-finalNormal.x);
                rimFactor = saturate(rimFactor);

                // smoothstep 风格的光照衰减
                float2 lightFactors = lightDot * float2(0.5, 0.29411763);
                lightFactors = saturate(lightFactors);
                float2 smoothCurve = lightFactors * float2(-2.0, -2.0) + float2(3.0, 3.0);
                float2 lightSquared = lightFactors * lightFactors;

                float2 specularTerms = smoothCurve.yy * lightSquared.yy + float2(-0.330113709, -0.517952323);
                float mainLight = lightSquared.x * smoothCurve.x;
                mainLight = min(mainLight, 1.0);
                mainLight = mainLight * 0.800000012 + 0.200000003;

                // 伽马校正光照值
                float gammaLight = log2(mainLight);
                gammaLight = gammaLight * 0.416666657;
                gammaLight = exp2(gammaLight);
                gammaLight = gammaLight * 1.05499995 + -0.0549999997;

                // 计算高光项
                float2 specSmooth = specularTerms * float2(5.32371902, 2.07448363);
                specSmooth = saturate(specSmooth);
                float specBase = specSmooth.x * 0.0453562699;
                float specInv = (-specSmooth.x) * 0.0453562699 + 1.0;
                float specCombined = specSmooth.y * specInv + specBase;

                // 伽马校正高光
                float gammaSpec = log2(specCombined);
                gammaSpec = gammaSpec * 0.416666657;
                gammaSpec = exp2(gammaSpec);
                gammaSpec = gammaSpec * 1.05499995 + -0.0549999997;
                float linearSpec = specCombined * 12.9200001;
                bool useLinear = (0.00313080009 >= specCombined);
                gammaSpec = useLinear ? linearSpec : gammaSpec;

                // === 第五部分：最终颜色合成 ===
                float3 litColor = colorWithDetail * gammaLight.xxx + gammaSpec.xxx;
                // 添加边缘光贡献
                litColor = rimFactor.xxx * float3(0.150000006, 0.150000006, 0.150000006) + litColor;

                return float4(litColor, 1.0);
            }
            ENDCG
        }

        // ====================================================================
        // Pass 2: 阴影投射 Pass (ShadowCaster)
        // 这个 Pass 用于生成阴影贴图。当其他物体需要接收这个物体的阴影时，
        // Unity 会调用这个 Pass 来渲染深度信息到阴影贴图中。
        // 即使是 Unlit 着色器，Shader Graph 也会生成这个 Pass。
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

            // 阴影相关的 Unity 内置变量
            float4 _LightPositionRange;
            float4 unity_LightShadowBias;

            struct appdata {
                float3 vertex : POSITION;
            };

            struct v2f {
                float4 pos : SV_POSITION;
            };

            // 顶点着色器：简单的 MVP 变换，只需要深度信息
            v2f vert(appdata v) {
                v2f o;
                float4 worldPos = mul(unity_ObjectToWorld, float4(v.vertex, 1.0));
                o.pos = mul(UNITY_MATRIX_VP, worldPos);
                return o;
            }

            // 片元着色器：输出阴影偏移值
            // 这个简单的计算用于避免阴影 "痘痘"（shadow acne）伪影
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

Shader "Shader Graphs/Bowling_Pin_Particle_Shader" {
    Properties {
        _Light_Position ("Light Position", Vector) = (0,0,0,0)
        [NoScaleOffset] _SampleTexture2D_880b52328e774406bd394f28cf56850d_Texture_1 ("Texture2D", 2D) = "white" {}
        [HideInInspector] _BUILTIN_QueueOffset ("Float", Float) = 0
        [HideInInspector] _BUILTIN_QueueControl ("Float", Float) = -1
    }
    SubShader {
        Tags { "BuiltInMaterialType" = "Unlit" "Queue" = "Transparent" "RenderType" = "Transparent" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
        Pass {
            Name "Pass"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "FORWARDBASE" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            Blend SrcAlpha OneMinusSrcAlpha, One OneMinusSrcAlpha
            ColorMask RGB
            GLSLPROGRAM
            #ifdef VERTEX
            #version 100

            uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
            uniform 	vec4 hlslcc_mtx4x4unity_WorldToObject[4];
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
            attribute highp vec3 in_POSITION0;
            attribute highp vec3 in_NORMAL0;
            attribute highp vec4 in_TEXCOORD0;
            varying highp vec3 vs_INTERP0;
            varying highp vec4 vs_INTERP1;
            vec4 u_xlat0;
            vec4 u_xlat1;
            float u_xlat6;
            void main()
            {
                u_xlat0.xyz = in_POSITION0.yyy * hlslcc_mtx4x4unity_ObjectToWorld[1].xyz;
                u_xlat0.xyz = hlslcc_mtx4x4unity_ObjectToWorld[0].xyz * in_POSITION0.xxx + u_xlat0.xyz;
                u_xlat0.xyz = hlslcc_mtx4x4unity_ObjectToWorld[2].xyz * in_POSITION0.zzz + u_xlat0.xyz;
                u_xlat0.xyz = u_xlat0.xyz + hlslcc_mtx4x4unity_ObjectToWorld[3].xyz;
                u_xlat1 = u_xlat0.yyyy * hlslcc_mtx4x4unity_MatrixVP[1];
                u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[0] * u_xlat0.xxxx + u_xlat1;
                u_xlat0 = hlslcc_mtx4x4unity_MatrixVP[2] * u_xlat0.zzzz + u_xlat1;
                gl_Position = u_xlat0 + hlslcc_mtx4x4unity_MatrixVP[3];
                u_xlat0.x = dot(in_NORMAL0.xyz, hlslcc_mtx4x4unity_WorldToObject[0].xyz);
                u_xlat0.y = dot(in_NORMAL0.xyz, hlslcc_mtx4x4unity_WorldToObject[1].xyz);
                u_xlat0.z = dot(in_NORMAL0.xyz, hlslcc_mtx4x4unity_WorldToObject[2].xyz);
                u_xlat6 = dot(u_xlat0.xyz, u_xlat0.xyz);
                u_xlat6 = max(u_xlat6, 1.17549435e-38);
                u_xlat6 = inversesqrt(u_xlat6);
                vs_INTERP0.xyz = vec3(u_xlat6) * u_xlat0.xyz;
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
            uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
            uniform 	vec3 _Light_Position;
            uniform lowp sampler2D _SampleTexture2D_880b52328e774406bd394f28cf56850d_Texture_1;
            varying highp vec3 vs_INTERP0;
            varying highp vec4 vs_INTERP1;
            #define SV_TARGET0 gl_FragData[0]
            vec4 u_xlat0;
            bvec4 u_xlatb0;
            vec3 u_xlat1;
            vec4 u_xlat2;
            mediump vec3 u_xlat16_3;
            vec2 u_xlat5;
            mediump float u_xlat16_7;
            vec2 u_xlat9;
            mediump float u_xlat16_11;
            float u_xlat12;
            lowp float u_xlat10_12;
            bool u_xlatb12;
            void main()
            {
                u_xlat0.xy = vs_INTERP1.xy + vec2(-0.5, -0.5);
                u_xlat0.x = dot(u_xlat0.xy, vec2(-5.96046448e-08, 1.0));
                u_xlat0 = u_xlat0.xxxx + vec4(-0.125696182, -0.174036801, -0.212703109, -0.256908476);
                u_xlat0 = u_xlat0 * vec4(20.6865368, 25.8623085, 22.6216869, 4.11367702);
                u_xlat0 = clamp(u_xlat0, 0.0, 1.0);
                u_xlatb0 = greaterThanEqual(u_xlat0, vec4(0.00999999978, 0.00999999978, 0.00999999978, 0.00999999978));
                u_xlat1.xyz = (u_xlatb0.x) ? vec3(0.600000024, 0.0103448033, 0.0258619785) : vec3(1.0, 1.0, 1.0);
                u_xlat2.x = u_xlatb0.y ? float(1.0) : 0.0;
                u_xlat2.y = u_xlatb0.x ? float(0.399999976) : 0.0;
                u_xlat2.z = u_xlatb0.x ? float(0.989655197) : 0.0;
                u_xlat2.w = u_xlatb0.x ? float(0.974138021) : 0.0;
            ;
                u_xlat0.x = u_xlatb0.z ? float(1.0) : 0.0;
                u_xlat0.y = u_xlatb0.w ? float(1.0) : 0.0;
            ;
                u_xlat1.xyz = u_xlat2.xxx * u_xlat2.yzw + u_xlat1.xyz;
                u_xlat2.xyz = (-u_xlat1.xyz) + vec3(0.600000024, 0.0103448201, 0.0258620009);
                u_xlat0.xzw = u_xlat0.xxx * u_xlat2.xyz + u_xlat1.xyz;
                u_xlat1.xyz = (-u_xlat0.xzw) + vec3(1.0, 1.0, 1.0);
                u_xlat0.xyz = u_xlat0.yyy * u_xlat1.xyz + u_xlat0.xzw;
                u_xlat16_3.xyz = log2(u_xlat0.xyz);
                u_xlat16_3.xyz = u_xlat16_3.xyz * vec3(0.416666657, 0.416666657, 0.416666657);
                u_xlat16_3.xyz = exp2(u_xlat16_3.xyz);
                u_xlat16_3.xyz = u_xlat16_3.xyz * vec3(1.05499995, 1.05499995, 1.05499995) + vec3(-0.0549999997, -0.0549999997, -0.0549999997);
                u_xlat0.xyz = u_xlat16_3.xyz * vec3(1.0, 0.930817604, 0.930817604);
                u_xlat1.xyz = (-u_xlat16_3.xyz) * vec3(1.0, 0.930817604, 0.930817604) + vec3(0.796078503, 0.0941176564, 0.164705902);
                u_xlat2.xy = vs_INTERP1.xy * vec2(2.0, 1.58000004);
                u_xlat10_12 = texture2D(_SampleTexture2D_880b52328e774406bd394f28cf56850d_Texture_1, u_xlat2.xy).x;
                u_xlat0.xyz = vec3(u_xlat10_12) * u_xlat1.xyz + u_xlat0.xyz;
                u_xlat12 = dot(vs_INTERP0.xyz, vs_INTERP0.xyz);
                u_xlat12 = sqrt(u_xlat12);
                u_xlat12 = float(1.0) / u_xlat12;
                u_xlat1.xyz = vec3(u_xlat12) * vs_INTERP0.xyz;
                u_xlat2.x = dot(u_xlat1.xyz, hlslcc_mtx4x4unity_ObjectToWorld[0].xyz);
                u_xlat2.y = dot(u_xlat1.xyz, hlslcc_mtx4x4unity_ObjectToWorld[1].xyz);
                u_xlat2.z = dot(u_xlat1.xyz, hlslcc_mtx4x4unity_ObjectToWorld[2].xyz);
                u_xlat12 = dot(u_xlat2.xyz, u_xlat2.xyz);
                u_xlat12 = inversesqrt(u_xlat12);
                u_xlat1.xyz = vec3(u_xlat12) * u_xlat2.yxz;
                u_xlat12 = dot(_Light_Position.yxz, u_xlat1.xyz);
                u_xlat1.x = (-u_xlat1.x);
                u_xlat1.x = clamp(u_xlat1.x, 0.0, 1.0);
                u_xlat5.xy = vec2(u_xlat12) * vec2(0.5, 0.29411763);
                u_xlat5.xy = clamp(u_xlat5.xy, 0.0, 1.0);
                u_xlat2.xy = u_xlat5.xy * vec2(-2.0, -2.0) + vec2(3.0, 3.0);
                u_xlat5.xy = u_xlat5.xy * u_xlat5.xy;
                u_xlat9.xy = u_xlat2.yy * u_xlat5.yy + vec2(-0.330113709, -0.517952323);
                u_xlat12 = u_xlat5.x * u_xlat2.x;
                u_xlat12 = min(u_xlat12, 1.0);
                u_xlat12 = u_xlat12 * 0.800000012 + 0.200000003;
                u_xlat16_3.x = log2(u_xlat12);
                u_xlat16_3.x = u_xlat16_3.x * 0.416666657;
                u_xlat16_3.x = exp2(u_xlat16_3.x);
                u_xlat16_3.x = u_xlat16_3.x * 1.05499995 + -0.0549999997;
                u_xlat5.xy = u_xlat9.xy * vec2(5.32371902, 2.07448363);
                u_xlat5.xy = clamp(u_xlat5.xy, 0.0, 1.0);
                u_xlat12 = u_xlat5.x * 0.0453562699;
                u_xlat5.x = (-u_xlat5.x) * 0.0453562699 + 1.0;
                u_xlat12 = u_xlat5.y * u_xlat5.x + u_xlat12;
                u_xlat16_7 = log2(u_xlat12);
                u_xlat16_7 = u_xlat16_7 * 0.416666657;
                u_xlat16_7 = exp2(u_xlat16_7);
                u_xlat16_7 = u_xlat16_7 * 1.05499995 + -0.0549999997;
                u_xlat16_11 = u_xlat12 * 12.9200001;
                u_xlatb12 = 0.00313080009>=u_xlat12;
                u_xlat16_7 = (u_xlatb12) ? u_xlat16_11 : u_xlat16_7;
                u_xlat0.xyz = u_xlat0.xyz * u_xlat16_3.xxx + vec3(u_xlat16_7);
                u_xlat0.xyz = u_xlat1.xxx * vec3(0.150000006, 0.150000006, 0.150000006) + u_xlat0.xyz;
                SV_TARGET0.xyz = u_xlat0.xyz;
                SV_TARGET0.w = 1.0;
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
