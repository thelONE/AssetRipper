Shader "Royal/Blend/Color" {
	Properties {
		_MainTex ("Texture", 2D) = "" {}
		_Color ("Tint", Vector) = (1,1,1,1)
		_OverlayColor ("Blend Color", Vector) = (1,1,1,1)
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
			attribute mediump vec2 in_TEXCOORD0;
			varying highp vec4 vs_COLOR0;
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
			uniform 	mediump vec4 _OverlayColor;
			uniform lowp sampler2D _MainTex;
			varying highp vec4 vs_COLOR0;
			varying mediump vec2 vs_TEXCOORD0;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			lowp vec4 u_xlat10_0;
			bool u_xlatb0;
			mediump float u_xlat16_1;
			mediump vec4 u_xlat16_2;
			mediump vec4 u_xlat16_3;
			bvec4 u_xlatb4;
			float u_xlat5;
			bvec2 u_xlatb5;
			mediump vec3 u_xlat16_6;
			mediump vec3 u_xlat16_7;
			mediump float u_xlat16_8;
			float u_xlat10;
			mediump float u_xlat16_12;
			mediump float u_xlat16_17;
			void main()
			{
			    u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy);
			    u_xlat0 = u_xlat10_0 * vs_COLOR0;
			    u_xlat16_1 = max(u_xlat0.z, u_xlat0.y);
			    u_xlat16_1 = max(u_xlat0.x, u_xlat16_1);
			    u_xlat16_6.x = min(u_xlat0.z, u_xlat0.y);
			    u_xlat16_6.x = min(u_xlat0.x, u_xlat16_6.x);
			    u_xlat16_1 = u_xlat16_6.x + u_xlat16_1;
			    u_xlat16_6.xyz = vec3(u_xlat16_1) * vec3(0.5, 0.5, 0.5);
			    u_xlat16_2.x = max(_OverlayColor.z, _OverlayColor.y);
			    u_xlat16_2.x = max(u_xlat16_2.x, _OverlayColor.x);
			    u_xlat16_7.x = min(_OverlayColor.z, _OverlayColor.y);
			    u_xlat16_7.x = min(u_xlat16_7.x, _OverlayColor.x);
			    u_xlat16_2.z = u_xlat16_7.x + u_xlat16_2.x;
			    u_xlatb0 = u_xlat16_7.x==u_xlat16_2.x;
			    u_xlat16_17 = (-u_xlat16_7.x) + u_xlat16_2.x;
			    u_xlatb5.x = 1.0<u_xlat16_2.z;
			    u_xlat16_2.x = (-u_xlat16_2.x) + (-u_xlat16_7.x);
			    u_xlat16_2.x = u_xlat16_2.x + 2.0;
			    u_xlat16_2.xy = vec2(u_xlat16_17) / u_xlat16_2.xz;
			    u_xlat16_2.x = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_2.y;
			    u_xlat16_3.x = (u_xlatb0) ? 0.0 : u_xlat16_2.x;
			    u_xlatb5.x = u_xlat16_3.x==0.0;
			    if(!u_xlatb5.x){
			        u_xlatb4 = lessThan(_OverlayColor.yzyz, _OverlayColor.xxzy);
			        u_xlatb5.x = u_xlatb4.y && u_xlatb4.x;
			        u_xlat16_2.xyz = (-_OverlayColor.zxy) + _OverlayColor.yzx;
			        u_xlat16_2.xyz = u_xlat16_2.xyz / vec3(u_xlat16_17);
			        u_xlat10 = u_xlatb4.z ? 6.0 : float(0.0);
			        u_xlat16_2.x = u_xlat10 + u_xlat16_2.x;
			        u_xlat16_7.xy = u_xlat16_2.yz + vec2(2.0, 4.0);
			        u_xlat16_7.x = (u_xlatb4.w) ? u_xlat16_7.x : u_xlat16_7.y;
			        u_xlat16_2.x = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_7.x;
			        u_xlat5 = u_xlat16_2.x * 0.166666672;
			        u_xlat16_3.yzw = (bool(u_xlatb0)) ? vec3(0.0, 0.0, 0.0) : vec3(u_xlat5);
			        u_xlatb0 = u_xlat16_1<1.0;
			        u_xlat16_2 = u_xlat16_3 + vec4(1.0, 0.333333343, 1.33333337, 1.0);
			        u_xlat16_2.x = u_xlat16_6.z * u_xlat16_2.x;
			        u_xlat16_8 = u_xlat16_1 * 0.5 + u_xlat16_3.x;
			        u_xlat16_3.x = (-u_xlat16_6.z) * u_xlat16_3.x + u_xlat16_8;
			        u_xlat16_2.x = (u_xlatb0) ? u_xlat16_2.x : u_xlat16_3.x;
			        u_xlat16_1 = u_xlat16_1 + (-u_xlat16_2.x);
			        u_xlatb0 = u_xlat16_2.y<0.0;
			        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_2.z : u_xlat16_2.y;
			        u_xlatb0 = 1.0<u_xlat16_7.x;
			        u_xlat16_12 = u_xlat16_7.x + -1.0;
			        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_12 : u_xlat16_7.x;
			        u_xlat16_12 = (-u_xlat16_1) + u_xlat16_2.x;
			        u_xlat16_3.x = u_xlat16_12 * 6.0;
			        u_xlat16_8 = u_xlat16_3.x * u_xlat16_7.x + u_xlat16_1;
			        u_xlatb0 = u_xlat16_7.x>=0.166666672;
			        u_xlatb5.xy = lessThan(u_xlat16_7.xxxx, vec4(0.5, 0.666666687, 0.0, 0.0)).xy;
			        u_xlat16_7.x = (-u_xlat16_7.x) + 0.666666687;
			        u_xlat16_7.x = u_xlat16_7.x * u_xlat16_12;
			        u_xlat16_7.x = u_xlat16_7.x * 6.0 + u_xlat16_1;
			        u_xlat16_7.x = (u_xlatb5.y) ? u_xlat16_7.x : u_xlat16_1;
			        u_xlat16_7.x = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_7.x;
			        u_xlat16_6.x = (u_xlatb0) ? u_xlat16_7.x : u_xlat16_8;
			        u_xlatb0 = u_xlat16_3.w<0.0;
			        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_2.w : u_xlat16_3.w;
			        u_xlatb0 = 1.0<u_xlat16_7.x;
			        u_xlat16_17 = u_xlat16_7.x + -1.0;
			        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_17 : u_xlat16_7.x;
			        u_xlat16_17 = u_xlat16_3.x * u_xlat16_7.x + u_xlat16_1;
			        u_xlatb0 = u_xlat16_7.x>=0.166666672;
			        u_xlatb5.xy = lessThan(u_xlat16_7.xxxx, vec4(0.5, 0.666666687, 0.0, 0.0)).xy;
			        u_xlat16_7.x = (-u_xlat16_7.x) + 0.666666687;
			        u_xlat16_7.x = u_xlat16_7.x * u_xlat16_12;
			        u_xlat16_7.x = u_xlat16_7.x * 6.0 + u_xlat16_1;
			        u_xlat16_7.x = (u_xlatb5.y) ? u_xlat16_7.x : u_xlat16_1;
			        u_xlat16_7.x = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_7.x;
			        u_xlat16_6.y = (u_xlatb0) ? u_xlat16_7.x : u_xlat16_17;
			        u_xlat16_7.xz = u_xlat16_3.ww + vec2(-0.333333343, 0.666666627);
			        u_xlatb0 = u_xlat16_7.x<0.0;
			        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_7.z : u_xlat16_7.x;
			        u_xlatb0 = 1.0<u_xlat16_7.x;
			        u_xlat16_17 = u_xlat16_7.x + -1.0;
			        u_xlat16_7.x = (u_xlatb0) ? u_xlat16_17 : u_xlat16_7.x;
			        u_xlat16_17 = u_xlat16_3.x * u_xlat16_7.x + u_xlat16_1;
			        u_xlatb0 = u_xlat16_7.x>=0.166666672;
			        u_xlatb5.xy = lessThan(u_xlat16_7.xxxx, vec4(0.5, 0.666666687, 0.0, 0.0)).xy;
			        u_xlat16_7.x = (-u_xlat16_7.x) + 0.666666687;
			        u_xlat16_7.x = u_xlat16_7.x * u_xlat16_12;
			        u_xlat16_7.x = u_xlat16_7.x * 6.0 + u_xlat16_1;
			        u_xlat16_1 = (u_xlatb5.y) ? u_xlat16_7.x : u_xlat16_1;
			        u_xlat16_1 = (u_xlatb5.x) ? u_xlat16_2.x : u_xlat16_1;
			        u_xlat16_6.z = (u_xlatb0) ? u_xlat16_1 : u_xlat16_17;
			    }
			    SV_Target0.xyz = u_xlat0.www * u_xlat16_6.xyz;
			    SV_Target0.w = u_xlat0.w;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
	Fallback "Sprites/Default"
}
