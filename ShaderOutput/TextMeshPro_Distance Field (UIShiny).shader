Shader "TextMeshPro/Distance Field (UIShiny)" {
	Properties {
		_FaceTex ("Face Texture", 2D) = "white" {}
		_FaceUVSpeedX ("Face UV Speed X", Range(-5, 5)) = 0
		_FaceUVSpeedY ("Face UV Speed Y", Range(-5, 5)) = 0
		_FaceColor ("Face Color", Vector) = (1,1,1,1)
		_FaceDilate ("Face Dilate", Range(-1, 1)) = 0
		_OutlineColor ("Outline Color", Vector) = (0,0,0,1)
		_OutlineTex ("Outline Texture", 2D) = "white" {}
		_OutlineUVSpeedX ("Outline UV Speed X", Range(-5, 5)) = 0
		_OutlineUVSpeedY ("Outline UV Speed Y", Range(-5, 5)) = 0
		_OutlineWidth ("Outline Thickness", Range(0, 1)) = 0
		_OutlineSoftness ("Outline Softness", Range(-1, 1)) = 0
		_Bevel ("Bevel", Range(0, 1)) = 0.5
		_BevelOffset ("Bevel Offset", Range(-0.5, 0.5)) = 0
		_BevelWidth ("Bevel Width", Range(-0.5, 0.5)) = 0
		_BevelClamp ("Bevel Clamp", Range(0, 1)) = 0
		_BevelRoundness ("Bevel Roundness", Range(0, 1)) = 0
		_LightAngle ("Light Angle", Range(0, 6.2831855)) = 3.1416
		_SpecularColor ("Specular", Vector) = (1,1,1,1)
		_SpecularPower ("Specular", Range(0, 4)) = 2
		_Reflectivity ("Reflectivity", Range(5, 15)) = 10
		_Diffuse ("Diffuse", Range(0, 1)) = 0.5
		_Ambient ("Ambient", Range(1, 0)) = 0.5
		_BumpMap ("Normal map", 2D) = "bump" {}
		_BumpOutline ("Bump Outline", Range(0, 1)) = 0
		_BumpFace ("Bump Face", Range(0, 1)) = 0
		_ReflectFaceColor ("Reflection Color", Vector) = (0,0,0,1)
		_ReflectOutlineColor ("Reflection Color", Vector) = (0,0,0,1)
		_Cube ("Reflection Cubemap", Cube) = "black" {}
		_EnvMatrixRotation ("Texture Rotation", Vector) = (0,0,0,0)
		_UnderlayColor ("Border Color", Vector) = (0,0,0,0.5)
		_UnderlayOffsetX ("Border OffsetX", Range(-1, 1)) = 0
		_UnderlayOffsetY ("Border OffsetY", Range(-1, 1)) = 0
		_UnderlayDilate ("Border Dilate", Range(-1, 1)) = 0
		_UnderlaySoftness ("Border Softness", Range(0, 1)) = 0
		_GlowColor ("Color", Vector) = (0,1,0,0.5)
		_GlowOffset ("Offset", Range(-1, 1)) = 0
		_GlowInner ("Inner", Range(0, 1)) = 0.05
		_GlowOuter ("Outer", Range(0, 1)) = 0.05
		_GlowPower ("Falloff", Range(1, 0)) = 0.75
		_WeightNormal ("Weight Normal", Float) = 0
		_WeightBold ("Weight Bold", Float) = 0.5
		_ShaderFlags ("Flags", Float) = 0
		_ScaleRatioA ("Scale RatioA", Float) = 1
		_ScaleRatioB ("Scale RatioB", Float) = 1
		_ScaleRatioC ("Scale RatioC", Float) = 1
		_MainTex ("Font Atlas", 2D) = "white" {}
		_TextureWidth ("Texture Width", Float) = 512
		_TextureHeight ("Texture Height", Float) = 512
		_GradientScale ("Gradient Scale", Float) = 5
		_ScaleX ("Scale X", Float) = 1
		_ScaleY ("Scale Y", Float) = 1
		_PerspectiveFilter ("Perspective Correction", Range(0, 1)) = 0.875
		_VertexOffsetX ("Vertex OffsetX", Float) = 0
		_VertexOffsetY ("Vertex OffsetY", Float) = 0
		_MaskCoord ("Mask Coordinates", Vector) = (0,0,32767,32767)
		_ClipRect ("Clip Rect", Vector) = (-32767,-32767,32767,32767)
		_MaskSoftnessX ("Mask SoftnessX", Float) = 0
		_MaskSoftnessY ("Mask SoftnessY", Float) = 0
		_StencilComp ("Stencil Comparison", Float) = 8
		_Stencil ("Stencil ID", Float) = 0
		_StencilOp ("Stencil Operation", Float) = 0
		_StencilWriteMask ("Stencil Write Mask", Float) = 255
		_StencilReadMask ("Stencil Read Mask", Float) = 255
		_ColorMask ("Color Mask", Float) = 15
		_NoiseTex ("Noise Texture (A)", 2D) = "white" {}
	}
	SubShader {
		Tags { "IgnoreProjector" = "true" "Queue" = "Transparent" "RenderType" = "Transparent" }
		Pass {
			Tags { "IgnoreProjector" = "true" "Queue" = "Transparent" "RenderType" = "Transparent" }
			Blend One OneMinusSrcAlpha
			ZWrite Off
			Cull Off
			ColorMask 0
			Stencil {
				ReadMask 0
				WriteMask 0
				Comp Disabled
			}
			GLSLPROGRAM
			#ifdef VERTEX
			#version 100
			
			uniform 	vec3 _WorldSpaceCameraPos;
			uniform 	vec4 _ScreenParams;
			uniform 	vec4 hlslcc_mtx4x4unity_ObjectToWorld[4];
			uniform 	vec4 hlslcc_mtx4x4unity_WorldToObject[4];
			uniform 	vec4 hlslcc_mtx4x4glstate_matrix_projection[4];
			uniform 	vec4 hlslcc_mtx4x4unity_MatrixVP[4];
			uniform 	float _FaceDilate;
			uniform 	float _OutlineSoftness;
			uniform 	float _OutlineWidth;
			uniform 	vec4 hlslcc_mtx4x4_EnvMatrix[4];
			uniform 	mediump vec4 _UnderlayColor;
			uniform 	float _UnderlayOffsetX;
			uniform 	float _UnderlayOffsetY;
			uniform 	float _UnderlayDilate;
			uniform 	float _UnderlaySoftness;
			uniform 	float _WeightNormal;
			uniform 	float _WeightBold;
			uniform 	float _ScaleRatioA;
			uniform 	float _ScaleRatioC;
			uniform 	float _VertexOffsetX;
			uniform 	float _VertexOffsetY;
			uniform 	vec4 _ClipRect;
			uniform 	float _MaskSoftnessX;
			uniform 	float _MaskSoftnessY;
			uniform 	float _TextureWidth;
			uniform 	float _TextureHeight;
			uniform 	float _GradientScale;
			uniform 	float _ScaleX;
			uniform 	float _ScaleY;
			uniform 	float _PerspectiveFilter;
			uniform 	vec4 _FaceTex_ST;
			uniform 	vec4 _OutlineTex_ST;
			attribute highp vec4 in_POSITION0;
			attribute highp vec3 in_NORMAL0;
			attribute mediump vec4 in_COLOR0;
			attribute highp vec2 in_TEXCOORD0;
			attribute highp vec2 in_TEXCOORD1;
			attribute highp vec2 in_TEXCOORD2;
			varying mediump vec4 vs_COLOR0;
			varying highp vec2 vs_TEXCOORD0;
			varying mediump vec2 vs_TEXCOORD6;
			varying highp vec4 vs_TEXCOORD1;
			varying highp vec4 vs_TEXCOORD2;
			varying highp vec3 vs_TEXCOORD3;
			varying highp vec4 vs_TEXCOORD4;
			varying mediump vec4 vs_COLOR1;
			varying highp vec4 vs_TEXCOORD5;
			vec4 u_xlat0;
			bool u_xlatb0;
			vec4 u_xlat1;
			vec4 u_xlat2;
			vec4 u_xlat3;
			float u_xlat4;
			vec3 u_xlat6;
			vec2 u_xlat8;
			bool u_xlatb8;
			vec2 u_xlat9;
			float u_xlat12;
			bool u_xlatb12;
			float u_xlat13;
			void main()
			{
			    u_xlat0.xy = in_POSITION0.xy + vec2(_VertexOffsetX, _VertexOffsetY);
			    u_xlat1 = u_xlat0.yyyy * hlslcc_mtx4x4unity_ObjectToWorld[1];
			    u_xlat1 = hlslcc_mtx4x4unity_ObjectToWorld[0] * u_xlat0.xxxx + u_xlat1;
			    u_xlat1 = hlslcc_mtx4x4unity_ObjectToWorld[2] * in_POSITION0.zzzz + u_xlat1;
			    u_xlat2 = u_xlat1 + hlslcc_mtx4x4unity_ObjectToWorld[3];
			    u_xlat1.xyz = hlslcc_mtx4x4unity_ObjectToWorld[3].xyz * in_POSITION0.www + u_xlat1.xyz;
			    u_xlat1.xyz = (-u_xlat1.xyz) + _WorldSpaceCameraPos.xyz;
			    u_xlat3 = u_xlat2.yyyy * hlslcc_mtx4x4unity_MatrixVP[1];
			    u_xlat3 = hlslcc_mtx4x4unity_MatrixVP[0] * u_xlat2.xxxx + u_xlat3;
			    u_xlat3 = hlslcc_mtx4x4unity_MatrixVP[2] * u_xlat2.zzzz + u_xlat3;
			    u_xlat2 = hlslcc_mtx4x4unity_MatrixVP[3] * u_xlat2.wwww + u_xlat3;
			    gl_Position = u_xlat2;
			    vs_COLOR0 = in_COLOR0;
			    vs_TEXCOORD0.xy = in_TEXCOORD0.xy;
			    u_xlat2.x = dot(in_NORMAL0.xyz, hlslcc_mtx4x4unity_WorldToObject[0].xyz);
			    u_xlat2.y = dot(in_NORMAL0.xyz, hlslcc_mtx4x4unity_WorldToObject[1].xyz);
			    u_xlat2.z = dot(in_NORMAL0.xyz, hlslcc_mtx4x4unity_WorldToObject[2].xyz);
			    u_xlat8.x = dot(u_xlat2.xyz, u_xlat2.xyz);
			    u_xlat8.x = inversesqrt(u_xlat8.x);
			    u_xlat2.xyz = u_xlat8.xxx * u_xlat2.xyz;
			    u_xlat8.x = dot(u_xlat1.xyz, u_xlat1.xyz);
			    u_xlat8.x = inversesqrt(u_xlat8.x);
			    u_xlat3.xyz = u_xlat8.xxx * u_xlat1.xyz;
			    u_xlat8.x = dot(u_xlat2.xyz, u_xlat3.xyz);
			    u_xlat2.xy = _ScreenParams.yy * hlslcc_mtx4x4glstate_matrix_projection[1].xy;
			    u_xlat2.xy = hlslcc_mtx4x4glstate_matrix_projection[0].xy * _ScreenParams.xx + u_xlat2.xy;
			    u_xlat2.xy = abs(u_xlat2.xy) * vec2(_ScaleX, _ScaleY);
			    u_xlat2.xy = u_xlat2.ww / u_xlat2.xy;
			    u_xlat12 = dot(u_xlat2.xy, u_xlat2.xy);
			    u_xlat2.xy = vec2(_MaskSoftnessX, _MaskSoftnessY) * vec2(0.25, 0.25) + u_xlat2.xy;
			    vs_TEXCOORD2.zw = vec2(0.25, 0.25) / u_xlat2.xy;
			    u_xlat12 = inversesqrt(u_xlat12);
			    u_xlat13 = abs(in_TEXCOORD1.y) * _GradientScale;
			    u_xlat12 = u_xlat12 * u_xlat13;
			    u_xlat13 = u_xlat12 * 1.5;
			    u_xlat2.x = (-_PerspectiveFilter) + 1.0;
			    u_xlat2.x = abs(u_xlat13) * u_xlat2.x;
			    u_xlat12 = u_xlat12 * 1.5 + (-u_xlat2.x);
			    u_xlat8.x = abs(u_xlat8.x) * u_xlat12 + u_xlat2.x;
			    u_xlatb12 = hlslcc_mtx4x4glstate_matrix_projection[3].w==0.0;
			    u_xlat6.x = (u_xlatb12) ? u_xlat8.x : u_xlat13;
			    u_xlatb8 = 0.0>=in_TEXCOORD1.y;
			    u_xlat8.x = u_xlatb8 ? 1.0 : float(0.0);
			    u_xlat12 = (-_WeightNormal) + _WeightBold;
			    u_xlat8.x = u_xlat8.x * u_xlat12 + _WeightNormal;
			    u_xlat8.x = u_xlat8.x * 0.25 + _FaceDilate;
			    u_xlat8.x = u_xlat8.x * _ScaleRatioA;
			    u_xlat6.z = u_xlat8.x * 0.5;
			    vs_TEXCOORD1.yw = u_xlat6.xz;
			    u_xlat12 = 0.5 / u_xlat6.x;
			    u_xlat13 = (-_OutlineWidth) * _ScaleRatioA + 1.0;
			    u_xlat13 = (-_OutlineSoftness) * _ScaleRatioA + u_xlat13;
			    u_xlat13 = u_xlat13 * 0.5 + (-u_xlat12);
			    vs_TEXCOORD1.x = (-u_xlat8.x) * 0.5 + u_xlat13;
			    u_xlat8.x = (-u_xlat8.x) * 0.5 + 0.5;
			    vs_TEXCOORD1.z = u_xlat12 + u_xlat8.x;
			    u_xlat3 = max(_ClipRect, vec4(-2e+10, -2e+10, -2e+10, -2e+10));
			    u_xlat3 = min(u_xlat3, vec4(2e+10, 2e+10, 2e+10, 2e+10));
			    u_xlat0.xy = u_xlat0.xy * vec2(2.0, 2.0) + (-u_xlat3.xy);
			    vs_TEXCOORD2.xy = (-u_xlat3.zw) + u_xlat0.xy;
			    u_xlat0.xyw = u_xlat1.yyy * hlslcc_mtx4x4_EnvMatrix[1].xyz;
			    u_xlat0.xyw = hlslcc_mtx4x4_EnvMatrix[0].xyz * u_xlat1.xxx + u_xlat0.xyw;
			    vs_TEXCOORD3.xyz = hlslcc_mtx4x4_EnvMatrix[2].xyz * u_xlat1.zzz + u_xlat0.xyw;
			    u_xlat1 = vec4(_UnderlaySoftness, _UnderlayDilate, _UnderlayOffsetX, _UnderlayOffsetY) * vec4(vec4(_ScaleRatioC, _ScaleRatioC, _ScaleRatioC, _ScaleRatioC));
			    u_xlat0.x = u_xlat1.x * u_xlat6.x + 1.0;
			    u_xlat0.x = u_xlat6.x / u_xlat0.x;
			    u_xlat4 = u_xlat8.x * u_xlat0.x + -0.5;
			    u_xlat8.x = u_xlat0.x * u_xlat1.y;
			    u_xlat1.xy = (-u_xlat1.zw) * vec2(_GradientScale);
			    u_xlat1.xy = u_xlat1.xy / vec2(_TextureWidth, _TextureHeight);
			    vs_TEXCOORD4.xy = u_xlat1.xy + in_TEXCOORD0.xy;
			    vs_TEXCOORD4.z = u_xlat0.x;
			    vs_TEXCOORD4.w = (-u_xlat8.x) * 0.5 + u_xlat4;
			    u_xlat0.xyz = _UnderlayColor.www * _UnderlayColor.xyz;
			    vs_COLOR1.xyz = u_xlat0.xyz;
			    vs_COLOR1.w = _UnderlayColor.w;
			    u_xlat0.x = in_TEXCOORD1.x * 0.000244140625;
			    u_xlat8.x = floor(u_xlat0.x);
			    u_xlat8.y = (-u_xlat8.x) * 4096.0 + in_TEXCOORD1.x;
			    u_xlat0.xy = u_xlat8.xy * vec2(0.001953125, 0.001953125);
			    vs_TEXCOORD5.xy = u_xlat0.xy * _FaceTex_ST.xy + _FaceTex_ST.zw;
			    vs_TEXCOORD5.zw = u_xlat0.xy * _OutlineTex_ST.xy + _OutlineTex_ST.zw;
			    u_xlat0.xy = in_TEXCOORD2.xx * vec2(4096.0, 0.000244140625);
			    u_xlat4 = floor(u_xlat0.y);
			    u_xlatb0 = u_xlat0.x>=(-u_xlat0.x);
			    u_xlat0.xz = (bool(u_xlatb0)) ? vec2(4096.0, 0.000244140625) : vec2(-4096.0, -0.000244140625);
			    u_xlat12 = u_xlat4 * 4096.0;
			    u_xlatb12 = u_xlat12>=(-u_xlat12);
			    u_xlat1.xy = (bool(u_xlatb12)) ? vec2(4096.0, 0.000244140625) : vec2(-4096.0, -0.000244140625);
			    u_xlat4 = u_xlat4 * u_xlat1.y;
			    u_xlat4 = fract(u_xlat4);
			    u_xlat4 = u_xlat4 * u_xlat1.x;
			    u_xlat9.y = u_xlat4 * 0.000244200259;
			    u_xlat4 = u_xlat0.z * in_TEXCOORD2.x;
			    u_xlat4 = fract(u_xlat4);
			    u_xlat0.x = u_xlat4 * u_xlat0.x;
			    u_xlat9.x = u_xlat0.x * 0.000244200259;
			    vs_TEXCOORD6.xy = u_xlat9.xy;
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
			uniform 	float _FaceUVSpeedX;
			uniform 	float _FaceUVSpeedY;
			uniform 	mediump vec4 _FaceColor;
			uniform 	float _OutlineSoftness;
			uniform 	float _OutlineUVSpeedX;
			uniform 	float _OutlineUVSpeedY;
			uniform 	mediump vec4 _OutlineColor;
			uniform 	float _OutlineWidth;
			uniform 	float _ScaleRatioA;
			uniform lowp sampler2D _MainTex;
			uniform lowp sampler2D _FaceTex;
			uniform lowp sampler2D _OutlineTex;
			uniform lowp sampler2D _ParamTex;
			varying mediump vec4 vs_COLOR0;
			varying highp vec2 vs_TEXCOORD0;
			varying mediump vec2 vs_TEXCOORD6;
			varying highp vec4 vs_TEXCOORD1;
			varying highp vec4 vs_TEXCOORD4;
			varying mediump vec4 vs_COLOR1;
			varying highp vec4 vs_TEXCOORD5;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			mediump vec4 u_xlat16_0;
			lowp vec4 u_xlat10_0;
			mediump vec4 u_xlat16_1;
			vec4 u_xlat2;
			mediump vec4 u_xlat16_2;
			lowp vec4 u_xlat10_2;
			mediump vec3 u_xlat16_3;
			float u_xlat4;
			lowp vec4 u_xlat10_4;
			bool u_xlatb4;
			mediump vec3 u_xlat16_6;
			float u_xlat9;
			mediump float u_xlat16_11;
			void main()
			{
			    u_xlat0.x = _OutlineWidth * _ScaleRatioA;
			    u_xlat0.x = u_xlat0.x * vs_TEXCOORD1.y;
			    u_xlat16_1.x = min(u_xlat0.x, 1.0);
			    u_xlat16_6.x = u_xlat0.x * 0.5;
			    u_xlat16_1.x = sqrt(u_xlat16_1.x);
			    u_xlat10_0.x = texture2D(_MainTex, vs_TEXCOORD0.xy).w;
			    u_xlat0.x = (-u_xlat10_0.x) + vs_TEXCOORD1.z;
			    u_xlat16_11 = u_xlat0.x * vs_TEXCOORD1.y + u_xlat16_6.x;
			    u_xlat16_11 = clamp(u_xlat16_11, 0.0, 1.0);
			    u_xlat16_6.x = u_xlat0.x * vs_TEXCOORD1.y + (-u_xlat16_6.x);
			    u_xlat16_1.x = u_xlat16_1.x * u_xlat16_11;
			    u_xlat0.xy = vec2(_OutlineUVSpeedX, _OutlineUVSpeedY) * _Time.yy + vs_TEXCOORD5.zw;
			    u_xlat10_0 = texture2D(_OutlineTex, u_xlat0.xy);
			    u_xlat2 = u_xlat10_0 * _OutlineColor;
			    u_xlat16_3.xyz = vs_COLOR0.xyz * _FaceColor.xyz;
			    u_xlat0.xy = vec2(_FaceUVSpeedX, _FaceUVSpeedY) * _Time.yy + vs_TEXCOORD5.xy;
			    u_xlat10_4 = texture2D(_FaceTex, u_xlat0.xy);
			    u_xlat0.xyz = u_xlat16_3.xyz * u_xlat10_4.xyz;
			    u_xlat4 = u_xlat10_4.w * _FaceColor.w;
			    u_xlat16_3.xyz = u_xlat0.xyz * vec3(u_xlat4);
			    u_xlat16_2.xyz = u_xlat2.xyz * u_xlat2.www + (-u_xlat16_3.xyz);
			    u_xlat16_2.w = _OutlineColor.w * u_xlat10_0.w + (-u_xlat4);
			    u_xlat16_2 = u_xlat16_1.xxxx * u_xlat16_2;
			    u_xlat16_0.xyz = u_xlat0.xyz * vec3(u_xlat4) + u_xlat16_2.xyz;
			    u_xlat16_0.w = _FaceColor.w * u_xlat10_4.w + u_xlat16_2.w;
			    u_xlat4 = _OutlineSoftness * _ScaleRatioA;
			    u_xlat9 = u_xlat4 * vs_TEXCOORD1.y;
			    u_xlat16_1.x = u_xlat4 * vs_TEXCOORD1.y + 1.0;
			    u_xlat16_6.x = u_xlat9 * 0.5 + u_xlat16_6.x;
			    u_xlat16_1.x = u_xlat16_6.x / u_xlat16_1.x;
			    u_xlat16_1.x = clamp(u_xlat16_1.x, 0.0, 1.0);
			    u_xlat16_1.x = (-u_xlat16_1.x) + 1.0;
			    u_xlat16_2 = u_xlat16_0 * u_xlat16_1.xxxx;
			    u_xlat16_1.x = (-u_xlat16_0.w) * u_xlat16_1.x + 1.0;
			    u_xlat10_4.x = texture2D(_MainTex, vs_TEXCOORD4.xy).w;
			    u_xlat4 = u_xlat10_4.x * vs_TEXCOORD4.z + (-vs_TEXCOORD4.w);
			    u_xlat4 = clamp(u_xlat4, 0.0, 1.0);
			    u_xlat0 = vec4(u_xlat4) * vs_COLOR1;
			    u_xlat0 = u_xlat0 * u_xlat16_1.xxxx + u_xlat16_2;
			    u_xlat16_1.x = u_xlat0.w + -0.00100000005;
			    u_xlatb4 = u_xlat16_1.x<0.0;
			    if(u_xlatb4){discard;}
			    u_xlat16_1.x = float(0.25);
			    u_xlat16_1.z = float(0.75);
			    u_xlat16_1.yw = vs_TEXCOORD6.yy;
			    u_xlat10_2 = texture2D(_ParamTex, u_xlat16_1.xy);
			    u_xlat10_4.x = texture2D(_ParamTex, u_xlat16_1.zw).x;
			    u_xlat16_1.x = u_xlat10_2.x * 2.0 + -0.5;
			    u_xlat16_1.x = (-u_xlat16_1.x) + vs_TEXCOORD6.x;
			    u_xlat16_1.x = u_xlat16_1.x / u_xlat10_2.y;
			    u_xlat16_1.x = min(abs(u_xlat16_1.x), 1.0);
			    u_xlat16_1.x = (-u_xlat16_1.x) + 1.0;
			    u_xlat16_6.x = u_xlat10_2.z + u_xlat10_2.z;
			    u_xlat16_6.x = float(1.0) / u_xlat16_6.x;
			    u_xlat16_1.x = u_xlat16_6.x * u_xlat16_1.x;
			    u_xlat16_1.x = clamp(u_xlat16_1.x, 0.0, 1.0);
			    u_xlat16_6.x = u_xlat16_1.x * -2.0 + 3.0;
			    u_xlat16_1.x = u_xlat16_1.x * u_xlat16_1.x;
			    u_xlat16_1.x = u_xlat16_1.x * u_xlat16_6.x;
			    u_xlat16_1.x = u_xlat16_1.x * 0.5;
			    u_xlat16_1.x = u_xlat0.w * u_xlat16_1.x;
			    u_xlat16_1.x = u_xlat10_2.w * u_xlat16_1.x;
			    u_xlat16_6.xyz = u_xlat0.xyz * vec3(10.0, 10.0, 10.0) + vec3(-1.0, -1.0, -1.0);
			    u_xlat16_6.xyz = u_xlat10_4.xxx * u_xlat16_6.xyz + vec3(1.0, 1.0, 1.0);
			    u_xlat16_1.xyz = u_xlat16_1.xxx * u_xlat16_6.xyz + u_xlat0.xyz;
			    SV_Target0.w = u_xlat0.w * vs_COLOR0.w;
			    SV_Target0.xyz = u_xlat16_1.xyz * vs_COLOR0.www;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
	Fallback "TextMeshPro/Mobile/Distance Field (UIShiny)"
	CustomEditor "TMPro.EditorUtilities.TMP_SDFShaderGUI"
}
