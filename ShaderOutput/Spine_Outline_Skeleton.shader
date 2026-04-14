Shader "Spine/Outline/Skeleton" {
	Properties {
		_Cutoff ("Shadow alpha cutoff", Range(0, 1)) = 0.1
		[NoScaleOffset] _MainTex ("Main Texture", 2D) = "black" {}
		[Toggle(_STRAIGHT_ALPHA_INPUT)] _StraightAlphaInput ("Straight Alpha Texture", Float) = 0
		[HideInInspector] _StencilRef ("Stencil Reference", Float) = 1
		[Enum(UnityEngine.Rendering.CompareFunction)] [HideInInspector] _StencilComp ("Stencil Comparison", Float) = 8
		[HideInInspector] _OutlineWidth ("Outline Width", Range(0, 8)) = 3
		[HideInInspector] _OutlineColor ("Outline Color", Vector) = (1,1,0,1)
		[HideInInspector] _OutlineReferenceTexWidth ("Reference Texture Width", Float) = 1024
		[HideInInspector] _ThresholdEnd ("Outline Threshold", Range(0, 1)) = 0.25
		[HideInInspector] _OutlineSmoothness ("Outline Smoothness", Range(0, 1)) = 1
		[MaterialToggle(_USE8NEIGHBOURHOOD_ON)] [HideInInspector] _Use8Neighbourhood ("Sample 8 Neighbours", Float) = 1
		[HideInInspector] _OutlineMipLevel ("Outline Mip Level", Range(0, 3)) = 0
	}
	SubShader {
		Tags { "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
		Pass {
			Name "Outline"
			Tags { "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
			Blend One OneMinusSrcAlpha
			ZWrite Off
			Cull Off
			Stencil {
				Comp Disabled
			}
			GLSLPROGRAM
			#ifdef VERTEX
			#version 100
			
			uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
			uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
			attribute highp vec4 in_POSITION0;
			attribute highp vec2 in_TEXCOORD0;
			attribute highp vec4 in_COLOR0;
			varying highp vec2 vs_TEXCOORD0;
			varying highp float vs_COLOR0;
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
			    vs_COLOR0 = in_COLOR0.w;
			    return;
			}
			
			#endif
			#ifdef FRAGMENT
			#version 100
			#ifdef GL_EXT_shader_texture_lod
			#extension GL_EXT_shader_texture_lod : enable
			#endif
			#if !defined(GL_EXT_shader_texture_lod)
			#define texture1DLodEXT texture1D
			#define texture2DLodEXT texture2D
			#define texture2DProjLodEXT texture2DProj
			#define texture3DLodEXT texture3D
			#define textureCubeLodEXT textureCube
			#endif
			
			#ifdef GL_FRAGMENT_PRECISION_HIGH
			    precision highp float;
			#else
			    precision mediump float;
			#endif
			precision highp int;
			uniform 	float _OutlineWidth;
			uniform 	vec4 _OutlineColor;
			uniform 	vec4 _MainTex_TexelSize;
			uniform 	float _ThresholdEnd;
			uniform 	float _OutlineSmoothness;
			uniform 	float _OutlineMipLevel;
			uniform 	int _OutlineReferenceTexWidth;
			uniform lowp sampler2D _MainTex;
			varying highp vec2 vs_TEXCOORD0;
			varying highp float vs_COLOR0;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			lowp float u_xlat10_0;
			vec3 u_xlat1;
			vec3 u_xlat2;
			float u_xlat3;
			lowp float u_xlat10_3;
			float u_xlat6;
			lowp float u_xlat10_6;
			lowp float u_xlat10_9;
			void main()
			{
			    u_xlat0.x = float(_OutlineReferenceTexWidth);
			    u_xlat0.x = u_xlat0.x * _MainTex_TexelSize.x;
			    u_xlat0.x = _OutlineWidth / u_xlat0.x;
			    u_xlat0.xy = u_xlat0.xx * _MainTex_TexelSize.xy;
			    u_xlat0.w = (-u_xlat0.y);
			    u_xlat1.xy = vs_TEXCOORD0.xy;
			    u_xlat1.z = _OutlineMipLevel;
			    u_xlat0.z = 0.0;
			    u_xlat2.xyz = u_xlat0.zwz + u_xlat1.xyz;
			    u_xlat10_9 = texture2DLodEXT(_MainTex, u_xlat2.xy, u_xlat2.z).w;
			    u_xlat2.xyz = u_xlat0.zyz + u_xlat1.xyz;
			    u_xlat10_3 = texture2DLodEXT(_MainTex, u_xlat2.xy, u_xlat2.z).w;
			    u_xlat3 = u_xlat10_9 + u_xlat10_3;
			    u_xlat2.xyz = u_xlat0.xzz * vec3(-1.0, 1.0, 1.0) + u_xlat1.xyz;
			    u_xlat0.xzw = u_xlat0.xzz + u_xlat1.xyz;
			    u_xlat10_0 = texture2DLodEXT(_MainTex, u_xlat0.xz, u_xlat0.w).w;
			    u_xlat10_6 = texture2DLodEXT(_MainTex, u_xlat2.xy, u_xlat2.z).w;
			    u_xlat3 = u_xlat10_6 + u_xlat3;
			    u_xlat0.x = u_xlat10_0 + u_xlat3;
			    u_xlat3 = (-_OutlineSmoothness) + 1.0;
			    u_xlat6 = u_xlat3 * _ThresholdEnd;
			    u_xlat3 = (-_ThresholdEnd) * u_xlat3 + _ThresholdEnd;
			    u_xlat0.x = u_xlat0.x * vs_COLOR0 + (-u_xlat6);
			    u_xlat0.x = u_xlat0.x / u_xlat3;
			    u_xlat0.x = clamp(u_xlat0.x, 0.0, 1.0);
			    u_xlat10_3 = texture2D(_MainTex, vs_TEXCOORD0.xy).w;
			    u_xlat0.x = (-u_xlat10_3) + u_xlat0.x;
			    SV_Target0 = u_xlat0.xxxx * _OutlineColor;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
		UsePass "Spine/Skeleton/NORMAL"
		UsePass "Spine/Skeleton/CASTER"
	}
	Fallback "Spine/Skeleton"
	CustomEditor "SpineShaderWithOutlineGUI"
}
