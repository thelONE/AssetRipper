Shader "Royal/ParticleTextureBlend" {
	Properties {
		_TintColor ("Tint Color", Vector) = (0.5,0.5,0.5,0.5)
		_MainTex ("Particle Texture", 2D) = "white" {}
	}
	SubShader {
		Tags { "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
		Pass {
			Tags { "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
			Blend SrcAlpha OneMinusSrcAlpha
			ZWrite Off
			Cull Off
			ColorMask RGB
			GLSLPROGRAM
			#ifdef VERTEX
			#version 100
			
			uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
			uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
			uniform 	mediump vec4 _TintColor;
			uniform 	vec4 _MainTex_ST;
			attribute highp vec4 in_POSITION0;
			attribute mediump vec4 in_COLOR0;
			attribute highp vec4 in_TEXCOORD0;
			attribute highp float in_TEXCOORD1;
			varying mediump vec4 vs_COLOR0;
			varying highp vec2 vs_TEXCOORD0;
			highp  vec4 phase0_Output0_2;
			varying highp vec2 vs_TEXCOORD1;
			varying mediump float vs_TEXCOORD2;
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
			    vs_COLOR0 = in_COLOR0 * _TintColor;
			    phase0_Output0_2 = in_TEXCOORD0 * _MainTex_ST.xyxy + _MainTex_ST.zwzw;
			    vs_TEXCOORD2 = in_TEXCOORD1;
			vs_TEXCOORD0 = phase0_Output0_2.xy;
			vs_TEXCOORD1 = phase0_Output0_2.zw;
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
			uniform lowp sampler2D _MainTex;
			varying mediump vec4 vs_COLOR0;
			varying highp vec2 vs_TEXCOORD0;
			varying highp vec2 vs_TEXCOORD1;
			varying mediump float vs_TEXCOORD2;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			mediump vec4 u_xlat16_0;
			lowp vec4 u_xlat10_0;
			vec4 u_xlat1;
			lowp vec4 u_xlat10_1;
			void main()
			{
			    u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD1.xy);
			    u_xlat10_1 = texture2D(_MainTex, vs_TEXCOORD0.xy);
			    u_xlat16_0 = u_xlat10_0 + (-u_xlat10_1);
			    u_xlat16_0 = vec4(vs_TEXCOORD2) * u_xlat16_0 + u_xlat10_1;
			    u_xlat1 = vs_COLOR0 + vs_COLOR0;
			    u_xlat0 = u_xlat16_0 * u_xlat1;
			    SV_Target0 = u_xlat0;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
