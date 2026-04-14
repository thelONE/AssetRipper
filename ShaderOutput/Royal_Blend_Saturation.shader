Shader "Royal/Blend/Saturation" {
	Properties {
		_MainTex ("Texture", 2D) = "" {}
		_Color ("Tint", Vector) = (1,1,1,1)
		_BlendColor ("Blend Color", Vector) = (1,1,1,1)
	}
	SubShader {
		Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
		Pass {
			Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
			Blend One OneMinusSrcAlpha
			ZWrite Off
			Cull Off
			GLSLPROGRAM
			#ifdef VERTEX
			#version 100
			
			uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
			uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
			uniform 	mediump vec4 _MainTex_ST;
			uniform 	mediump vec4 _Color;
			attribute highp vec4 in_POSITION0;
			attribute highp vec4 in_COLOR0;
			attribute highp vec2 in_TEXCOORD0;
			varying highp vec4 vs_COLOR0;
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
			    vs_COLOR0 = in_COLOR0 * _Color;
			    vs_TEXCOORD0.xy = in_TEXCOORD0.xy * _MainTex_ST.xy + _MainTex_ST.zw;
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
			uniform 	mediump vec4 _BlendColor;
			uniform lowp sampler2D _MainTex;
			varying highp vec4 vs_COLOR0;
			varying highp vec2 vs_TEXCOORD0;
			#define SV_Target0 gl_FragData[0]
			lowp vec4 u_xlat10_0;
			vec4 u_xlat1;
			mediump vec3 u_xlat16_2;
			mediump vec3 u_xlat16_3;
			mediump vec4 u_xlat16_4;
			bvec4 u_xlatb4;
			float u_xlat5;
			bvec3 u_xlatb5;
			mediump vec3 u_xlat16_6;
			mediump vec3 u_xlat16_9;
			mediump float u_xlat16_11;
			float u_xlat12;
			mediump float u_xlat16_13;
			mediump float u_xlat16_16;
			bool u_xlatb21;
			mediump float u_xlat16_23;
			mediump float u_xlat16_24;
			void main()
			{
			    u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy);
			    u_xlat1 = u_xlat10_0 * vs_COLOR0;
			    u_xlat16_2.x = max(u_xlat1.z, u_xlat1.y);
			    u_xlat16_2.x = max(u_xlat1.x, u_xlat16_2.x);
			    u_xlat16_9.x = min(u_xlat1.z, u_xlat1.y);
			    u_xlat16_9.x = min(u_xlat1.x, u_xlat16_9.x);
			    u_xlat16_16 = u_xlat16_9.x + u_xlat16_2.x;
			    u_xlat16_3.xyz = vec3(u_xlat16_16) * vec3(0.5, 0.5, 0.5);
			    u_xlat16_23 = max(_BlendColor.z, _BlendColor.y);
			    u_xlat16_23 = max(u_xlat16_23, _BlendColor.x);
			    u_xlat16_24 = min(_BlendColor.z, _BlendColor.y);
			    u_xlat16_24 = min(u_xlat16_24, _BlendColor.x);
			    u_xlat16_4.x = u_xlat16_23 + u_xlat16_24;
			    u_xlatb21 = u_xlat16_23==u_xlat16_24;
			    u_xlat16_11 = u_xlat16_23 + (-u_xlat16_24);
			    u_xlatb5.x = 1.0<u_xlat16_4.x;
			    u_xlat16_23 = (-u_xlat16_23) + (-u_xlat16_24);
			    u_xlat16_23 = u_xlat16_23 + 2.0;
			    u_xlat16_23 = u_xlat16_11 / u_xlat16_23;
			    u_xlat16_24 = u_xlat16_11 / u_xlat16_4.x;
			    u_xlat16_23 = (u_xlatb5.x) ? u_xlat16_23 : u_xlat16_24;
			    u_xlat16_23 = (u_xlatb21) ? 0.0 : u_xlat16_23;
			    u_xlatb21 = u_xlat16_23==0.0;
			    if(!u_xlatb21){
			        u_xlatb21 = u_xlat16_9.x==u_xlat16_2.x;
			        u_xlat16_2.x = (-u_xlat16_9.x) + u_xlat16_2.x;
			        u_xlatb4 = lessThan(u_xlat1.yzyz, u_xlat1.xxzy);
			        u_xlatb5.x = u_xlatb4.y && u_xlatb4.x;
			        u_xlat16_6.xyz = u_xlat10_0.yzx * vs_COLOR0.yzx + (-u_xlat1.zxy);
			        u_xlat16_6.xyz = u_xlat16_6.xyz / u_xlat16_2.xxx;
			        u_xlat12 = u_xlatb4.z ? 6.0 : float(0.0);
			        u_xlat16_2.x = u_xlat12 + u_xlat16_6.x;
			        u_xlat16_6.xy = u_xlat16_6.yz + vec2(2.0, 4.0);
			        u_xlat16_9.x = (u_xlatb4.w) ? u_xlat16_6.x : u_xlat16_6.y;
			        u_xlat16_2.x = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_9.x;
			        u_xlat5 = u_xlat16_2.x * 0.166666672;
			        u_xlat16_2.x = (u_xlatb21) ? 0.0 : u_xlat5;
			        u_xlatb21 = u_xlat16_16<1.0;
			        u_xlat16_9.x = u_xlat16_23 + 1.0;
			        u_xlat16_9.x = u_xlat16_9.x * u_xlat16_3.z;
			        u_xlat16_24 = u_xlat16_16 * 0.5 + u_xlat16_23;
			        u_xlat16_23 = (-u_xlat16_3.z) * u_xlat16_23 + u_xlat16_24;
			        u_xlat16_9.x = (u_xlatb21) ? u_xlat16_9.x : u_xlat16_23;
			        u_xlat16_16 = (-u_xlat16_9.x) + u_xlat16_16;
			        u_xlat16_4 = u_xlat16_2.xxxx + vec4(0.333333343, 1.33333337, 1.0, -0.333333343);
			        u_xlatb5.xy = lessThan(u_xlat16_4.xwxx, vec4(0.0, 0.0, 0.0, 0.0)).xy;
			        u_xlat16_23 = (u_xlatb5.x) ? u_xlat16_4.y : u_xlat16_4.x;
			        u_xlatb21 = 1.0<u_xlat16_23;
			        u_xlat16_24 = u_xlat16_23 + -1.0;
			        u_xlat16_23 = (u_xlatb21) ? u_xlat16_24 : u_xlat16_23;
			        u_xlat16_24 = (-u_xlat16_16) + u_xlat16_9.x;
			        u_xlat16_6.x = u_xlat16_24 * 6.0;
			        u_xlat16_13 = u_xlat16_6.x * u_xlat16_23 + u_xlat16_16;
			        u_xlatb21 = u_xlat16_23>=0.166666672;
			        u_xlatb5.xz = lessThan(vec4(u_xlat16_23), vec4(0.5, 0.0, 0.666666687, 0.0)).xz;
			        u_xlat16_23 = (-u_xlat16_23) + 0.666666687;
			        u_xlat16_23 = u_xlat16_23 * u_xlat16_24;
			        u_xlat16_23 = u_xlat16_23 * 6.0 + u_xlat16_16;
			        u_xlat16_23 = (u_xlatb5.z) ? u_xlat16_23 : u_xlat16_16;
			        u_xlat16_23 = (u_xlatb5.x) ? u_xlat16_9.x : u_xlat16_23;
			        u_xlat16_3.x = (u_xlatb21) ? u_xlat16_23 : u_xlat16_13;
			        u_xlatb21 = u_xlat16_2.x<0.0;
			        u_xlat16_23 = (u_xlatb21) ? u_xlat16_4.z : u_xlat16_2.x;
			        u_xlatb21 = 1.0<u_xlat16_23;
			        u_xlat16_13 = u_xlat16_23 + -1.0;
			        u_xlat16_23 = (u_xlatb21) ? u_xlat16_13 : u_xlat16_23;
			        u_xlat16_13 = u_xlat16_6.x * u_xlat16_23 + u_xlat16_16;
			        u_xlatb21 = u_xlat16_23>=0.166666672;
			        u_xlatb5.xz = lessThan(vec4(u_xlat16_23), vec4(0.5, 0.0, 0.666666687, 0.0)).xz;
			        u_xlat16_23 = (-u_xlat16_23) + 0.666666687;
			        u_xlat16_23 = u_xlat16_23 * u_xlat16_24;
			        u_xlat16_23 = u_xlat16_23 * 6.0 + u_xlat16_16;
			        u_xlat16_23 = (u_xlatb5.z) ? u_xlat16_23 : u_xlat16_16;
			        u_xlat16_23 = (u_xlatb5.x) ? u_xlat16_9.x : u_xlat16_23;
			        u_xlat16_3.y = (u_xlatb21) ? u_xlat16_23 : u_xlat16_13;
			        u_xlat16_2.x = u_xlat16_2.x + 0.666666627;
			        u_xlat16_2.x = (u_xlatb5.y) ? u_xlat16_2.x : u_xlat16_4.w;
			        u_xlatb21 = 1.0<u_xlat16_2.x;
			        u_xlat16_23 = u_xlat16_2.x + -1.0;
			        u_xlat16_2.x = (u_xlatb21) ? u_xlat16_23 : u_xlat16_2.x;
			        u_xlat16_23 = u_xlat16_6.x * u_xlat16_2.x + u_xlat16_16;
			        u_xlatb21 = u_xlat16_2.x>=0.166666672;
			        u_xlatb5.xy = lessThan(u_xlat16_2.xxxx, vec4(0.5, 0.666666687, 0.0, 0.0)).xy;
			        u_xlat16_2.x = (-u_xlat16_2.x) + 0.666666687;
			        u_xlat16_2.x = u_xlat16_2.x * u_xlat16_24;
			        u_xlat16_2.x = u_xlat16_2.x * 6.0 + u_xlat16_16;
			        u_xlat16_2.x = (u_xlatb5.y) ? u_xlat16_2.x : u_xlat16_16;
			        u_xlat16_2.x = (u_xlatb5.x) ? u_xlat16_9.x : u_xlat16_2.x;
			        u_xlat16_3.z = (u_xlatb21) ? u_xlat16_2.x : u_xlat16_23;
			    }
			    u_xlat16_2.x = _BlendColor.w * _BlendColor.w;
			    u_xlat16_9.xyz = (-u_xlat10_0.xyz) * vs_COLOR0.xyz + u_xlat16_3.xyz;
			    u_xlat16_2.xyz = u_xlat16_2.xxx * u_xlat16_9.xyz + u_xlat1.xyz;
			    SV_Target0.xyz = u_xlat1.www * u_xlat16_2.xyz;
			    SV_Target0.w = u_xlat1.w;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
	Fallback "Sprites/Default"
}
