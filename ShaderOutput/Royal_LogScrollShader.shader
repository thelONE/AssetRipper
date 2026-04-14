Shader "Royal/LogScrollShader" {
	Properties {
		_ScrollTexture ("Scroll Texture", 2D) = "white" {}
		_LogMask ("Log Mask", 2D) = "white" {}
		_Highlight ("Highlight", 2D) = "white" {}
		_HeadMask ("Head Mask", 2D) = "white" {}
		_HeadScrollMask ("Head Scroll Mask", 2D) = "white" {}
		_HeadShadow ("Head Shadow", 2D) = "white" {}
		_Width ("Width", Float) = 1
		_TurnEnabled ("_TurnEnabled", Float) = 0
		_StartTime ("_StartTime", Float) = 0
		_ShadowFadeOutEnabled ("_ShadowFadeOutEnabled", Float) = 0
		_ShadowFadeOutStartTime ("_ShadowFadeOutStartTime", Float) = 0
	}
	SubShader {
		Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Quad" "Queue" = "Transparent" "RenderType" = "Transparent" }
		Pass {
			Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Quad" "Queue" = "Transparent" "RenderType" = "Transparent" }
			Blend One OneMinusSrcAlpha
			ZWrite Off
			GLSLPROGRAM
			#ifdef VERTEX
			#version 100
			
			uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
			uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
			attribute highp vec4 in_POSITION0;
			attribute highp vec2 in_TEXCOORD0;
			varying highp vec2 vs_TEXCOORD0;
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
			uniform 	int _Width;
			uniform 	int _TurnEnabled;
			uniform 	float _StartTime;
			uniform 	int _ShadowFadeOutEnabled;
			uniform 	float _ShadowFadeOutStartTime;
			uniform lowp sampler2D _LogMask;
			uniform lowp sampler2D _HeadMask;
			uniform lowp sampler2D _Highlight;
			uniform lowp sampler2D _HeadShadow;
			uniform lowp sampler2D _HeadScrollMask;
			uniform lowp sampler2D _ScrollTexture;
			varying highp vec2 vs_TEXCOORD0;
			#define SV_Target0 gl_FragData[0]
			vec3 u_xlat0;
			mediump vec4 u_xlat16_0;
			lowp float u_xlat10_0;
			vec4 u_xlat1;
			lowp vec4 u_xlat10_1;
			bool u_xlatb1;
			mediump vec4 u_xlat16_2;
			lowp vec4 u_xlat10_2;
			vec2 u_xlat3;
			lowp vec4 u_xlat10_3;
			mediump vec3 u_xlat16_4;
			mediump vec3 u_xlat16_5;
			float u_xlat7;
			bool u_xlatb7;
			float u_xlat12;
			float u_xlat13;
			lowp float u_xlat10_13;
			float u_xlat18;
			lowp float u_xlat10_18;
			bool u_xlatb18;
			float u_xlat19;
			mediump float u_xlat16_22;
			void main()
			{
			    u_xlat0.xyz = vec3(ivec3(_TurnEnabled, _Width, _ShadowFadeOutEnabled));
			    u_xlat18 = 0.5 / u_xlat0.y;
			    u_xlat1.x = (-u_xlat18) + 1.0;
			    u_xlatb18 = u_xlat18>=vs_TEXCOORD0.x;
			    u_xlatb1 = vs_TEXCOORD0.x>=u_xlat1.x;
			    u_xlatb7 = u_xlatb18 || u_xlatb1;
			    u_xlat1.x = u_xlatb1 ? 1.0 : float(0.0);
			    u_xlat18 = u_xlatb18 ? 1.0 : float(0.0);
			    u_xlat18 = u_xlat18 * vs_TEXCOORD0.x;
			    u_xlat7 = (u_xlatb7) ? 0.0 : 0.5;
			    u_xlat18 = u_xlat18 * u_xlat0.y + u_xlat7;
			    u_xlat7 = vs_TEXCOORD0.x + -0.899999976;
			    u_xlat13 = (-u_xlat0.y) * 0.100000001 + 1.0;
			    u_xlat7 = u_xlat7 * u_xlat0.y + u_xlat13;
			    u_xlat1.x = u_xlat1.x * u_xlat7 + u_xlat18;
			    u_xlat1.z = vs_TEXCOORD0.y;
			    u_xlat10_2 = texture2D(_HeadShadow, u_xlat1.xz);
			    u_xlat10_18 = texture2D(_HeadMask, u_xlat1.xz).x;
			    u_xlat13 = _Time.y + (-_StartTime);
			    u_xlat13 = u_xlat13 * 1.60000002;
			    u_xlat13 = fract(u_xlat13);
			    u_xlat0.x = u_xlat0.x * u_xlat13;
			    u_xlat3.xy = vs_TEXCOORD0.yy * vec2(0.333333343, 0.434782624) + u_xlat0.xx;
			    u_xlat1.yw = u_xlat3.yx + vec2(0.289999992, 1.67999995);
			    u_xlat10_13 = texture2D(_HeadScrollMask, u_xlat1.xw).x;
			    u_xlat19 = u_xlat0.y * vs_TEXCOORD0.x;
			    u_xlat1.x = u_xlat19 * 0.25;
			    u_xlat10_1.xyw = texture2D(_ScrollTexture, u_xlat1.xy).xyz;
			    u_xlat10_3 = texture2D(_Highlight, vs_TEXCOORD0.xy);
			    u_xlat16_4.xyz = (-u_xlat10_1.xyw) + u_xlat10_3.xyz;
			    u_xlat16_4.xyz = u_xlat10_3.www * u_xlat16_4.xyz + u_xlat10_1.xyw;
			    u_xlat16_5.xyz = u_xlat10_2.xyz + (-u_xlat16_4.xyz);
			    u_xlat16_22 = u_xlat10_2.w * 1.20000005;
			    u_xlat1.x = _Time.y + (-_ShadowFadeOutStartTime);
			    u_xlat12 = u_xlat0.z * u_xlat1.x;
			    u_xlat12 = min(u_xlat12, 1.0);
			    u_xlat12 = (-u_xlat12) + 1.0;
			    u_xlat12 = u_xlat12 * 0.699999988 + 0.300000012;
			    u_xlat12 = u_xlat12 * u_xlat16_22;
			    u_xlat16_2.xyz = vec3(u_xlat12) * u_xlat16_5.xyz + u_xlat16_4.xyz;
			    u_xlat16_2.w = 1.0;
			    u_xlat12 = vs_TEXCOORD0.x * 0.0909090936;
			    u_xlat0.x = u_xlat12 * u_xlat0.y + u_xlat0.x;
			    u_xlat0.y = vs_TEXCOORD0.y;
			    u_xlat10_0 = texture2D(_LogMask, u_xlat0.xy).x;
			    u_xlat16_2 = vec4(u_xlat10_0) * u_xlat16_2;
			    u_xlat16_0 = vec4(u_xlat10_18) * u_xlat16_2;
			    SV_Target0 = vec4(u_xlat10_13) * u_xlat16_0;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
