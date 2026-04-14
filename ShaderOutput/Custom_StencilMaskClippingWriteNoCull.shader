Shader "Custom/StencilMaskClippingWriteNoCull" {
	Properties {
		[PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
		[IntRange] _StencilRef ("Stencil Reference Value", Range(0, 255)) = 0
		_Cutoff ("Mask alpha cutoff", Range(0, 1)) = 0
	}
	SubShader {
		Tags { "Queue" = "Transparent" "RenderType" = "Opaque" }
		Pass {
			Tags { "Queue" = "Transparent" "RenderType" = "Opaque" }
			Blend Zero One
			ZWrite Off
			Cull Off
			Stencil {
				Pass IncrSat
			}
			GLSLPROGRAM
			#ifdef VERTEX
			#version 100
			
			uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
			uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
			attribute highp vec4 in_POSITION0;
			attribute mediump vec2 in_TEXCOORD0;
			varying mediump vec2 vs_TEXCOORD0;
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
			    vs_TEXCOORD0.xy = in_TEXCOORD0.xy;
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
			uniform 	mediump float _Cutoff;
			uniform lowp sampler2D _MainTex;
			varying mediump vec2 vs_TEXCOORD0;
			#define SV_TARGET0 gl_FragData[0]
			lowp float u_xlat10_0;
			bool u_xlatb0;
			mediump float u_xlat16_1;
			void main()
			{
			    u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy).w;
			    u_xlat16_1 = u_xlat10_0 + (-_Cutoff);
			    u_xlatb0 = u_xlat16_1<0.0;
			    if(u_xlatb0){discard;}
			    SV_TARGET0 = vec4(0.0, 0.0, 0.0, 0.0);
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
