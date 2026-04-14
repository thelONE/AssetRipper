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
