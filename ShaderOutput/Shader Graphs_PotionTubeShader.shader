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
