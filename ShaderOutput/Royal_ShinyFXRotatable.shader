Shader "Royal/ShinyFXRotatable" {
	Properties {
		[PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
		[PerRendererData] _ShinyFX_Pos_1 ("_ShinyFX_Pos_1", Range(0, 1)) = 0
		[PerRendererData] _AtlasUV ("_AtlasUV", Vector) = (0,1,0,1)
		_ShinyFX_Size_1 ("_ShinyFX_Size_1", Range(-1, 1)) = -0.1
		_ShinyFX_Smooth_1 ("_ShinyFX_Smooth_1", Range(0, 1)) = 0.25
		_ShinyFX_Intensity_1 ("_ShinyFX_Intensity_1", Range(0, 4)) = 1
		_ShinyFX_Speed_1 ("_ShinyFX_Speed_1", Range(0, 8)) = 1
		_SpriteFade ("SpriteFade", Range(0, 1)) = 1
		_ShineAngle ("_ShineAngle", Range(0, 360)) = 0
	}
	SubShader {
		Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
		Pass {
			Tags { "CanUseSpriteAtlas" = "true" "IgnoreProjector" = "true" "PreviewType" = "Plane" "Queue" = "Transparent" "RenderType" = "Transparent" }
			Blend SrcAlpha OneMinusSrcAlpha
			ZWrite Off
			Cull Off
			GLSLPROGRAM
			#ifdef VERTEX
			#version 100
			
			uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
			uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
			attribute highp vec4 in_POSITION0;
			attribute highp vec4 in_COLOR0;
			attribute highp vec2 in_TEXCOORD0;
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
			uniform 	vec4 _AtlasUV;
			uniform 	float _SpriteFade;
			uniform 	float _ShinyFX_Pos_1;
			uniform 	float _ShinyFX_Size_1;
			uniform 	float _ShinyFX_Smooth_1;
			uniform 	float _ShinyFX_Intensity_1;
			uniform 	float _ShineAngle;
			uniform lowp sampler2D _MainTex;
			varying highp vec2 vs_TEXCOORD0;
			varying highp vec4 vs_COLOR0;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			vec2 u_xlat1;
			lowp vec4 u_xlat10_1;
			float u_xlat2;
			vec2 u_xlat4;
			void main()
			{
			    u_xlat0.xy = vs_TEXCOORD0.xy + (-_AtlasUV.xz);
			    u_xlat4.xy = (-_AtlasUV.xz) + _AtlasUV.yw;
			    u_xlat0.xy = u_xlat0.xy / u_xlat4.xy;
			    u_xlat0.xy = u_xlat0.xy + vec2(-0.5, -0.5);
			    u_xlat4.x = _ShineAngle * 0.0174532924;
			    u_xlat1.x = cos(u_xlat4.x);
			    u_xlat1.y = sin((-u_xlat4.x));
			    u_xlat0.x = dot(u_xlat1.xy, u_xlat0.xy);
			    u_xlat0.x = u_xlat0.x + 0.5;
			    u_xlat2 = _ShinyFX_Pos_1 * 2.0 + -0.5;
			    u_xlat0.x = (-u_xlat0.x) + u_xlat2;
			    u_xlat2 = _ShinyFX_Smooth_1 + _ShinyFX_Size_1;
			    u_xlat0.x = (-u_xlat2) + abs(u_xlat0.x);
			    u_xlat2 = (-u_xlat2) + _ShinyFX_Size_1;
			    u_xlat2 = float(1.0) / u_xlat2;
			    u_xlat0.x = u_xlat2 * u_xlat0.x;
			    u_xlat0.x = clamp(u_xlat0.x, 0.0, 1.0);
			    u_xlat2 = u_xlat0.x * -2.0 + 3.0;
			    u_xlat0.x = u_xlat0.x * u_xlat0.x;
			    u_xlat0.x = u_xlat0.x * u_xlat2;
			    u_xlat10_1 = texture2D(_MainTex, vs_TEXCOORD0.xy);
			    u_xlat0.xyz = u_xlat0.xxx * vec3(_ShinyFX_Intensity_1) + u_xlat10_1.xyz;
			    u_xlat0.w = u_xlat10_1.w * _SpriteFade;
			    SV_Target0 = u_xlat0 * vs_COLOR0;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
