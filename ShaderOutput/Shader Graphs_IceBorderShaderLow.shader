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
