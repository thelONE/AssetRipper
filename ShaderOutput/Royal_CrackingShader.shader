Shader "Royal/CrackingShader" {
	Properties {
		_FirstCracks ("First Cracks", 2D) = "white" {}
		_CrackThickness ("Crack Thickness", Range(-0.5, 0.2)) = 0.05
		_CrackReveal ("Crack Reveal", Float) = 0
		_CrackRevealStartTime ("_CrackRevealStartTime", Float) = 0
		_CryptexHeight ("Crack Height", Float) = 0
		_CryptexWidth ("Crack Width", Float) = 0
		_CrackStepCount ("Crack Step Count", Float) = 5
		_CrackAnimationDuration ("Crack Animation Duration", Float) = 0.6
		_CircleFade_PosX_1 ("_CircleFade_PosX_1", Range(-1, 2)) = 0.5
		_CircleFade_PosY_1 ("_CircleFade_PosY_1", Range(-1, 2)) = 0.5
		_CircleFade_Dist_1 ("_CircleFade_Dist_1", Range(0, 1)) = 0.02
		[HideInInspector] _StencilComp ("Stencil Comparison", Float) = 8
		[HideInInspector] _Stencil ("Stencil ID", Float) = 0
		[HideInInspector] _StencilOp ("Stencil Operation", Float) = 0
		[HideInInspector] _StencilWriteMask ("Stencil Write Mask", Float) = 255
		[HideInInspector] _StencilReadMask ("Stencil Read Mask", Float) = 255
		[HideInInspector] _ColorMask ("Color Mask", Float) = 15
	}
	SubShader {
		Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Quad" "Queue" = "Transparent" "RenderType" = "Transparent" }
		Pass {
			Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Quad" "Queue" = "Transparent" "RenderType" = "Transparent" }
			Blend SrcAlpha OneMinusSrcAlpha
			ZWrite Off
			GLSLPROGRAM
			#ifdef VERTEX
			#version 100
			
			uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
			uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
			attribute highp vec4 in_POSITION0;
			attribute highp vec2 in_TEXCOORD0;
			attribute highp vec4 in_COLOR0;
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
			uniform 	float _CircleFade_PosX_1;
			uniform 	float _CircleFade_PosY_1;
			uniform 	float _CircleFade_Dist_1;
			uniform 	int _CrackStepCount;
			uniform 	float _CrackAnimationDuration;
			uniform 	float _CrackRevealStartTime;
			uniform 	float _CryptexHeight;
			uniform 	float _CryptexWidth;
			uniform 	int _CrackReveal;
			uniform lowp sampler2D _FirstCracks;
			varying highp vec2 vs_TEXCOORD0;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			vec2 u_xlat1;
			bool u_xlatb1;
			vec4 u_xlat2;
			lowp vec4 u_xlat10_2;
			vec4 u_xlat3;
			vec4 u_xlat4;
			float u_xlat5;
			bool u_xlatb5;
			vec2 u_xlat6;
			float u_xlat10;
			bool u_xlatb10;
			float u_xlat12;
			float u_xlat15;
			float u_xlat16;
			float trunc(float x) { return sign(x)*floor(abs(x)); }
			vec2 trunc(vec2 x) { return sign(x)*floor(abs(x)); }
			vec3 trunc(vec3 x) { return sign(x)*floor(abs(x)); }
			vec4 trunc(vec4 x) { return sign(x)*floor(abs(x)); }
			
			void main()
			{
			    u_xlat0.x = float(_CrackStepCount);
			    u_xlat5 = _CrackAnimationDuration / u_xlat0.x;
			    u_xlat10 = u_xlat5 * 1.04999995;
			    u_xlat15 = _Time.y + (-_CrackRevealStartTime);
			    u_xlat15 = clamp(u_xlat15, 0.0, 1.0);
			    u_xlat1.x = u_xlat15 / u_xlat10;
			    u_xlat1.x = trunc(u_xlat1.x);
			    u_xlat10 = u_xlat10 * u_xlat1.x;
			    u_xlatb10 = u_xlat15>=u_xlat10;
			    u_xlat10 = u_xlatb10 ? 1.0 : float(0.0);
			    u_xlat6.x = max(_CryptexHeight, _CryptexWidth);
			    u_xlat6.xy = vec2(0.300000012, 0.75) / u_xlat6.xx;
			    u_xlat16 = (-u_xlat6.y) + 0.639999986;
			    u_xlat0.x = u_xlat16 / u_xlat0.x;
			    u_xlat10 = u_xlat0.x * u_xlat10;
			    u_xlat6.x = (-u_xlat6.x) + u_xlat6.y;
			    u_xlat10 = u_xlat10 * u_xlat1.x + u_xlat6.x;
			    u_xlat1.xy = (-vs_TEXCOORD0.xy) + vec2(_CircleFade_PosX_1, _CircleFade_PosY_1);
			    u_xlat1.x = dot(u_xlat1.xy, u_xlat1.xy);
			    u_xlat1.x = sqrt(u_xlat1.x);
			    u_xlat10 = (-u_xlat10) + u_xlat1.x;
			    u_xlat6.x = float(1.0) / _CircleFade_Dist_1;
			    u_xlat10 = u_xlat10 * u_xlat6.x;
			    u_xlat10 = clamp(u_xlat10, 0.0, 1.0);
			    u_xlat16 = u_xlat10 * -2.0 + 3.0;
			    u_xlat10 = u_xlat10 * u_xlat10;
			    u_xlat10 = (-u_xlat16) * u_xlat10 + 1.0;
			    u_xlat16 = (-_CryptexHeight) * 0.0454545468 + 0.5;
			    u_xlat2.x = vs_TEXCOORD0.y * _CryptexHeight;
			    u_xlat2.y = u_xlat2.x * 0.0909090936 + u_xlat16;
			    u_xlat16 = (-_CryptexWidth) * 0.055555556 + 0.5;
			    u_xlat12 = vs_TEXCOORD0.x * _CryptexWidth;
			    u_xlat2.x = u_xlat12 * 0.111111112 + u_xlat16;
			    u_xlat10_2 = texture2D(_FirstCracks, u_xlat2.xy);
			    u_xlat3.w = u_xlat10 * u_xlat10_2.w;
			    u_xlat3.xyz = u_xlat10_2.xyz;
			    u_xlat10 = float(_CrackReveal);
			    u_xlat4 = u_xlat3 * vec4(u_xlat10);
			    u_xlat4 = u_xlat4 * vec4(1.0, 1.0, 1.0, 2.0);
			    u_xlat16 = u_xlat15 / u_xlat5;
			    u_xlat16 = trunc(u_xlat16);
			    u_xlat5 = u_xlat5 * u_xlat16;
			    u_xlatb5 = u_xlat15>=u_xlat5;
			    u_xlat5 = u_xlatb5 ? 1.0 : float(0.0);
			    u_xlat0.x = u_xlat0.x * u_xlat5;
			    u_xlat0.x = u_xlat0.x * u_xlat16 + u_xlat6.y;
			    u_xlat0.x = (-u_xlat0.x) + u_xlat1.x;
			    u_xlat0.x = u_xlat6.x * u_xlat0.x;
			    u_xlat0.x = clamp(u_xlat0.x, 0.0, 1.0);
			    u_xlat5 = u_xlat0.x * -2.0 + 3.0;
			    u_xlat0.x = u_xlat0.x * u_xlat0.x;
			    u_xlat0.x = (-u_xlat5) * u_xlat0.x + 1.0;
			    u_xlat3.w = u_xlat0.x * u_xlat10_2.w;
			    u_xlat0 = vec4(u_xlat10) * u_xlat3;
			    u_xlatb1 = u_xlat0.w>=0.239999995;
			    u_xlat6.x = (u_xlatb1) ? 0.0 : 1.0;
			    u_xlat1.x = u_xlatb1 ? 1.0 : float(0.0);
			    u_xlat2 = u_xlat4 * u_xlat6.xxxx;
			    u_xlat0 = u_xlat1.xxxx * u_xlat0 + u_xlat2;
			    SV_Target0 = u_xlat0;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
