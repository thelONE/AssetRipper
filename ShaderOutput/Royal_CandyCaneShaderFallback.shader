Shader "Royal/CandyCaneShaderFallback" {
	Properties {
		[HideInInspector] _IsCurved ("Is Curved", Float) = 0
		[HideInInspector] _XFlip ("X Flip", Float) = 0
		[HideInInspector] _FlowSpeed ("Scroll Speed", Float) = 0
		[HideInInspector] _FlowDirection ("Flow Direction", Float) = 0
		[HideInInspector] _FlowRotation ("Flow Rotation", Float) = 0
		[HideInInspector] _TimeOffset ("Time Offset", Float) = 0
		[HideInInspector] _RelativeTimeOffset ("Relative Time Offset", Float) = 0
		[HideInInspector] _PreviousCellCurveData ("Previous Cell Corner Data", Float) = 0
		[HideInInspector] _NextCellCurveData ("Next Cell Corner Data", Float) = 0
		[HideInInspector] _TextureAtlas1 ("Texture Atlas 1", 2D) = "white" {}
		_Roundness ("Roundness", Range(0, 45)) = 10
		_SpeedScalar ("Speed Scalar", Range(-3, 3)) = 1
		_CornerToStraightBlend ("Blend Radial To Straight UVs", Range(0, 1)) = 0
		[NoScaleOffset] _HeadMask ("Head Mask Texture", 2D) = "white" {}
		[NoScaleOffset] _HeadInnerShadow ("Head Inner Shadow", 2D) = "white" {}
		[NoScaleOffset] _HeadOuterShadow ("Head Outer Shadow", 2D) = "white" {}
		_NoiseTex ("Noise Texture", 2D) = "white" {}
		_Highlight1NoiseBlendWeight ("Highlight 1 Noise Blend", Range(0, 1)) = 0
		_Highlight2NoiseBlendWeight ("Highlight 2 Noise Blend", Range(0, 1)) = 0
		[HideInInspector] _MyPathIndex ("My Path Index", Float) = 0
		[HideInInspector] _PathLength ("Path Length", Float) = 0
		[Toggle(FADEHIGHLIGHT)] _FadeHighlightEnabled ("Enable Fade", Float) = 1
		[HideInInspector] _NeighborData ("Neighbor Data", Vector) = (0,0,0,0)
		_HighlightFadeDistance ("Highlight Fade Distance", Vector) = (0,0,0,0)
		[Header(Highlight 1)] _HighlightColor1 ("Color", Vector) = (0,0,0,0)
		[Header(Vertical)] _HighlightData1Vertical ("Width1, Width2, X Offset, Max Alpha", Vector) = (0,0,0,0)
		[Header(Horizontal)] _HighlightData1Horizontal ("Width1, Width2, X Offset, Max Alpha", Vector) = (0,0,0,0)
		[Header(Highlight 2)] _HighlightColor2 ("Color", Vector) = (0,0,0,0)
		[Header(Vertical)] _HighlightData2Vertical ("Width1, Width2, X Offset, Max Alpha", Vector) = (0,0,0,0)
		[Header(Horizontal)] _HighlightData2Horizontal ("Width1, Width2, X Offset, Max Alpha", Vector) = (0,0,0,0)
		[Header(Inner Shadow)] _InnerShadowFadeDistance ("Inner Shadow Fade Distance", Float) = 0
		_InnerShadowData ("Width1, Width2, X Offset, Max Alpha", Vector) = (0,0,0,0)
		[Header(Bottom Shadow)] _BottomShadowData ("Width1, Width2, X Offset, Max Alpha", Vector) = (0,0,0,0)
		[Toggle(LOWEND)] _IsLowEnd ("Low End", Float) = 0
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
			uniform 	float _Roundness;
			uniform 	float _SpeedScalar;
			uniform 	float _CornerToStraightBlend;
			uniform 	float _FlowDirection;
			uniform 	float _FlowSpeed;
			uniform 	mediump float _XFlip;
			uniform 	int _IsCurved;
			uniform 	int _MyPathIndex;
			uniform 	mediump float _PathLength;
			uniform 	float _TimeOffset;
			uniform 	float _RelativeTimeOffset;
			uniform 	float _PreviousCellCurveData;
			uniform lowp sampler2D _TextureAtlas1;
			uniform lowp sampler2D _HeadInnerShadow;
			uniform lowp sampler2D _HeadMask;
			uniform lowp sampler2D _HeadOuterShadow;
			varying highp vec2 vs_TEXCOORD0;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			mediump vec2 u_xlat16_0;
			vec4 u_xlat1;
			mediump vec4 u_xlat16_1;
			lowp float u_xlat10_1;
			ivec3 u_xlati1;
			bool u_xlatb1;
			vec2 u_xlat2;
			mediump vec4 u_xlat16_2;
			lowp vec4 u_xlat10_2;
			int u_xlati2;
			bool u_xlatb2;
			mediump float u_xlat16_3;
			vec4 u_xlat4;
			lowp float u_xlat10_4;
			int u_xlati4;
			bool u_xlatb4;
			vec4 u_xlat5;
			mediump vec4 u_xlat16_5;
			lowp float u_xlat10_5;
			bool u_xlatb5;
			vec4 u_xlat6;
			mediump vec4 u_xlat16_6;
			bool u_xlatb6;
			vec4 u_xlat7;
			mediump vec4 u_xlat16_7;
			lowp vec4 u_xlat10_7;
			vec4 u_xlat8;
			mediump vec4 u_xlat16_8;
			lowp vec4 u_xlat10_8;
			vec4 u_xlat9;
			mediump vec4 u_xlat16_9;
			lowp vec4 u_xlat10_9;
			vec4 u_xlat10;
			vec4 u_xlat11;
			vec4 u_xlat12;
			vec4 u_xlat13;
			vec3 u_xlat14;
			mediump float u_xlat16_15;
			vec2 u_xlat17;
			lowp float u_xlat10_17;
			int u_xlati17;
			bvec2 u_xlatb17;
			float u_xlat18;
			bool u_xlatb18;
			mediump vec2 u_xlat16_19;
			float u_xlat20;
			int u_xlati20;
			float u_xlat21;
			bool u_xlatb21;
			vec2 u_xlat22;
			bool u_xlatb22;
			vec2 u_xlat23;
			bool u_xlatb23;
			float u_xlat24;
			bool u_xlatb24;
			float u_xlat26;
			bool u_xlatb26;
			mediump vec2 u_xlat16_32;
			float u_xlat33;
			bool u_xlatb33;
			float u_xlat34;
			int u_xlati34;
			bool u_xlatb34;
			mediump float u_xlat16_35;
			float u_xlat36;
			vec2 u_xlat37;
			bool u_xlatb37;
			float u_xlat38;
			vec2 u_xlat39;
			bool u_xlatb39;
			vec2 u_xlat40;
			float u_xlat42;
			mediump float u_xlat16_48;
			float u_xlat49;
			bool u_xlatb49;
			float u_xlat50;
			mediump float u_xlat16_51;
			float u_xlat52;
			bool u_xlatb52;
			float u_xlat53;
			bool u_xlatb53;
			float u_xlat54;
			float u_xlat55;
			bool u_xlatb56;
			float u_xlat58;
			bool u_xlatb58;
			const int BITWISE_BIT_COUNT = 32;
			int op_modi(int x, int y) { return x - y * (x / y); }
			ivec2 op_modi(ivec2 a, ivec2 b) { a.x = op_modi(a.x, b.x); a.y = op_modi(a.y, b.y); return a; }
			ivec3 op_modi(ivec3 a, ivec3 b) { a.x = op_modi(a.x, b.x); a.y = op_modi(a.y, b.y); a.z = op_modi(a.z, b.z); return a; }
			ivec4 op_modi(ivec4 a, ivec4 b) { a.x = op_modi(a.x, b.x); a.y = op_modi(a.y, b.y); a.z = op_modi(a.z, b.z); a.w = op_modi(a.w, b.w); return a; }
			
			int op_or(int a, int b) { int result = 0; int n = 1; for (int i = 0; i < BITWISE_BIT_COUNT; i++) { if ((op_modi(a, 2) != 0) || (op_modi(b, 2) != 0)) { result += n; } a = a / 2; b = b / 2; n = n * 2; if (!(a > 0 || b > 0)) { break; } } return result; }
			ivec2 op_or(ivec2 a, ivec2 b) { a.x = op_or(a.x, b.x); a.y = op_or(a.y, b.y); return a; }
			ivec3 op_or(ivec3 a, ivec3 b) { a.x = op_or(a.x, b.x); a.y = op_or(a.y, b.y); a.z = op_or(a.z, b.z); return a; }
			ivec4 op_or(ivec4 a, ivec4 b) { a.x = op_or(a.x, b.x); a.y = op_or(a.y, b.y); a.z = op_or(a.z, b.z); a.w = op_or(a.w, b.w); return a; }
			
			int op_and(int a, int b) { int result = 0; int n = 1; for (int i = 0; i < BITWISE_BIT_COUNT; i++) { if ((op_modi(a, 2) != 0) && (op_modi(b, 2) != 0)) { result += n; } a = a / 2; b = b / 2; n = n * 2; if (!(a > 0 && b > 0)) { break; } } return result; }
			ivec2 op_and(ivec2 a, ivec2 b) { a.x = op_and(a.x, b.x); a.y = op_and(a.y, b.y); return a; }
			ivec3 op_and(ivec3 a, ivec3 b) { a.x = op_and(a.x, b.x); a.y = op_and(a.y, b.y); a.z = op_and(a.z, b.z); return a; }
			ivec4 op_and(ivec4 a, ivec4 b) { a.x = op_and(a.x, b.x); a.y = op_and(a.y, b.y); a.z = op_and(a.z, b.z); a.w = op_and(a.w, b.w); return a; }
			
			void main()
			{
			    u_xlat16_0.xy = vec2(ivec2(_MyPathIndex, _IsCurved));
			    u_xlat16_32.x = _PathLength + -1.0;
			    u_xlatb1 = u_xlat16_32.x==u_xlat16_0.x;
			    u_xlati17 = int((u_xlat16_0.x==_PathLength) ? -1 : 0);
			    u_xlati1.z = op_or((int(u_xlatb1) * -1), u_xlati17);
			    u_xlatb49 = 0.0<_FlowSpeed;
			    u_xlatb2 = 0.0<_PreviousCellCurveData;
			    u_xlati2 = u_xlatb2 ? u_xlati17 : int(0);
			    u_xlatb18 = vec4(0.0, 0.0, 0.0, 0.0)!=vec4(u_xlat16_0.y);
			    u_xlatb1 = u_xlatb1 && u_xlatb18;
			    u_xlati1.x = op_or((int(u_xlatb1) * -1), u_xlati2);
			    u_xlat16_32.x = (u_xlati1.z != 0) ? float(1.0) : float(0.0);
			    u_xlat16_32.y = (u_xlati1.x != 0) ? float(1.0) : float(0.0);
			    u_xlat2.x = _Time.y + (-_TimeOffset);
			    u_xlat34 = u_xlat2.x * 3.33333325;
			    u_xlat34 = min(u_xlat34, 1.0);
			    u_xlat50 = u_xlat2.x + -0.300000012;
			    u_xlat50 = u_xlat50 * 5.0;
			    u_xlat50 = max(u_xlat50, 0.0);
			    u_xlat50 = u_xlat50 * 0.0700000003;
			    u_xlat34 = u_xlat34 * 0.430000007 + u_xlat50;
			    u_xlat16_3 = (-u_xlat16_0.x) + _PathLength;
			    u_xlat16_19.x = (u_xlatb49) ? (-u_xlat16_3) : 0.0;
			    u_xlat1.x = (u_xlati1.x != 0) ? 0.0 : u_xlat2.x;
			    u_xlat1.x = u_xlat34 * u_xlat16_32.y + u_xlat1.x;
			    u_xlat1.x = _FlowSpeed * u_xlat1.x + u_xlat16_19.x;
			    u_xlat16_48 = (u_xlatb49) ? 0.0 : 1.0;
			    u_xlat50 = _FlowSpeed * u_xlat34 + u_xlat16_48;
			    u_xlat16_19.xy = (int(u_xlati17) != 0) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
			    u_xlat4.x = u_xlat50 * u_xlat16_3;
			    u_xlat4.x = u_xlat16_19.y * u_xlat4.x + u_xlat16_19.x;
			    u_xlati20 = u_xlatb18 ? u_xlati1.z : int(0);
			    u_xlat36 = u_xlat2.x * _FlowDirection;
			    u_xlat2.x = _FlowSpeed * u_xlat2.x + u_xlat16_48;
			    u_xlat2.x = u_xlat2.x * 1.10000002;
			    u_xlat2.x = min(u_xlat2.x, 1.0);
			    u_xlat2.x = u_xlat2.x * -0.100000024 + 1.10000002;
			    u_xlat52 = u_xlat4.x * 0.100000024 + 1.0;
			    u_xlat52 = u_xlat16_19.y * u_xlat52;
			    u_xlat2.x = u_xlat16_19.x * u_xlat2.x + u_xlat52;
			    u_xlat16_3 = (-u_xlat16_0.y) + 1.0;
			    u_xlat2.x = u_xlat16_0.y * u_xlat2.x + u_xlat16_3;
			    u_xlat16_19.xy = (int(u_xlati20) != 0) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
			    u_xlat52 = (-_Roundness) + 11.0;
			    u_xlat52 = u_xlat4.x * u_xlat52 + _Roundness;
			    u_xlat52 = u_xlat16_19.x * u_xlat52;
			    u_xlat52 = u_xlat16_19.y * _Roundness + u_xlat52;
			    u_xlat5.x = (-vs_TEXCOORD0.x) + 1.0;
			    u_xlat16_51 = (-_XFlip) + 1.0;
			    u_xlat21 = u_xlat16_51 * vs_TEXCOORD0.x;
			    u_xlat21 = _XFlip * u_xlat5.x + u_xlat21;
			    u_xlat37.x = min(abs(u_xlat21), abs(vs_TEXCOORD0.y));
			    u_xlat53 = max(abs(u_xlat21), abs(vs_TEXCOORD0.y));
			    u_xlat53 = float(1.0) / u_xlat53;
			    u_xlat37.x = u_xlat53 * u_xlat37.x;
			    u_xlat53 = u_xlat37.x * u_xlat37.x;
			    u_xlat6.x = u_xlat53 * 0.0208350997 + -0.0851330012;
			    u_xlat6.x = u_xlat53 * u_xlat6.x + 0.180141002;
			    u_xlat6.x = u_xlat53 * u_xlat6.x + -0.330299497;
			    u_xlat53 = u_xlat53 * u_xlat6.x + 0.999866009;
			    u_xlat6.x = u_xlat53 * u_xlat37.x;
			    u_xlatb22 = abs(u_xlat21)<abs(vs_TEXCOORD0.y);
			    u_xlat6.x = u_xlat6.x * -2.0 + 1.57079637;
			    u_xlat6.x = u_xlatb22 ? u_xlat6.x : float(0.0);
			    u_xlat37.x = u_xlat37.x * u_xlat53 + u_xlat6.x;
			    u_xlatb53 = u_xlat21<(-u_xlat21);
			    u_xlat53 = u_xlatb53 ? -3.14159274 : float(0.0);
			    u_xlat37.x = u_xlat53 + u_xlat37.x;
			    u_xlat53 = min(u_xlat21, vs_TEXCOORD0.y);
			    u_xlat6.x = max(u_xlat21, vs_TEXCOORD0.y);
			    u_xlatb53 = u_xlat53<(-u_xlat53);
			    u_xlatb22 = u_xlat6.x>=(-u_xlat6.x);
			    u_xlatb53 = u_xlatb53 && u_xlatb22;
			    u_xlat37.x = (u_xlatb53) ? (-u_xlat37.x) : u_xlat37.x;
			    u_xlat37.xy = u_xlat37.xx * vec2(57.2957764, 0.5);
			    u_xlat22.x = (-u_xlat52) + 45.0;
			    u_xlat38 = u_xlat22.x * 0.0174532942;
			    u_xlat7.x = sin(u_xlat38);
			    u_xlat8.x = cos(u_xlat38);
			    u_xlat38 = u_xlat7.x / u_xlat8.x;
			    u_xlat54 = float(1.0) / u_xlat38;
			    u_xlat54 = u_xlat54 + -1.0;
			    u_xlat54 = u_xlat54 * u_xlat54 + -2.0;
			    u_xlat7.x = u_xlat21 + vs_TEXCOORD0.y;
			    u_xlat23.x = u_xlat7.x + u_xlat7.x;
			    u_xlat39.xy = vs_TEXCOORD0.yx * vs_TEXCOORD0.yx;
			    u_xlat39.x = (-u_xlat21) * u_xlat21 + (-u_xlat39.x);
			    u_xlat8.x = u_xlat54 * 4.0;
			    u_xlat39.x = u_xlat39.x * u_xlat8.x;
			    u_xlat23.x = u_xlat23.x * u_xlat23.x + (-u_xlat39.x);
			    u_xlat23.x = max(u_xlat23.x, 0.0);
			    u_xlat23.x = sqrt(u_xlat23.x);
			    u_xlat7.z = (-u_xlat7.x) * 2.0 + u_xlat23.x;
			    u_xlat54 = u_xlat54 + u_xlat54;
			    u_xlat7.x = (-u_xlat7.x) * 2.0 + (-u_xlat23.x);
			    u_xlat7.xz = u_xlat7.xz / vec2(u_xlat54);
			    u_xlat23.x = max(u_xlat7.x, u_xlat7.z);
			    u_xlatb24 = u_xlat52>=22.5;
			    u_xlat24 = u_xlatb24 ? 1.0 : float(0.0);
			    u_xlat7.x = min(u_xlat7.x, u_xlat7.z);
			    u_xlatb39 = 22.5>=u_xlat52;
			    u_xlat39.x = u_xlatb39 ? 1.0 : float(0.0);
			    u_xlat7.x = u_xlat39.x * u_xlat7.x;
			    u_xlat7.x = u_xlat23.x * u_xlat24 + u_xlat7.x;
			    u_xlat23.x = (-u_xlat38) + 1.0;
			    u_xlat38 = u_xlat23.x / u_xlat38;
			    u_xlatb23 = u_xlat37.x>=u_xlat22.x;
			    u_xlat52 = u_xlat52 + 45.0;
			    u_xlatb37 = u_xlat52>=u_xlat37.x;
			    u_xlatb37 = u_xlatb37 && u_xlatb23;
			    u_xlat23.x = (u_xlatb37) ? 0.0 : 1.0;
			    u_xlat37.x = u_xlatb37 ? 1.0 : float(0.0);
			    u_xlat7.x = u_xlat7.x * u_xlat38 + u_xlat7.x;
			    u_xlat37.x = u_xlat37.x * u_xlat7.x;
			    u_xlat37.x = u_xlat23.x * u_xlat6.x + u_xlat37.x;
			    u_xlatb6 = u_xlat37.x>=1.0;
			    u_xlat7.x = (u_xlatb6) ? 0.0 : 1.0;
			    u_xlat16_9.x = u_xlat16_51 + (-_XFlip);
			    u_xlatb23 = u_xlati17==0;
			    u_xlatb18 = u_xlatb18 && u_xlatb23;
			    u_xlat40.xy = bool(u_xlatb18) ? vec2(1.0, 1.26999998) : vec2(0.0, 0.0);
			    u_xlat23.x = u_xlat37.x * u_xlat40.x;
			    u_xlat18 = (u_xlatb18) ? 0.0 : 1.0;
			    u_xlat10.xy = vec2(u_xlat18) * vs_TEXCOORD0.xy;
			    u_xlat23.x = u_xlat23.x * u_xlat16_9.x + u_xlat10.x;
			    u_xlat53 = u_xlat40.x * u_xlat37.y + u_xlat10.y;
			    u_xlat18 = u_xlat18 + u_xlat40.y;
			    u_xlat9.w = u_xlat18 * u_xlat53;
			    u_xlatb56 = _PreviousCellCurveData==1.0;
			    u_xlatb26 = 0.0<abs(vs_TEXCOORD0.x);
			    u_xlat42 = u_xlatb26 ? 1.57079637 : float(0.0);
			    u_xlat58 = min(vs_TEXCOORD0.x, 0.0);
			    u_xlatb58 = u_xlat58<(-u_xlat58);
			    u_xlat26 = (u_xlatb26) ? -1.57079637 : -0.0;
			    u_xlat26 = (u_xlatb58) ? u_xlat26 : u_xlat42;
			    u_xlat11.zw = vec2(u_xlat26) * vec2(57.2957764, 0.63499999);
			    u_xlat26 = vs_TEXCOORD0.x + vs_TEXCOORD0.x;
			    u_xlat55 = (-u_xlat39.y) * u_xlat8.x;
			    u_xlat55 = u_xlat26 * u_xlat26 + (-u_xlat55);
			    u_xlat55 = max(u_xlat55, 0.0);
			    u_xlat55 = sqrt(u_xlat55);
			    u_xlat8.x = (-vs_TEXCOORD0.x) * 2.0 + u_xlat55;
			    u_xlat8.x = u_xlat8.x / u_xlat54;
			    u_xlat55 = (-vs_TEXCOORD0.x) * 2.0 + (-u_xlat55);
			    u_xlat54 = u_xlat55 / u_xlat54;
			    u_xlat55 = max(u_xlat54, u_xlat8.x);
			    u_xlat54 = min(u_xlat54, u_xlat8.x);
			    u_xlat54 = u_xlat39.x * u_xlat54;
			    u_xlat54 = u_xlat55 * u_xlat24 + u_xlat54;
			    u_xlatb22 = u_xlat11.z>=u_xlat22.x;
			    u_xlatb52 = u_xlat52>=u_xlat11.z;
			    u_xlatb52 = u_xlatb52 && u_xlatb22;
			    u_xlat22.x = max(vs_TEXCOORD0.x, 0.0);
			    u_xlat22.x = (u_xlatb52) ? 0.0 : u_xlat22.x;
			    u_xlat52 = u_xlatb52 ? 1.0 : float(0.0);
			    u_xlat38 = u_xlat54 * u_xlat38 + u_xlat54;
			    u_xlat11.y = u_xlat52 * u_xlat38 + u_xlat22.x;
			    u_xlat9.z = u_xlat40.x * u_xlat37.x + u_xlat10.x;
			    u_xlat52 = sqrt(_CornerToStraightBlend);
			    u_xlat37.x = _SpeedScalar * _FlowSpeed;
			    u_xlat22.x = _RelativeTimeOffset + -1.0;
			    u_xlat22.x = u_xlat22.x * _FlowDirection;
			    u_xlat36 = u_xlat36 * u_xlat37.x;
			    u_xlat36 = u_xlat22.x * _SpeedScalar + u_xlat36;
			    u_xlat36 = (-u_xlat52) + u_xlat36;
			    u_xlatb52 = 0.0>=u_xlat23.x;
			    u_xlat52 = u_xlatb52 ? 1.0 : float(0.0);
			    u_xlat9.x = u_xlat52 + u_xlat23.x;
			    u_xlatb52 = 0.0>=u_xlat21;
			    u_xlat52 = u_xlatb52 ? 1.0 : float(0.0);
			    u_xlat52 = u_xlat52 + u_xlat21;
			    u_xlat21 = vs_TEXCOORD0.y * 0.600000024;
			    u_xlat52 = u_xlat52 * 0.5 + u_xlat21;
			    u_xlat21 = max(u_xlat34, 0.0);
			    u_xlat52 = u_xlat52 + u_xlat21;
			    u_xlat37.x = u_xlat34 + -0.469999999;
			    u_xlat37.x = max(u_xlat37.x, 0.0);
			    u_xlat52 = u_xlat52 + u_xlat37.x;
			    u_xlat52 = u_xlat16_48 + u_xlat52;
			    u_xlat52 = clamp(u_xlat52, 0.0, 1.0);
			    u_xlat10 = (-u_xlat9.xwzw) + vs_TEXCOORD0.xyxy;
			    u_xlat22.xy = vec2(u_xlat52) * u_xlat10.xy;
			    u_xlat12 = u_xlat16_19.yyyy * u_xlat9.xwzw;
			    u_xlat4.xw = u_xlat4.xx + vec2(-0.550000012, -0.600000024);
			    u_xlat4.xw = u_xlat4.xw * vec2(2.22222233, 2.5);
			    u_xlat4.x = u_xlat4.x;
			    u_xlat4.x = clamp(u_xlat4.x, 0.0, 1.0);
			    u_xlat22.xy = u_xlat4.xx * u_xlat22.xy + u_xlat9.xw;
			    u_xlat22.xy = u_xlat16_19.xx * u_xlat22.xy + u_xlat12.xy;
			    u_xlat34 = u_xlat34 + u_xlat22.x;
			    u_xlat34 = u_xlat34 + 0.100000001;
			    u_xlat34 = u_xlat16_48 + u_xlat34;
			    u_xlat34 = clamp(u_xlat34, 0.0, 1.0);
			    u_xlat34 = u_xlat34 * u_xlat34;
			    u_xlat23.xy = (-u_xlat22.xy) + vs_TEXCOORD0.xy;
			    u_xlat23.xy = vec2(u_xlat34) * u_xlat23.xy;
			    u_xlatb34 = u_xlat16_0.x!=_PathLength;
			    u_xlat4.x = u_xlatb34 ? 1.0 : float(0.0);
			    u_xlat54 = float(op_and(u_xlati17, 1065353216));
			    u_xlat55 = u_xlat50 + -0.550000012;
			    u_xlat8.x = u_xlat55 * 2.22222233;
			    u_xlat24 = max(u_xlat8.x, 0.0);
			    u_xlat23.xy = vec2(u_xlat24) * u_xlat23.xy + u_xlat22.xy;
			    u_xlat23.xy = vec2(u_xlat54) * u_xlat23.xy;
			    u_xlat13.xy = u_xlat4.xx * u_xlat22.xy + u_xlat23.xy;
			    u_xlati4 = u_xlatb56 ? u_xlati17 : int(0);
			    if(u_xlati4 != 0) {
			        u_xlat4.x = u_xlat5.x * 0.600000024 + u_xlat21;
			        u_xlat4.x = u_xlat37.x + u_xlat4.x;
			        u_xlat4.x = u_xlat16_48 + u_xlat4.x;
			        u_xlat4.x = clamp(u_xlat4.x, 0.0, 1.0);
			        u_xlat10.x = 1.0;
			        u_xlat10.y = (-vs_TEXCOORD0.x) + 1.0;
			        u_xlat22.xy = (-u_xlat11.yw) + u_xlat10.xy;
			        u_xlat22.xy = u_xlat4.xx * u_xlat22.xy;
			        u_xlat8.x = u_xlat8.x;
			        u_xlat8.x = clamp(u_xlat8.x, 0.0, 1.0);
			        u_xlat14.xy = u_xlat8.xx * u_xlat22.xy + u_xlat11.yw;
			        u_xlat4.x = (-u_xlat36) + u_xlat14.y;
			        u_xlat5.x = u_xlat36 + -1.0;
			        u_xlat13.z = (-u_xlat5.x) + u_xlat13.y;
			        u_xlatb5 = 0.0<u_xlat55;
			        u_xlat14.z = u_xlat4.x + vs_TEXCOORD0.y;
			        u_xlat22.xy = (bool(u_xlatb5)) ? u_xlat14.xz : u_xlat13.xz;
			    } else {
			        u_xlatb4 = _PreviousCellCurveData==2.0;
			        u_xlati17 = u_xlatb4 ? u_xlati17 : int(0);
			        u_xlatb4 = 0.0>=u_xlat11.y;
			        u_xlat4.x = u_xlatb4 ? 1.0 : float(0.0);
			        u_xlat11.x = u_xlat4.x + u_xlat11.y;
			        u_xlat4.x = vs_TEXCOORD0.x * 0.600000024 + u_xlat21;
			        u_xlat4.x = u_xlat37.x + u_xlat4.x;
			        u_xlat4.x = u_xlat16_48 + u_xlat4.x;
			        u_xlat4.x = clamp(u_xlat4.x, 0.0, 1.0);
			        u_xlat5.x = 0.0;
			        u_xlat5.y = vs_TEXCOORD0.x;
			        u_xlat5.xy = (-u_xlat11.xw) + u_xlat5.xy;
			        u_xlat5.xy = u_xlat4.xx * u_xlat5.xy;
			        u_xlat8.x = u_xlat8.x;
			        u_xlat8.x = clamp(u_xlat8.x, 0.0, 1.0);
			        u_xlat5.xy = u_xlat8.xx * u_xlat5.xy + u_xlat11.xw;
			        u_xlat4.x = (-u_xlat36) + u_xlat5.y;
			        u_xlat21 = u_xlat36 + -1.0;
			        u_xlat13.w = (-u_xlat21) + u_xlat13.y;
			        u_xlatb21 = 0.0<u_xlat55;
			        u_xlat5.z = u_xlat4.x + vs_TEXCOORD0.y;
			        u_xlat5.xy = (bool(u_xlatb21)) ? u_xlat5.xz : u_xlat13.xw;
			        u_xlat13.y = (-u_xlat36) + u_xlat13.y;
			        u_xlat22.xy = (int(u_xlati17) != 0) ? u_xlat5.xy : u_xlat13.xy;
			    }
			    u_xlat10_8 = texture2D(_TextureAtlas1, u_xlat22.xy);
			    u_xlat16_8 = u_xlat10_8.wwww * u_xlat10_8;
			    u_xlat17.x = u_xlatb6 ? 1.0 : float(0.0);
			    u_xlat17.x = u_xlat16_3 * u_xlat17.x + u_xlat7.x;
			    u_xlat6 = u_xlat17.xxxx * u_xlat16_8;
			    u_xlat17.x = max(u_xlat4.w, 0.0);
			    u_xlat17.x = log2(u_xlat17.x);
			    u_xlat17.x = u_xlat17.x * 2.5;
			    u_xlat17.x = exp2(u_xlat17.x);
			    u_xlat4.xz = u_xlat17.xx * u_xlat10.zw + u_xlat9.zw;
			    u_xlat5.xy = u_xlat16_19.xx * u_xlat4.xz + u_xlat12.zw;
			    u_xlat4.x = u_xlat1.x + u_xlat5.y;
			    u_xlat5.z = u_xlat4.x + -0.00999999978;
			    u_xlat4.xz = (-u_xlat5.xz) + vec2(1.0, 1.0);
			    u_xlat10_7 = texture2D(_HeadInnerShadow, u_xlat4.xz);
			    u_xlat7 = u_xlat16_32.xxxx * u_xlat10_7;
			    u_xlat16_8 = u_xlat7.wwww * u_xlat7;
			    u_xlat16_48 = (-u_xlat7.w) * u_xlat7.w + 1.0;
			    u_xlat16_6 = u_xlat6 * vec4(u_xlat16_48) + u_xlat16_8;
			    u_xlati34 = u_xlatb34 ? u_xlati20 : int(0);
			    if(u_xlati34 != 0) {
			        u_xlat4.w = u_xlat53 * u_xlat18 + u_xlat1.x;
			        u_xlat4.xz = u_xlat9.zz;
			        u_xlat4.y = u_xlat4.w + -0.00999999978;
			        u_xlat4 = (-u_xlat4) + vec4(1.0, 1.0, 1.0, 1.0);
			        u_xlat10_7 = texture2D(_HeadInnerShadow, u_xlat4.xy);
			        u_xlat7 = u_xlat16_32.xxxx * u_xlat10_7;
			        u_xlat16_8 = u_xlat7.wwww * u_xlat7;
			        u_xlat16_48 = (-u_xlat7.w) * u_xlat7.w + 1.0;
			        u_xlat16_7 = u_xlat16_6 * vec4(u_xlat16_48) + u_xlat16_8;
			        u_xlat10_4 = texture2D(_HeadMask, u_xlat4.zw).x;
			        u_xlat16_48 = u_xlat10_4;
			        u_xlat16_48 = clamp(u_xlat16_48, 0.0, 1.0);
			        u_xlat16_15 = u_xlat16_48 * -2.0 + 3.0;
			        u_xlat16_48 = u_xlat16_48 * u_xlat16_48;
			        u_xlat16_48 = u_xlat16_48 * u_xlat16_15;
			        u_xlat6 = vec4(u_xlat16_48) * u_xlat16_7;
			        u_xlat16_6 = u_xlat6;
			    }
			    u_xlat4.x = (-u_xlat9.z) + 1.0;
			    u_xlat4.x = u_xlat4.x * _XFlip;
			    u_xlat9.y = u_xlat16_51 * u_xlat9.z + u_xlat4.x;
			    u_xlat4.xy = (-u_xlat9.yw) + vs_TEXCOORD0.xy;
			    u_xlat4.xy = u_xlat17.xx * u_xlat4.xy + u_xlat9.yw;
			    u_xlat4.xy = u_xlat16_19.xx * u_xlat4.xy;
			    u_xlat4.xz = u_xlat16_19.yy * u_xlat9.yw + u_xlat4.xy;
			    u_xlat17.x = u_xlat1.x + u_xlat4.z;
			    u_xlat4.w = u_xlat2.x * u_xlat17.x;
			    u_xlat5.xy = (-u_xlat4.xw) + vec2(1.0, 1.0);
			    u_xlat10_5 = texture2D(_HeadMask, u_xlat5.xy).x;
			    u_xlat16_48 = u_xlat10_5;
			    u_xlat16_48 = clamp(u_xlat16_48, 0.0, 1.0);
			    u_xlat16_19.x = u_xlat16_48 * -2.0 + 3.0;
			    u_xlat16_48 = u_xlat16_48 * u_xlat16_48;
			    u_xlat5.x = (-u_xlat16_19.x) * u_xlat16_48 + 1.0;
			    u_xlat33 = (u_xlati1.z != 0) ? 0.0 : u_xlat5.x;
			    u_xlat33 = u_xlat16_19.x * u_xlat16_48 + u_xlat33;
			    u_xlat6 = vec4(u_xlat33) * u_xlat16_6;
			    u_xlat17.x = u_xlat17.x + -0.00999999978;
			    u_xlat4.y = u_xlat17.x * u_xlat2.x + -0.143000007;
			    u_xlati17 = u_xlatb49 ? u_xlati34 : int(0);
			    if(u_xlati17 != 0) {
			        u_xlatb17.xy = greaterThanEqual(vec4(0.0, 0.5, 0.0, 0.0), u_xlat4.xzxx).xy;
			        u_xlat17.x = u_xlatb17.x ? float(1.0) : 0.0;
			        u_xlat17.y = u_xlatb17.y ? float(1.0) : 0.0;
			;
			        u_xlat4.x = u_xlat17.x + u_xlat4.x;
			        u_xlatb17.x = 0.5>=u_xlat9.x;
			        u_xlat17.x = u_xlatb17.x ? 1.0 : float(0.0);
			        u_xlatb49 = u_xlat9.x>=0.5;
			        u_xlat49 = (u_xlatb49) ? -1.0 : -0.0;
			        u_xlat17.x = u_xlat49 + u_xlat17.x;
			        u_xlat5.x = u_xlat17.x * 0.0199999996 + u_xlat9.x;
			        u_xlatb17.x = 0.5>=u_xlat4.x;
			        u_xlat17.x = u_xlatb17.x ? 1.0 : float(0.0);
			        u_xlatb49 = u_xlat4.x>=0.5;
			        u_xlat49 = (u_xlatb49) ? -1.0 : -0.0;
			        u_xlat17.x = u_xlat49 + u_xlat17.x;
			        u_xlat10.xy = (-u_xlat4.xy) + vec2(1.0, 1.0);
			        u_xlat10_7 = texture2D(_HeadOuterShadow, u_xlat10.xy);
			        u_xlat7 = u_xlat16_32.xxxx * u_xlat10_7;
			        u_xlat4.xy = u_xlat17.xx * vec2(0.150000006, 0.0199999996) + u_xlat4.xx;
			        u_xlatb17.x = u_xlat4.z>=0.5;
			        u_xlat17.x = (u_xlatb17.x) ? -1.0 : -0.0;
			        u_xlat17.x = u_xlat17.x + u_xlat17.y;
			        u_xlat17.x = u_xlat17.x * 0.150000006 + u_xlat4.z;
			        u_xlat17.x = u_xlat1.x + u_xlat17.x;
			        u_xlat4.z = u_xlat2.x * u_xlat17.x;
			        u_xlat8 = (-u_xlat4.xzyw) + vec4(1.0, 1.0, 1.0, 1.0);
			        u_xlat10_17 = texture2D(_HeadMask, u_xlat8.xy).x;
			        u_xlat16_48 = u_xlat10_17;
			        u_xlat16_48 = clamp(u_xlat16_48, 0.0, 1.0);
			        u_xlat16_19.x = u_xlat16_48 * -2.0 + 3.0;
			        u_xlat16_48 = u_xlat16_48 * u_xlat16_48;
			        u_xlat16_48 = u_xlat16_48 * u_xlat16_19.x;
			        u_xlat10_17 = texture2D(_HeadMask, u_xlat8.zw).x;
			        u_xlat16_19.x = u_xlat10_17;
			        u_xlat16_19.x = clamp(u_xlat16_19.x, 0.0, 1.0);
			        u_xlat16_35 = u_xlat16_19.x * -2.0 + 3.0;
			        u_xlat16_19.x = u_xlat16_19.x * u_xlat16_19.x;
			        u_xlat16_19.x = u_xlat16_19.x * u_xlat16_35;
			        u_xlat8 = u_xlat16_19.xxxx * u_xlat7;
			        u_xlat5.y = u_xlat53 * u_xlat18 + u_xlat1.x;
			        u_xlat9.y = u_xlat5.y + -0.153000012;
			        u_xlat1.xz = (-u_xlat9.xy) + vec2(1.0, 1.0);
			        u_xlat10_9 = texture2D(_HeadOuterShadow, u_xlat1.xz);
			        u_xlat9 = u_xlat16_32.xxxx * u_xlat10_9;
			        u_xlat1.xz = (-u_xlat5.xy) + vec2(1.0, 1.0);
			        u_xlat10_1 = texture2D(_HeadMask, u_xlat1.xz).x;
			        u_xlat16_19.x = u_xlat10_1;
			        u_xlat16_19.x = clamp(u_xlat16_19.x, 0.0, 1.0);
			        u_xlat16_35 = u_xlat16_19.x * -2.0 + 3.0;
			        u_xlat16_19.x = u_xlat16_19.x * u_xlat16_19.x;
			        u_xlat16_19.x = u_xlat16_19.x * u_xlat16_35;
			        u_xlat5 = u_xlat16_19.xxxx * u_xlat9;
			        u_xlat16_9.xyz = u_xlat8.xyz * u_xlat5.xyz;
			        u_xlat16_9.w = max(u_xlat5.w, u_xlat8.w);
			        u_xlat16_19.x = min(u_xlat5.w, u_xlat8.w);
			        u_xlatb33 = 0.0500000007>=u_xlat16_19.x;
			        u_xlat16_19.xy = (bool(u_xlatb33)) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
			        u_xlat16_5 = vec4(u_xlat10_17) * u_xlat5;
			        u_xlat16_1 = u_xlat8 * vec4(u_xlat10_1) + u_xlat16_5;
			        u_xlat16_5 = u_xlat16_9 * u_xlat16_19.yyyy;
			        u_xlat16_1 = u_xlat16_19.xxxx * u_xlat16_1 + u_xlat16_5;
			        u_xlat2.x = u_xlat50 + -0.980000019;
			        u_xlat2.x = u_xlat2.x * 50.0;
			        u_xlat2.x = max(u_xlat2.x, 0.0);
			        u_xlat5 = u_xlat7 * vec4(u_xlat16_48) + (-u_xlat16_1);
			        u_xlat1 = u_xlat2.xxxx * u_xlat5 + u_xlat16_1;
			        u_xlat16_1 = u_xlat1;
			    } else {
			        u_xlat2.xy = (-u_xlat4.xy) + vec2(1.0, 1.0);
			        u_xlat10_2 = texture2D(_HeadOuterShadow, u_xlat2.xy);
			        u_xlat1 = u_xlat16_32.xxxx * u_xlat10_2;
			        u_xlat16_1 = u_xlat1;
			    }
			    u_xlat16_2 = u_xlat16_1.wwww * u_xlat16_1;
			    u_xlat16_32.x = (-u_xlat16_1.w) * u_xlat16_1.w + 1.0;
			    u_xlat16_1 = u_xlat6 * u_xlat16_32.xxxx + u_xlat16_2;
			    u_xlatb4 = u_xlat16_0.x==1.0;
			    u_xlat16_0.x = u_xlat16_3 * 0.0799999982;
			    u_xlat16_0.x = u_xlat16_0.y * 0.0599999987 + u_xlat16_0.x;
			    u_xlat20 = (-u_xlat16_0.x) + vs_TEXCOORD0.y;
			    u_xlat20 = u_xlat20 / u_xlat16_0.x;
			    u_xlat20 = clamp(u_xlat20, 0.0, 1.0);
			    u_xlat0 = u_xlat16_1 * vec4(u_xlat20);
			    SV_Target0 = (bool(u_xlatb4)) ? u_xlat0 : u_xlat16_1;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
