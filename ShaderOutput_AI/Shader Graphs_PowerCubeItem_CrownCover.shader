// ============================================================================
// Shader Graphs/PowerCubeItem_CrownCover
// ============================================================================
//
// [Shader Graph 自动生成的着色器 - 能量方块皇冠外壳效果]
//
// 这是一个由 Unity Shader Graph 生成的 Unlit 透明着色器。
// Shader Graph 是 Unity 中的可视化着色器编辑工具，通过拖拽节点创建效果。
//
// 功能说明：
// - 用于渲染游戏中 "能量方块" 道具上方皇冠形状的透明外壳
// - 使用 Cubemap（立方体贴图）实现环境反射效果，让外壳看起来有金属/玻璃质感
// - 自定义光照方向 (_LightDirection) 计算简易 diffuse 光照
// - 结合 2D 纹理实现 Overlay 混合模式（类似 Photoshop 的"叠加"效果）
// - 视角方向的处理支持透视/正交投影切换 (unity_OrthoParams)
//
// 多 Pass 说明：
// - Pass 1 ("Pass"): 主渲染 Pass，计算反射、光照和颜色混合
// - Pass 2 ("ShadowCaster"): 阴影投射 Pass
// ============================================================================

Shader "Shader Graphs/PowerCubeItem_CrownCover" {
    Properties {
        _LightDirection ("LightDirection", Vector) = (0,1,-1,0)
        [NoScaleOffset] _SampleReflectedCubemap_996c0d7a9fa646acaab13bc9c71de387_Cube_1 ("Cubemap", Cube) = "" {}
        [NoScaleOffset] _SampleTexture2D_fc9181a81b614b6ba6d6cbe6f6b778cb_Texture_1 ("Texture2D", 2D) = "white" {}
        [HideInInspector] _BUILTIN_QueueOffset ("Float", Float) = 0
        [HideInInspector] _BUILTIN_QueueControl ("Float", Float) = -1
    }
    SubShader {
        Tags { "BuiltInMaterialType" = "Unlit" "Queue" = "Transparent" "RenderType" = "Transparent" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }

        // ====================================================================
        // Pass 1: 主渲染 Pass (ForwardBase)
        // 计算皇冠外壳的反射颜色和光照效果
        // ====================================================================
        Pass {
            Name "Pass"
            Tags { "BuiltInMaterialType" = "Unlit" "LightMode" = "FORWARDBASE" "Queue" = "Transparent" "RenderType" = "Transparent" "SHADOWSUPPORT" = "true" "ShaderGraphShader" = "true" "ShaderGraphTargetId" = "BuiltInUnlitSubTarget" }
            Blend SrcAlpha OneMinusSrcAlpha, One OneMinusSrcAlpha
            ColorMask RGB

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------
            // 属性声明
            // ----------------------------------------------------------
            float3 _LightDirection;  // 自定义光照方向
            samplerCUBE _SampleReflectedCubemap_996c0d7a9fa646acaab13bc9c71de387_Cube_1; // 环境反射 Cubemap
            sampler2D _SampleTexture2D_fc9181a81b614b6ba6d6cbe6f6b778cb_Texture_1;       // 颜色/细节纹理

            struct appdata {
                float3 vertex : POSITION;
                float3 normal : NORMAL;
                float4 texcoord : TEXCOORD0;
            };

            struct v2f {
                float4 pos : SV_POSITION;
                float3 worldNormal : TEXCOORD0;  // 世界空间法线
                float4 uv : TEXCOORD1;           // UV 坐标
                float3 viewDir : TEXCOORD2;      // 视角方向（世界空间）
            };

            // ----------------------------------------------------------
            // 顶点着色器
            // 计算裁剪空间位置、世界法线和视角方向
            // ----------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;

                // 模型空间 -> 世界空间
                float3 worldPos = mul(unity_ObjectToWorld, float4(v.vertex, 1.0)).xyz;
                // 世界空间 -> 裁剪空间
                o.pos = mul(UNITY_MATRIX_VP, float4(worldPos, 1.0));

                // 计算世界空间法线（使用转置逆矩阵）
                float3 rawNormal;
                rawNormal.x = dot(v.normal, unity_WorldToObject[0].xyz);
                rawNormal.y = dot(v.normal, unity_WorldToObject[1].xyz);
                rawNormal.z = dot(v.normal, unity_WorldToObject[2].xyz);
                float lenSq = dot(rawNormal, rawNormal);
                lenSq = max(lenSq, 1.17549435e-38);
                o.worldNormal = rsqrt(lenSq) * rawNormal;

                o.uv = v.texcoord;

                // 计算视角方向
                // 透视模式：从物体到相机的方向
                // 正交模式：使用视图矩阵的 Z 轴方向
                float3 perspectiveDir = (-worldPos) + _WorldSpaceCameraPos.xyz;
                bool isPerspective = (unity_OrthoParams.w == 0.0);
                o.viewDir.x = isPerspective ? perspectiveDir.x : UNITY_MATRIX_V[0].z;
                o.viewDir.y = isPerspective ? perspectiveDir.y : UNITY_MATRIX_V[1].z;
                o.viewDir.z = isPerspective ? perspectiveDir.z : UNITY_MATRIX_V[2].z;

                return o;
            }

            // ----------------------------------------------------------
            // 片元着色器
            // ----------------------------------------------------------
            float4 frag(v2f i) : SV_Target {

                // === 第一部分：准备视角方向和法线 ===
                // 归一化视角方向
                float viewLenSq = dot(i.viewDir, i.viewDir);
                float viewInvLen = rsqrt(viewLenSq);
                float3 normalizedView = viewInvLen * i.viewDir;

                // 将视角方向变换到物体空间（用于反射计算）
                float3 objectView;
                objectView = normalizedView.yyy * unity_WorldToObject[1].xyz;
                objectView = unity_WorldToObject[0].xyz * normalizedView.xxx + objectView;
                objectView = unity_WorldToObject[2].xyz * normalizedView.zzz + objectView;
                float objViewLenSq = dot(objectView, objectView);
                objectView = rsqrt(objViewLenSq) * objectView;

                // 归一化世界法线
                float normalLen = dot(i.worldNormal, i.worldNormal);
                normalLen = sqrt(normalLen);
                normalLen = 1.0 / normalLen;
                float3 normalDir = normalLen * i.worldNormal;

                // 将法线变换到世界空间（再次确认归一化）
                float3 worldNormal;
                worldNormal.x = dot(normalDir, unity_ObjectToWorld[0].xyz);
                worldNormal.y = dot(normalDir, unity_ObjectToWorld[1].xyz);
                worldNormal.z = dot(normalDir, unity_ObjectToWorld[2].xyz);

                // === 第二部分：计算光照 ===
                // 简易 diffuse 光照（Lambert + 偏移 + 缩放）
                float lightDot = dot(_LightDirection.xyz, normalDir);
                lightDot = lightDot + 0.230000004;
                lightDot = lightDot * 0.378787875;
                lightDot = saturate(lightDot);

                // 归一化世界法线
                float wnLenSq = dot(worldNormal, worldNormal);
                float3 normWorldNormal = rsqrt(wnLenSq) * worldNormal;

                // === 第三部分：计算反射方向并采样 Cubemap ===
                // reflect(I, N) = I - 2 * dot(I, N) * N
                float viewDotNormal = dot(-objectView, normWorldNormal);
                viewDotNormal = viewDotNormal + viewDotNormal;
                float3 reflectDir = normWorldNormal * (-viewDotNormal) + (-objectView);

                // 计算一个垂直分量的因子（用于菲涅尔近似）
                float verticalFactor = dot(normWorldNormal.yz, float2(1.0, -0.439999998));
                verticalFactor = saturate(verticalFactor);

                // 采样 Cubemap
                float3 cubemapColor = texCUBElod(_SampleReflectedCubemap_996c0d7a9fa646acaab13bc9c71de387_Cube_1, float4(reflectDir, 0.0)).xyz;

                // === 第四部分：将反射颜色与基色混合 ===
                // Screen 混合的反向：2 * (1 - color * 0.15)
                float3 screenInv = (-cubemapColor) * 0.150000006 + float3(1.0, 1.0, 1.0);
                screenInv = screenInv + screenInv;

                // 菲涅尔效果：从边缘看反射更强
                float fresnelInv = (-verticalFactor) * 1.00999999 + 1.0;
                float fresnelBase = verticalFactor * 1.00999999;
                float3 reflectTinted = cubemapColor * fresnelBase;

                // 判断反射颜色是否超过阈值（用于混合模式切换）
                bool3 isAboveThreshold = (float3(3.33333325, 3.33333325, 3.33333325) >= cubemapColor);

                reflectTinted = reflectTinted * 0.300000012;
                float3 overlayDark = (-screenInv) * fresnelInv + float3(1.0, 1.0, 1.0);

                float3 selectBright;
                selectBright.x = isAboveThreshold.x ? 0.0 : 1.0;
                selectBright.y = isAboveThreshold.y ? 0.0 : 1.0;
                selectBright.z = isAboveThreshold.z ? 0.0 : 1.0;
                float3 selectDark;
                selectDark.x = isAboveThreshold.x ? 1.0 : 0.0;
                selectDark.y = isAboveThreshold.y ? 1.0 : 0.0;
                selectDark.z = isAboveThreshold.z ? 1.0 : 0.0;

                overlayDark = overlayDark * selectBright;
                float3 reflectionResult = reflectTinted * selectDark + overlayDark;

                // 增强对比度：x^5（五次方）
                float3 squared = reflectionResult * reflectionResult;
                float3 fifthPow = reflectionResult * squared; // x^3
                // 注意：原始代码是 x^3 * x^2 形式，等价于 x^5... 但实际是 x^3 然后 *6
                // 重新按原始逻辑：result = x * x^2 = x^3, then * 6
                float3 enhancedReflect = fifthPow * 6.0;

                // === 第五部分：Overlay 混合模式（光照 + 纹理）===
                // smoothstep 风格的光照插值
                float smoothLight = lightDot * -2.0 + 3.0;
                float lightSq = lightDot * lightDot;
                float overlayFactor = lightSq * smoothLight;
                float shadowFactor = (-smoothLight) * lightSq + 1.0;
                float highlightShift = overlayFactor * 2.0 + -1.0;

                // 采样颜色纹理
                float3 texColor = tex2D(_SampleTexture2D_fc9181a81b614b6ba6d6cbe6f6b778cb_Texture_1, i.uv.xy).xyz;

                // Overlay 混合模式的两种情况：
                // 当 overlayFactor < 0.5: 2 * base * blend
                // 当 overlayFactor >= 0.5: 1 - 2 * (1-base) * (1-blend) ~ sqrt-based
                float3 doubleColor = texColor + texColor;
                float3 darkOverlay = shadowFactor * doubleColor;
                float3 sqrtColor = sqrt(texColor);
                float3 brightOverlay = sqrtColor * highlightShift + darkOverlay;

                float invOverlay = 1.0 - overlayFactor * 2.0;
                float3 texSquared = texColor * texColor;
                texSquared = invOverlay * texSquared;
                float3 darkPath = doubleColor * overlayFactor + texSquared;

                bool isBright = (overlayFactor >= 0.5);
                float darkSelect = isBright ? 0.0 : 1.0;
                float brightSelect = isBright ? 1.0 : 0.0;
                darkPath = darkPath * darkSelect;
                float3 overlayResult = brightOverlay * brightSelect + darkPath;

                // 最终颜色调整
                overlayResult = (-texColor) + overlayResult;
                overlayResult = overlayResult * 0.469999999 + texColor;

                // 添加反射高光和色调偏移
                float3 finalColor = overlayResult + float3(0.0, enhancedReflect.y, 0.0);
                finalColor = finalColor + float3(enhancedReflect.x, -0.0399999991, enhancedReflect.z);

                return float4(finalColor, 1.0);
            }
            ENDCG
        }

        // ====================================================================
        // Pass 2: 阴影投射 Pass (ShadowCaster)
        // 用于阴影贴图渲染。由 Shader Graph 自动生成，即使是 Unlit 着色器也会包含。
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

            float4 _LightPositionRange;
            float4 unity_LightShadowBias;

            struct appdata {
                float3 vertex : POSITION;
            };

            struct v2f {
                float4 pos : SV_POSITION;
            };

            v2f vert(appdata v) {
                v2f o;
                float4 worldPos = mul(unity_ObjectToWorld, float4(v.vertex, 1.0));
                o.pos = mul(UNITY_MATRIX_VP, worldPos);
                return o;
            }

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

Shader "Shader Graphs/PowerCubeItem_CrownCover" {
    Properties {
        _LightDirection ("LightDirection", Vector) = (0,1,-1,0)
        [NoScaleOffset] _SampleReflectedCubemap_996c0d7a9fa646acaab13bc9c71de387_Cube_1 ("Cubemap", Cube) = "" {}
        [NoScaleOffset] _SampleTexture2D_fc9181a81b614b6ba6d6cbe6f6b778cb_Texture_1 ("Texture2D", 2D) = "white" {}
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

            uniform 	vec3 _WorldSpaceCameraPos;
            uniform 	vec4 unity_OrthoParams;
            uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
            uniform 	vec4 hlslcc_mtx4x4unity_WorldToObject[4];
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixV[4];
            uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
            attribute highp vec3 in_POSITION0;
            attribute highp vec3 in_NORMAL0;
            attribute highp vec4 in_TEXCOORD0;
            varying highp vec3 vs_INTERP0;
            varying highp vec4 vs_INTERP1;
            varying highp vec3 vs_INTERP2;
            vec3 u_xlat0;
            vec4 u_xlat1;
            float u_xlat6;
            bool u_xlatb6;
            void main()
            {
                u_xlat0.xyz = in_POSITION0.yyy * hlslcc_mtx4x4unity_ObjectToWorld[1].xyz;
                u_xlat0.xyz = hlslcc_mtx4x4unity_ObjectToWorld[0].xyz * in_POSITION0.xxx + u_xlat0.xyz;
                u_xlat0.xyz = hlslcc_mtx4x4unity_ObjectToWorld[2].xyz * in_POSITION0.zzz + u_xlat0.xyz;
                u_xlat0.xyz = u_xlat0.xyz + hlslcc_mtx4x4unity_ObjectToWorld[3].xyz;
                u_xlat1 = u_xlat0.yyyy * hlslcc_mtx4x4unity_MatrixVP[1];
                u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[0] * u_xlat0.xxxx + u_xlat1;
                u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[2] * u_xlat0.zzzz + u_xlat1;
                u_xlat0.xyz = (-u_xlat0.xyz) + _WorldSpaceCameraPos.xyz;
                gl_Position = u_xlat1 + hlslcc_mtx4x4unity_MatrixVP[3];
                u_xlat1.x = dot(in_NORMAL0.xyz, hlslcc_mtx4x4unity_WorldToObject[0].xyz);
                u_xlat1.y = dot(in_NORMAL0.xyz, hlslcc_mtx4x4unity_WorldToObject[1].xyz);
                u_xlat1.z = dot(in_NORMAL0.xyz, hlslcc_mtx4x4unity_WorldToObject[2].xyz);
                u_xlat6 = dot(u_xlat1.xyz, u_xlat1.xyz);
                u_xlat6 = max(u_xlat6, 1.17549435e-38);
                u_xlat6 = inversesqrt(u_xlat6);
                vs_INTERP0.xyz = vec3(u_xlat6) * u_xlat1.xyz;
                vs_INTERP1 = in_TEXCOORD0;
                u_xlatb6 = unity_OrthoParams.w==0.0;
                vs_INTERP2.x = (u_xlatb6) ? u_xlat0.x : hlslcc_mtx4x4unity_MatrixV[0].z;
                vs_INTERP2.y = (u_xlatb6) ? u_xlat0.y : hlslcc_mtx4x4unity_MatrixV[1].z;
                vs_INTERP2.z = (u_xlatb6) ? u_xlat0.z : hlslcc_mtx4x4unity_MatrixV[2].z;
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
            uniform 	vec4 hlslcc_mtx4x4unity_WorldToObject[4];
            uniform 	vec3 _LightDirection;
            uniform lowp samplerCube _SampleReflectedCubemap_996c0d7a9fa646acaab13bc9c71de387_Cube_1;
            uniform lowp sampler2D _SampleTexture2D_fc9181a81b614b6ba6d6cbe6f6b778cb_Texture_1;
            varying highp vec3 vs_INTERP0;
            varying highp vec4 vs_INTERP1;
            varying highp vec3 vs_INTERP2;
            #define SV_TARGET0 gl_FragData[0]
            vec4 u_xlat0;
            bvec3 u_xlatb0;
            vec4 u_xlat1;
            vec3 u_xlat2;
            lowp vec3 u_xlat10_2;
            vec3 u_xlat3;
            vec3 u_xlat4;
            vec3 u_xlat5;
            float u_xlat6;
            vec3 u_xlat7;
            vec3 u_xlat8;
            float u_xlat12;
            bool u_xlatb12;
            float u_xlat18;
            float u_xlat19;
            float u_xlat20;
            void main()
            {
                u_xlat0.x = dot(vs_INTERP2.xyz, vs_INTERP2.xyz);
                u_xlat0.x = inversesqrt(u_xlat0.x);
                u_xlat0.xyz = u_xlat0.xxx * vs_INTERP2.xyz;
                u_xlat1.xyz = u_xlat0.yyy * hlslcc_mtx4x4unity_WorldToObject[1].xyz;
                u_xlat0.xyw = hlslcc_mtx4x4unity_WorldToObject[0].xyz * u_xlat0.xxx + u_xlat1.xyz;
                u_xlat0.xyz = hlslcc_mtx4x4unity_WorldToObject[2].xyz * u_xlat0.zzz + u_xlat0.xyw;
                u_xlat18 = dot(u_xlat0.xyz, u_xlat0.xyz);
                u_xlat18 = inversesqrt(u_xlat18);
                u_xlat0.xyz = vec3(u_xlat18) * u_xlat0.xyz;
                u_xlat18 = dot(vs_INTERP0.xyz, vs_INTERP0.xyz);
                u_xlat18 = sqrt(u_xlat18);
                u_xlat18 = float(1.0) / u_xlat18;
                u_xlat1.xyz = vec3(u_xlat18) * vs_INTERP0.xyz;
                u_xlat2.x = dot(u_xlat1.xyz, hlslcc_mtx4x4unity_ObjectToWorld[0].xyz);
                u_xlat2.y = dot(u_xlat1.xyz, hlslcc_mtx4x4unity_ObjectToWorld[1].xyz);
                u_xlat2.z = dot(u_xlat1.xyz, hlslcc_mtx4x4unity_ObjectToWorld[2].xyz);
                u_xlat18 = dot(_LightDirection.xyz, u_xlat1.xyz);
                u_xlat18 = u_xlat18 + 0.230000004;
                u_xlat18 = u_xlat18 * 0.378787875;
                u_xlat18 = clamp(u_xlat18, 0.0, 1.0);
                u_xlat1.x = dot(u_xlat2.xyz, u_xlat2.xyz);
                u_xlat1.x = inversesqrt(u_xlat1.x);
                u_xlat1.xyz = u_xlat1.xxx * u_xlat2.xyz;
                u_xlat19 = dot((-u_xlat0.xyz), u_xlat1.xyz);
                u_xlat19 = u_xlat19 + u_xlat19;
                u_xlat0.xyz = u_xlat1.xyz * (-vec3(u_xlat19)) + (-u_xlat0.xyz);
                u_xlat1.x = dot(u_xlat1.yz, vec2(1.0, -0.439999998));
                u_xlat1.x = clamp(u_xlat1.x, 0.0, 1.0);
                u_xlat0.xyz = textureCube(_SampleReflectedCubemap_996c0d7a9fa646acaab13bc9c71de387_Cube_1, u_xlat0.xyz, 0.0).xyz;
                u_xlat7.xyz = (-u_xlat0.xyz) * vec3(0.150000006, 0.150000006, 0.150000006) + vec3(1.0, 1.0, 1.0);
                u_xlat7.xyz = u_xlat7.xyz + u_xlat7.xyz;
                u_xlat2.x = (-u_xlat1.x) * 1.00999999 + 1.0;
                u_xlat1.x = u_xlat1.x * 1.00999999;
                u_xlat8.xyz = u_xlat0.xyz * u_xlat1.xxx;
                u_xlatb0.xyz = greaterThanEqual(vec4(3.33333325, 3.33333325, 3.33333325, 0.0), u_xlat0.xyzx).xyz;
                u_xlat8.xyz = u_xlat8.xyz * vec3(0.300000012, 0.300000012, 0.300000012);
                u_xlat1.xyz = (-u_xlat7.xyz) * u_xlat2.xxx + vec3(1.0, 1.0, 1.0);
                u_xlat3.x = (u_xlatb0.x) ? float(0.0) : float(1.0);
                u_xlat3.y = (u_xlatb0.y) ? float(0.0) : float(1.0);
                u_xlat3.z = (u_xlatb0.z) ? float(0.0) : float(1.0);
                u_xlat0.x = u_xlatb0.x ? float(1.0) : 0.0;
                u_xlat0.y = u_xlatb0.y ? float(1.0) : 0.0;
                u_xlat0.z = u_xlatb0.z ? float(1.0) : 0.0;
            ;
                u_xlat1.xyz = u_xlat1.xyz * u_xlat3.xyz;
                u_xlat0.xyz = u_xlat8.xyz * u_xlat0.xyz + u_xlat1.xyz;
                u_xlat1.xyz = u_xlat0.xyz * u_xlat0.xyz;
                u_xlat0.xyz = u_xlat0.xyz * u_xlat1.xyz;
                u_xlat1.xyz = u_xlat0.xyz * vec3(6.0, 6.0, 6.0);
                u_xlat0.x = u_xlat18 * -2.0 + 3.0;
                u_xlat6 = u_xlat18 * u_xlat18;
                u_xlat12 = u_xlat6 * u_xlat0.x;
                u_xlat0.x = (-u_xlat0.x) * u_xlat6 + 1.0;
                u_xlat6 = u_xlat12 * 2.0 + -1.0;
                u_xlat10_2.xyz = texture2D(_SampleTexture2D_fc9181a81b614b6ba6d6cbe6f6b778cb_Texture_1, vs_INTERP1.xy).xyz;
                u_xlat3.xyz = u_xlat10_2.xyz + u_xlat10_2.xyz;
                u_xlat4.xyz = u_xlat0.xxx * u_xlat3.xyz;
                u_xlat5.xyz = sqrt(u_xlat10_2.xyz);
                u_xlat0.xyw = u_xlat5.xyz * vec3(u_xlat6) + u_xlat4.xyz;
                u_xlat20 = (-u_xlat12) * 2.0 + 1.0;
                u_xlat4.xyz = u_xlat10_2.xyz * u_xlat10_2.xyz;
                u_xlat4.xyz = vec3(u_xlat20) * u_xlat4.xyz;
                u_xlat3.xyz = u_xlat3.xyz * vec3(u_xlat12) + u_xlat4.xyz;
                u_xlatb12 = u_xlat12>=0.5;
                u_xlat20 = (u_xlatb12) ? 0.0 : 1.0;
                u_xlat12 = u_xlatb12 ? 1.0 : float(0.0);
                u_xlat3.xyz = u_xlat3.xyz * vec3(u_xlat20);
                u_xlat0.xyz = u_xlat0.xyw * vec3(u_xlat12) + u_xlat3.xyz;
                u_xlat0.xyz = (-u_xlat10_2.xyz) + u_xlat0.xyz;
                u_xlat0.xyz = u_xlat0.xyz * vec3(0.469999999, 0.469999999, 0.469999999) + u_xlat10_2.xyz;
                u_xlat1.w = 0.0;
                u_xlat0.xyz = u_xlat0.xyz + u_xlat1.wyw;
                u_xlat1.y = -0.0399999991;
                u_xlat0.xyz = u_xlat0.xyz + u_xlat1.xyz;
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
