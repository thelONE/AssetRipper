Shader "Royal/LaserTextureShader" {
	Properties {
		_InnerTex ("Inner Texture", 2D) = "white" {}
		_MainTex ("Main Texture", 2D) = "white" {}
		_OuterTex ("Outer Texture", 2D) = "white" {}
		_TileValue ("Tile Value", Float) = 20
		_InnerSpeed ("Inner Speed", Float) = 20
		_OuterSpeed ("Outer Speed", Float) = 20
		_MoveDuration ("Move Duration", Float) = 0.5
		_LaserStartTime ("Start Time", Float) = 0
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
			uniform 	vec4 _Time;
			uniform 	float _InnerSpeed;
			uniform 	float _OuterSpeed;
			uniform 	float _TileValue;
			uniform 	float _MoveDuration;
			uniform 	float _LaserStartTime;
			uniform lowp sampler2D _MainTex;
			uniform lowp sampler2D _InnerTex;
			uniform lowp sampler2D _OuterTex;
			varying highp vec2 vs_TEXCOORD0;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			mediump vec4 u_xlat16_1;
			lowp vec4 u_xlat10_1;
			vec3 u_xlat2;
			mediump vec4 u_xlat16_2;
			lowp vec4 u_xlat10_2;
			mediump vec4 u_xlat16_3;
			lowp vec4 u_xlat10_3;
			mediump float u_xlat16_4;
			bool u_xlatb10;
			void main()
			{
			    u_xlat0.x = _Time.y + (-_LaserStartTime);
			    u_xlat0.x = u_xlat0.x / _MoveDuration;
			    u_xlat0.x = u_xlat0.x + (-vs_TEXCOORD0.y);
			    u_xlat0.y = u_xlat0.x + 0.0299999993;
			    u_xlatb10 = u_xlat0.y<0.0;
			    if(u_xlatb10){discard;}
			    u_xlat0.x = vs_TEXCOORD0.x;
			    u_xlat10_1 = texture2D(_MainTex, u_xlat0.xy);
			    u_xlat0.x = u_xlat0.y * _TileValue;
			    u_xlat2.xy = _Time.yy * vec2(_InnerSpeed, _OuterSpeed) + u_xlat0.xx;
			    u_xlat0.x = u_xlat0.x * 25.0;
			    u_xlat0.x = clamp(u_xlat0.x, 0.0, 1.0);
			    u_xlat2.z = vs_TEXCOORD0.x;
			    u_xlat10_3 = texture2D(_InnerTex, u_xlat2.zx);
			    u_xlat10_2 = texture2D(_OuterTex, u_xlat2.zy);
			    u_xlat16_2 = u_xlat10_2.wwww * u_xlat10_2;
			    u_xlat16_4 = u_xlat10_3.w * 0.25;
			    u_xlat16_3.xyz = u_xlat10_3.xyz * vec3(u_xlat16_4);
			    u_xlat16_3.w = u_xlat16_4 * u_xlat16_4;
			    u_xlat16_1 = u_xlat10_1 * u_xlat10_1.wwww + u_xlat16_3;
			    u_xlat16_3 = (-u_xlat16_2) * vec4(1.20000005, 1.20000005, 1.20000005, 1.0) + u_xlat16_1;
			    u_xlat16_2 = u_xlat16_2 * vec4(1.20000005, 1.20000005, 1.20000005, 1.0);
			    u_xlat16_1 = u_xlat16_1.wwww * u_xlat16_3 + u_xlat16_2;
			    u_xlat16_1 = u_xlat16_1 * vec4(1.0, 1.0, 1.0, 1.20000005);
			    u_xlat0 = u_xlat0.xxxx * u_xlat16_1;
			    SV_Target0 = u_xlat0;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
