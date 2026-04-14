Shader "Royal/PinItemFakeLightShader" {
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
			mediump vec3 u_xlat16_1;
			lowp vec4 u_xlat10_1;
			float u_xlat6;
			void main()
			{
			    u_xlat0.x = dot(vs_TEXCOORD1.xyz, hlslcc_mtx4x4unity_WorldToObject[0].xyz);
			    u_xlat0.y = dot(vs_TEXCOORD1.xyz, hlslcc_mtx4x4unity_WorldToObject[1].xyz);
			    u_xlat0.z = dot(vs_TEXCOORD1.xyz, hlslcc_mtx4x4unity_WorldToObject[2].xyz);
			    u_xlat6 = dot(u_xlat0.xyz, u_xlat0.xyz);
			    u_xlat6 = inversesqrt(u_xlat6);
			    u_xlat0.xyz = vec3(u_xlat6) * u_xlat0.xyz;
			    u_xlat16_1.x = dot(_DirectionalLightDir.xyz, _DirectionalLightDir.xyz);
			    u_xlat16_1.x = inversesqrt(u_xlat16_1.x);
			    u_xlat16_1.xyz = u_xlat16_1.xxx * _DirectionalLightDir.xyz;
			    u_xlat0.x = dot(u_xlat0.xyz, u_xlat16_1.xyz);
			    u_xlat0.x = max(u_xlat0.x, _Threshold);
			    u_xlat0.x = u_xlat0.x * _Intensity;
			    u_xlat16_1.xyz = _Color.xyz * _DirectionalLightColor.xyz;
			    u_xlat0.xyz = u_xlat0.xxx * u_xlat16_1.xyz;
			    u_xlat10_1 = texture2D(_MainTex, vs_TEXCOORD0.xy);
			    u_xlat10_1.xyz = u_xlat0.xyz * u_xlat10_1.xyz;
			    SV_Target0 = u_xlat10_1;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
