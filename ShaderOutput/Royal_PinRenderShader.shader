Shader "Royal/PinRenderShader" {
	Properties {
		_MainTex ("Texture", 2D) = "white" {}
		_Resolution ("Resolution", Vector) = (512,512,0,0)
		_Depth ("Depth", Float) = 2
	}
	SubShader {
		Tags { "Queue" = "Transparent" "RenderType" = "Transparent" }
		LOD 100
		Pass {
			Tags { "Queue" = "Transparent" "RenderType" = "Transparent" }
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
			uniform 	vec2 _Resolution;
			uniform 	int _Depth;
			uniform lowp sampler2D _MainTex;
			varying highp vec2 vs_TEXCOORD0;
			#define SV_Target0 gl_FragData[0]
			vec2 u_xlat0;
			lowp float u_xlat10_0;
			mediump vec3 u_xlat16_1;
			int u_xlati2;
			vec2 u_xlat3;
			vec3 u_xlat4;
			mediump vec3 u_xlat16_4;
			vec2 u_xlat5;
			lowp vec3 u_xlat10_5;
			bool u_xlatb5;
			bool u_xlatb8;
			int u_xlati12;
			ivec2 u_xlati15;
			int u_xlati18;
			void main()
			{
			    u_xlat0.xy = vec2(0.200000003, 0.200000003) / _Resolution.xy;
			    u_xlati12 = 0 - _Depth;
			    u_xlat16_1.x = float(0.0);
			    u_xlat16_1.y = float(0.0);
			    u_xlat16_1.z = float(0.0);
			    u_xlati18 = 0;
			    for(int u_xlati_loop_1 = u_xlati12 ; _Depth>=u_xlati_loop_1 ; u_xlati_loop_1++)
			    {
			        u_xlat3.x = float(u_xlati_loop_1);
			        u_xlat16_4.xyz = u_xlat16_1.xyz;
			        u_xlati15.x = u_xlati18;
			        u_xlati15.y = u_xlati12;
			        for(int u_xlati_while_true_0 = 0 ; u_xlati_while_true_0 < 0x7FFF ; u_xlati_while_true_0++){
			            u_xlatb5 = _Depth<u_xlati15.y;
			            if(u_xlatb5){break;}
			            u_xlat3.y = float(u_xlati15.y);
			            u_xlat5.xy = u_xlat3.xy * u_xlat0.xy + vs_TEXCOORD0.xy;
			            u_xlat10_5.xyz = texture2D(_MainTex, u_xlat5.xy).xyz;
			            u_xlat4.xyz = u_xlat16_4.xyz + u_xlat10_5.xyz;
			            u_xlati15.xy = u_xlati15.xy + ivec2(1, 1);
			            u_xlat16_4.xyz = u_xlat4.xyz;
			        }
			        u_xlat16_1.xyz = u_xlat16_4.xyz;
			        u_xlati18 = u_xlati15.x;
			    }
			    u_xlat16_4.x = float(u_xlati18);
			    SV_Target0.xyz = u_xlat16_1.xyz / u_xlat16_4.xxx;
			    u_xlat10_0 = texture2D(_MainTex, vs_TEXCOORD0.xy).w;
			    SV_Target0.w = u_xlat10_0;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
