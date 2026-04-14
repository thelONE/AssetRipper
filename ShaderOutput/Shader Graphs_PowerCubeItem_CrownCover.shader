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
