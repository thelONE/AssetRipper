Shader "WaterCaustics/Caustics" {
	Properties {
		_MainTex ("Main Texture", 2D) = "" {}
		_Color ("Tint", Vector) = (1,1,1,1)
		_ShadowTex ("Cookie", 2D) = "" {}
		_DistTex ("Distort Texture", 2D) = "" {}
		_tileNum ("Tile Num", Float) = 10
		_WaveSpd ("Wave Speed", Range(0, 1)) = 0.15
		_Dspd ("dsp", Range(0, 1)) = 1
		_CustomTime ("Custom Time", Range(0, 1)) = 0
		_UseCustomTime ("Use CustomTime", Float) = 0
		_WaveDirection ("Wave Direction", Float) = 1
	}
	SubShader {
		Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
		Pass {
			Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
			Blend One One
			ZWrite Off
			ColorMask RGB
			GLSLPROGRAM
			#ifdef VERTEX
			#version 100
			
			uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
			uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
			uniform 	vec4 _DistTex_ST;
			uniform 	vec4 _Color;
			attribute highp vec4 in_POSITION0;
			attribute highp vec4 in_COLOR0;
			attribute highp vec2 in_TEXCOORD0;
			varying highp vec4 vs_COLOR0;
			varying highp vec2 vs_TEXCOORD1;
			varying highp vec4 vs_TEXCOORD0;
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
			    u_xlat0 = hlslcc_mtx4x4unity_MatrixVP[3] * u_xlat0.wwww + u_xlat1;
			    gl_Position = u_xlat0;
			    vs_TEXCOORD0 = u_xlat0;
			    vs_COLOR0 = in_COLOR0 * _Color;
			    vs_TEXCOORD1.xy = in_TEXCOORD0.xy * _DistTex_ST.xy + _DistTex_ST.zw;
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
			uniform 	float _WaveSpd;
			uniform 	float _Dspd;
			uniform 	float _CustomTime;
			uniform 	float _UseCustomTime;
			uniform 	float _WaveDirection;
			uniform 	float _tileNum;
			uniform lowp sampler2D _DistTex;
			uniform lowp sampler2D _ShadowTex;
			varying highp vec4 vs_COLOR0;
			varying highp vec2 vs_TEXCOORD1;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			lowp float u_xlat10_0;
			vec4 u_xlat1;
			lowp float u_xlat10_1;
			vec4 u_xlat2;
			lowp vec4 u_xlat10_2;
			vec3 u_xlat3;
			lowp vec4 u_xlat10_3;
			vec2 u_xlat4;
			lowp float u_xlat10_4;
			float u_xlat5;
			vec2 u_xlat6;
			lowp float u_xlat10_6;
			vec2 u_xlat8;
			void main()
			{
			    u_xlat0.y = float(0.0);
			    u_xlat8.y = float(0.0);
			    u_xlat1.x = _Time.x * _WaveDirection;
			    u_xlat5 = (-_WaveDirection) * _Time.x + _CustomTime;
			    u_xlat1.x = _UseCustomTime * u_xlat5 + u_xlat1.x;
			    u_xlat1.xy = u_xlat1.xx * vec2(_Dspd, _WaveSpd);
			    u_xlat0.x = u_xlat1.x * -5.5;
			    u_xlat0.xy = vs_TEXCOORD1.xy * vec2(20.0, 20.0) + u_xlat0.xy;
			    u_xlat10_0 = texture2D(_DistTex, u_xlat0.xy).x;
			    u_xlat8.x = (-u_xlat1.x);
			    u_xlat4.xy = vs_TEXCOORD1.xy * vec2(5.0, 5.0) + u_xlat8.xy;
			    u_xlat10_4 = texture2D(_DistTex, u_xlat4.xy).y;
			    u_xlat0.x = u_xlat10_0 * 0.200000003 + u_xlat10_4;
			    u_xlat1.z = 0.0;
			    u_xlat4.xy = vs_TEXCOORD1.xy * vec2(5.0, 5.0) + u_xlat1.xz;
			    u_xlat10_4 = texture2D(_DistTex, u_xlat4.xy).z;
			    u_xlat0.x = u_xlat10_4 * 2.0 + u_xlat0.x;
			    u_xlat4.xy = u_xlat0.xx * vec2(0.00600000005, 0.00600000005) + vs_TEXCOORD1.xy;
			    u_xlat0.x = u_xlat0.x * 0.600000024;
			    u_xlat0.x = u_xlat0.x;
			    u_xlat0.x = clamp(u_xlat0.x, 0.0, 1.0);
			    u_xlat0.x = u_xlat0.x * u_xlat0.x;
			    u_xlat0.x = u_xlat0.x * 1.10000002;
			    u_xlat0.x = min(u_xlat0.x, 1.0);
			    u_xlat2.x = u_xlat4.x * _tileNum + u_xlat1.y;
			    u_xlat2.z = u_xlat4.y * _tileNum;
			    u_xlat10_2 = texture2D(_ShadowTex, u_xlat2.xz);
			    u_xlat0 = u_xlat0.xxxx * u_xlat10_2;
			    u_xlat2.zw = vs_TEXCOORD1.yy * vec2(20.0, 5.0);
			    u_xlat3.xy = vs_TEXCOORD1.xx * vec2(20.0, 5.0);
			    u_xlat2.xy = u_xlat1.xx * vec2(5.19999981, 0.5) + u_xlat3.xy;
			    u_xlat3.x = u_xlat1.x * -0.5 + u_xlat3.y;
			    u_xlat2 = u_xlat2.xzyw + vec4(0.5, 0.0, 0.5, 0.0);
			    u_xlat10_2.x = texture2D(_DistTex, u_xlat2.xy).x;
			    u_xlat10_6 = texture2D(_DistTex, u_xlat2.zw).y;
			    u_xlat2.x = u_xlat10_2.x * 0.200000003 + u_xlat10_6;
			    u_xlat3.y = vs_TEXCOORD1.y * 5.0;
			    u_xlat6.xy = u_xlat3.xy + vec2(0.5, 0.0);
			    u_xlat10_6 = texture2D(_DistTex, u_xlat6.xy).z;
			    u_xlat2.x = u_xlat10_6 * 2.0 + u_xlat2.x;
			    u_xlat6.xy = u_xlat2.xx * vec2(0.00600000005, 0.00600000005) + vs_TEXCOORD1.xy;
			    u_xlat2.x = u_xlat2.x * 0.600000024;
			    u_xlat2.x = u_xlat2.x;
			    u_xlat2.x = clamp(u_xlat2.x, 0.0, 1.0);
			    u_xlat2.x = u_xlat2.x * u_xlat2.x;
			    u_xlat2.x = u_xlat2.x * 1.10000002;
			    u_xlat2.x = min(u_xlat2.x, 1.0);
			    u_xlat3.z = u_xlat6.y * _tileNum + u_xlat1.y;
			    u_xlat3.x = u_xlat6.x * _tileNum;
			    u_xlat6.xy = u_xlat3.xz + vec2(0.400000006, 0.0);
			    u_xlat10_3 = texture2D(_ShadowTex, u_xlat6.xy);
			    u_xlat2 = u_xlat10_3 * u_xlat2.xxxx + (-u_xlat0);
			    u_xlat1.w = u_xlat1.x * -2.0;
			    u_xlat1.xy = vs_TEXCOORD1.xy * vec2(5.0, 5.0) + u_xlat1.wz;
			    u_xlat10_1 = texture2D(_DistTex, u_xlat1.xy).w;
			    u_xlat1.x = u_xlat10_1 * u_xlat10_1;
			    u_xlat0 = u_xlat1.xxxx * u_xlat2 + u_xlat0;
			    SV_Target0 = u_xlat0 * vs_COLOR0;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
