Shader "Royal/Shiny_Reflect" {
	Properties {
		_MainTex ("Base (RGB)", 2D) = "white" {}
		_Color ("_Color", Vector) = (1,1,1,1)
		_Distortion ("Distortion", Range(0, 1)) = 0
		_FalloffRange ("FalloffRange", Range(0, 10)) = 0
		_Intensity ("Intensity", Range(0, 1)) = 0
		_Transparency ("Transparency", Range(0, 1)) = 1
		_Interval ("Interval", Range(0, 10)) = 3
		_StartOffset ("StartOffset", Range(0, 5)) = 2.4
		_SpeedMultiplier ("SpeedMultiplier", Range(0, 10)) = 3
		_Alpha ("Alpha", Range(0, 1)) = 1
		_StencilComp ("Stencil Comparison", Float) = 8
		_Stencil ("Stencil ID", Float) = 0
		_StencilOp ("Stencil Operation", Float) = 0
		_StencilWriteMask ("Stencil Write Mask", Float) = 255
		_StencilReadMask ("Stencil Read Mask", Float) = 255
		_ColorMask ("Color Mask", Float) = 15
		[HideInInspector] _TimeOffset ("_TimeOffset", Float) = 0
		[HideInInspector] _Speed ("_Speed", Float) = 0
	}
	SubShader {
		Tags { "IgnoreProjector" = "true" "Queue" = "Transparent" "RenderType" = "Transparent" }
		Pass {
			Tags { "IgnoreProjector" = "true" "Queue" = "Transparent" "RenderType" = "Transparent" }
			Blend SrcAlpha OneMinusSrcAlpha
			ZWrite Off
			Cull Off
			Stencil {
				ReadMask 0
				WriteMask 0
				Comp Disabled
			}
			GLSLPROGRAM
			#ifdef VERTEX
			#version 100
			
			uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
			uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
			attribute highp vec4 in_POSITION0;
			attribute highp vec4 in_COLOR0;
			attribute highp vec2 in_TEXCOORD0;
			varying highp vec2 vs_TEXCOORD0;
			varying highp vec4 vs_COLOR0;
			vec4 u_xlat0;
			vec4 u_xlat1;
			void main()
			{
			    vs_TEXCOORD0.xy = in_TEXCOORD0.xy;
			    u_xlat0 = in_POSITION0.yyyy * hlslcc_mtx4x4unity_ObjectToWorld[1];
			    u_xlat0 = hlslcc_mtx4x4unity_ObjectToWorld[0] * in_POSITION0.xxxx + u_xlat0;
			    u_xlat0 = hlslcc_mtx4x4unity_ObjectToWorld[2] * in_POSITION0.zzzz + u_xlat0;
			    u_xlat0 = u_xlat0 + hlslcc_mtx4x4unity_ObjectToWorld[3];
			    u_xlat1 = u_xlat0.yyyy * hlslcc_mtx4x4unity_MatrixVP[1];
			    u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[0] * u_xlat0.xxxx + u_xlat1;
			    u_xlat1 = hlslcc_mtx4x4unity_MatrixVP[2] * u_xlat0.zzzz + u_xlat1;
			    gl_Position = hlslcc_mtx4x4unity_MatrixVP[3] * u_xlat0.wwww + u_xlat1;
			    vs_COLOR0 = in_COLOR0;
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
			uniform 	float _FalloffRange;
			uniform 	float _Intensity;
			uniform 	float _Transparency;
			uniform 	float _Alpha;
			uniform 	float _TimeOffset;
			uniform 	float _Speed;
			uniform 	float _Interval;
			uniform 	float _StartOffset;
			uniform 	float _SpeedMultiplier;
			uniform lowp sampler2D _MainTex;
			varying highp vec2 vs_TEXCOORD0;
			varying highp vec4 vs_COLOR0;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			vec4 u_xlat1;
			lowp vec4 u_xlat10_1;
			vec4 u_xlat2;
			float u_xlat3;
			bool u_xlatb3;
			float u_xlat6;
			void main()
			{
			    u_xlat0.x = _Time.y + (-_TimeOffset);
			    u_xlat0.x = u_xlat0.x * _SpeedMultiplier;
			    u_xlat0.x = u_xlat0.x * _Speed;
			    u_xlat0.x = u_xlat0.x / _Interval;
			    u_xlatb3 = u_xlat0.x>=(-u_xlat0.x);
			    u_xlat0.x = fract(abs(u_xlat0.x));
			    u_xlat0.x = (u_xlatb3) ? u_xlat0.x : (-u_xlat0.x);
			    u_xlat0.x = (-u_xlat0.x) * _Interval + _StartOffset;
			    u_xlat0.x = _FalloffRange * 0.5 + u_xlat0.x;
			    u_xlat3 = (-vs_TEXCOORD0.x) + vs_TEXCOORD0.y;
			    u_xlat3 = u_xlat3 + 1.0;
			    u_xlat3 = u_xlat3 * vs_COLOR0.x;
			    u_xlat10_1 = texture2D(_MainTex, vs_TEXCOORD0.xy);
			    u_xlat2 = u_xlat10_1 * vs_COLOR0;
			    u_xlat6 = dot(u_xlat2.xyz, vec3(0.298999995, 0.587000012, 0.114));
			    u_xlat3 = u_xlat3 * 0.5 + u_xlat6;
			    u_xlat0.x = (-u_xlat3) + u_xlat0.x;
			    u_xlat3 = float(1.0) / _FalloffRange;
			    u_xlat0.x = u_xlat3 * u_xlat0.x;
			    u_xlat0.x = clamp(u_xlat0.x, 0.0, 1.0);
			    u_xlat3 = u_xlat0.x * -2.0 + 3.0;
			    u_xlat0.x = u_xlat0.x * u_xlat0.x;
			    u_xlat6 = (-u_xlat3) * u_xlat0.x + 1.0;
			    u_xlat0.x = u_xlat3 * u_xlat0.x + (-u_xlat6);
			    u_xlat0.x = -abs(u_xlat0.x) + 1.0;
			    u_xlat0.x = abs(u_xlat0.x) * _Intensity;
			    u_xlat1.xyz = u_xlat10_1.xyz * vs_COLOR0.xyz + u_xlat0.xxx;
			    u_xlat3 = (-_Alpha) + 1.0;
			    u_xlat1.w = u_xlat3 * u_xlat2.w;
			    u_xlat0.w = u_xlat0.x * u_xlat1.w;
			    u_xlat0.x = float(1.0);
			    u_xlat0.y = float(1.0);
			    u_xlat0.z = float(1.0);
			    u_xlat0 = (-u_xlat1) + u_xlat0;
			    SV_Target0 = vec4(vec4(_Transparency, _Transparency, _Transparency, _Transparency)) * u_xlat0 + u_xlat1;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
	Fallback "Sprites/Default"
}
