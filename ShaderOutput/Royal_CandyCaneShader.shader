Shader "Royal/CandyCaneShader" {
	Properties {
		[HideInInspector] _TextureGroupCount ("Texture Group Count", Float) = 0
		[HideInInspector] _IsCurved ("Is Curved", Float) = 0
		[HideInInspector] _XFlip ("X Flip", Float) = 0
		[HideInInspector] _VOffsetMultiplier ("V Offset", Vector) = (0,0,0,0)
		[HideInInspector] _FlowSpeedArray ("Scroll Speeds", Vector) = (0,0,0,0)
		[HideInInspector] _FlowDirectionArray ("Flow Directions", Vector) = (0,0,0,0)
		[HideInInspector] _FramesPerSecond ("Frames Per Second", Vector) = (0,0,0,0)
		[HideInInspector] _RandomTimeOffset ("Random Time Offset", Float) = 0
		[HideInInspector] _FlowSpeed ("Scroll Speed", Float) = 0
		[HideInInspector] _FlowDirection ("Flow Direction", Float) = 0
		[HideInInspector] _FlowRotation ("Flow Rotation", Float) = 0
		[HideInInspector] _FlowOffset ("Flow Direction", Vector) = (0,0,0,0)
		[HideInInspector] _TimeOffset ("Time Offset", Float) = 0
		[HideInInspector] _PreviousCellCurveData ("Previous Cell Corner Data", Float) = 0
		[HideInInspector] _NextCellCurveData ("Next Cell Corner Data", Float) = 0
		[HideInInspector] _FlowDuration ("Flow Loop Duration", Float) = 0
		[HideInInspector] _TextureAtlas1 ("Texture Atlas 1", 2D) = "white" {}
		[HideInInspector] _TextureAtlas2 ("Texture Atlas 2", 2D) = "white" {}
		[HideInInspector] _TextureAtlas3 ("Texture Atlas 3", 2D) = "white" {}
		_Roundness ("Roundness", Range(0, 45)) = 10
		_SpeedScalar ("Speed Scalar", Range(-3, 3)) = 1
		_ShakeScalar ("Shake Scalar", Range(0, 10)) = 0
		_CornerToStraightBlend ("Blend Radial To Straight UVs", Range(0, 1)) = 0
		_BlendMaskOffset ("Blend Mask Offset", Range(0, 1)) = 0
		[NoScaleOffset] _HeadMask ("Head Mask Texture", 2D) = "white" {}
		[HideInInspector] _ScrollFadeStartTime ("Head is moving", Float) = 0
		[HideInInspector] _FadeCell ("Fade Cell", Float) = 0
		[NoScaleOffset] _HeadInnerShadow ("Head Inner Shadow", 2D) = "white" {}
		[NoScaleOffset] _HeadOuterShadow ("Head Outer Shadow", 2D) = "white" {}
		_NoiseTex ("Noise Texture", 2D) = "white" {}
		_Highlight1NoiseBlendWeight ("Highlight 1 Noise Blend", Range(0, 1)) = 0
		_Highlight2NoiseBlendWeight ("Highlight 2 Noise Blend", Range(0, 1)) = 0
		[HideInInspector] _MyPathIndex ("My Path Index", Float) = 0
		[HideInInspector] _PathStartOffset ("Path Start Offset", Float) = 0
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
			uniform 	mediump float _IsCurved;
			uniform 	mediump float _MyPathIndex;
			uniform 	mediump float _PathLength;
			uniform 	float _TimeOffset;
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
			int u_xlati2;
			bool u_xlatb2;
			vec4 u_xlat3;
			mediump vec4 u_xlat16_3;
			lowp vec4 u_xlat10_3;
			ivec3 u_xlati3;
			vec4 u_xlat4;
			mediump vec3 u_xlat16_4;
			vec4 u_xlat5;
			mediump vec4 u_xlat16_5;
			lowp vec4 u_xlat10_5;
			bool u_xlatb5;
			vec4 u_xlat6;
			mediump vec4 u_xlat16_6;
			lowp vec4 u_xlat10_6;
			vec4 u_xlat7;
			mediump vec4 u_xlat16_7;
			vec4 u_xlat8;
			lowp vec4 u_xlat10_8;
			vec4 u_xlat9;
			mediump vec4 u_xlat16_9;
			lowp vec4 u_xlat10_9;
			bvec2 u_xlatb9;
			mediump vec4 u_xlat16_10;
			vec3 u_xlat11;
			mediump float u_xlat16_12;
			vec2 u_xlat13;
			lowp float u_xlat10_13;
			int u_xlati13;
			bvec2 u_xlatb13;
			float u_xlat14;
			lowp float u_xlat10_14;
			int u_xlati14;
			float u_xlat15;
			mediump float u_xlat16_16;
			float u_xlat17;
			bool u_xlatb17;
			float u_xlat18;
			bool u_xlatb18;
			vec3 u_xlat20;
			mediump vec2 u_xlat16_24;
			float u_xlat25;
			bool u_xlatb25;
			float u_xlat26;
			bool u_xlatb26;
			float u_xlat27;
			float u_xlat29;
			bool u_xlatb29;
			vec2 u_xlat30;
			bvec2 u_xlatb30;
			vec2 u_xlat33;
			mediump float u_xlat16_36;
			float u_xlat37;
			bool u_xlatb37;
			float u_xlat38;
			int u_xlati39;
			mediump float u_xlat16_40;
			float u_xlat41;
			bool u_xlatb41;
			float u_xlat42;
			bool u_xlatb42;
			float u_xlat44;
			bool u_xlatb44;
			float u_xlat45;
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
			    u_xlat16_0.x = _PathLength + -1.0;
			    u_xlatb1 = u_xlat16_0.x==_MyPathIndex;
			    u_xlati13 = int((_PathLength==_MyPathIndex) ? -1 : 0);
			    u_xlati1.z = op_or((int(u_xlatb1) * -1), u_xlati13);
			    u_xlatb37 = 0.0<_FlowSpeed;
			    u_xlatb2 = 0.0<_PreviousCellCurveData;
			    u_xlati14 = u_xlatb2 ? u_xlati13 : int(0);
			    u_xlatb26 = vec4(0.0, 0.0, 0.0, 0.0)!=vec4(_IsCurved);
			    u_xlatb1 = u_xlatb1 && u_xlatb26;
			    u_xlati1.x = op_or((int(u_xlatb1) * -1), u_xlati14);
			    u_xlat16_0.x = (u_xlati1.z != 0) ? float(1.0) : float(0.0);
			    u_xlat16_0.y = (u_xlati1.x != 0) ? float(1.0) : float(0.0);
			    u_xlat38 = _Time.y + (-_TimeOffset);
			    u_xlat3.x = u_xlat38 * 3.33333325;
			    u_xlat3.x = min(u_xlat3.x, 1.0);
			    u_xlat15 = u_xlat38 + -0.300000012;
			    u_xlat15 = u_xlat15 * 5.0;
			    u_xlat15 = max(u_xlat15, 0.0);
			    u_xlat15 = u_xlat15 * 0.0700000003;
			    u_xlat3.x = u_xlat3.x * 0.430000007 + u_xlat15;
			    u_xlat16_24.x = (-_MyPathIndex) + _PathLength;
			    u_xlat16_36 = (u_xlatb37) ? (-u_xlat16_24.x) : 0.0;
			    u_xlat1.x = (u_xlati1.x != 0) ? 0.0 : u_xlat38;
			    u_xlat1.x = u_xlat3.x * u_xlat16_0.y + u_xlat1.x;
			    u_xlat1.x = _FlowSpeed * u_xlat1.x + u_xlat16_36;
			    u_xlat16_12 = (u_xlatb37) ? 0.0 : 1.0;
			    u_xlat15 = _FlowSpeed * u_xlat3.x + u_xlat16_12;
			    u_xlat16_4.xy = (int(u_xlati13) != 0) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
			    u_xlat27 = u_xlat16_24.x * u_xlat15;
			    u_xlat27 = u_xlat16_4.y * u_xlat27 + u_xlat16_4.x;
			    u_xlati39 = u_xlatb26 ? u_xlati1.z : int(0);
			    u_xlat5.x = u_xlat38 * _FlowDirection;
			    u_xlat38 = _FlowSpeed * u_xlat38 + u_xlat16_12;
			    u_xlat38 = u_xlat38 * 1.10000002;
			    u_xlat38 = min(u_xlat38, 1.0);
			    u_xlat38 = u_xlat38 * -0.100000024 + 1.10000002;
			    u_xlat17 = u_xlat27 * 0.100000024 + 1.0;
			    u_xlat17 = u_xlat16_4.y * u_xlat17;
			    u_xlat38 = u_xlat16_4.x * u_xlat38 + u_xlat17;
			    u_xlat16_24.xy = (-vec2(_IsCurved, _XFlip)) + vec2(1.0, 1.0);
			    u_xlat38 = _IsCurved * u_xlat38 + u_xlat16_24.x;
			    u_xlat16_4.xz = (int(u_xlati39) != 0) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
			    u_xlat17 = (-_Roundness) + 11.0;
			    u_xlat17 = u_xlat27 * u_xlat17 + _Roundness;
			    u_xlat17 = u_xlat16_4.x * u_xlat17;
			    u_xlat17 = u_xlat16_4.z * _Roundness + u_xlat17;
			    u_xlatb29 = u_xlati13==0;
			    u_xlatb26 = u_xlatb26 && u_xlatb29;
			    if(u_xlatb26){
			        u_xlat26 = (-vs_TEXCOORD0.x) + 1.0;
			        u_xlat16_40 = (-_XFlip) + 1.0;
			        u_xlat29 = u_xlat16_40 * vs_TEXCOORD0.x;
			        u_xlat26 = _XFlip * u_xlat26 + u_xlat29;
			        u_xlat29 = min(abs(u_xlat26), abs(vs_TEXCOORD0.y));
			        u_xlat41 = max(abs(u_xlat26), abs(vs_TEXCOORD0.y));
			        u_xlat41 = float(1.0) / u_xlat41;
			        u_xlat29 = u_xlat41 * u_xlat29;
			        u_xlat41 = u_xlat29 * u_xlat29;
			        u_xlat6.x = u_xlat41 * 0.0208350997 + -0.0851330012;
			        u_xlat6.x = u_xlat41 * u_xlat6.x + 0.180141002;
			        u_xlat6.x = u_xlat41 * u_xlat6.x + -0.330299497;
			        u_xlat41 = u_xlat41 * u_xlat6.x + 0.999866009;
			        u_xlat6.x = u_xlat41 * u_xlat29;
			        u_xlatb18 = abs(u_xlat26)<abs(vs_TEXCOORD0.y);
			        u_xlat6.x = u_xlat6.x * -2.0 + 1.57079637;
			        u_xlat6.x = u_xlatb18 ? u_xlat6.x : float(0.0);
			        u_xlat29 = u_xlat29 * u_xlat41 + u_xlat6.x;
			        u_xlatb41 = u_xlat26<(-u_xlat26);
			        u_xlat41 = u_xlatb41 ? -3.14159274 : float(0.0);
			        u_xlat29 = u_xlat41 + u_xlat29;
			        u_xlat41 = min(u_xlat26, vs_TEXCOORD0.y);
			        u_xlat6.x = max(u_xlat26, vs_TEXCOORD0.y);
			        u_xlatb41 = u_xlat41<(-u_xlat41);
			        u_xlatb18 = u_xlat6.x>=(-u_xlat6.x);
			        u_xlatb41 = u_xlatb41 && u_xlatb18;
			        u_xlat29 = (u_xlatb41) ? (-u_xlat29) : u_xlat29;
			        u_xlat7.xy = vec2(u_xlat29) * vec2(57.2957764, 0.63499999);
			        u_xlat29 = (-u_xlat17) + 45.0;
			        u_xlat41 = u_xlat29 * 0.0174532942;
			        u_xlat8.x = sin(u_xlat41);
			        u_xlat9.x = cos(u_xlat41);
			        u_xlat41 = u_xlat8.x / u_xlat9.x;
			        u_xlat18 = float(1.0) / u_xlat41;
			        u_xlat18 = u_xlat18 + -1.0;
			        u_xlat18 = u_xlat18 * u_xlat18 + -2.0;
			        u_xlat30.x = u_xlat26 + vs_TEXCOORD0.y;
			        u_xlat42 = u_xlat30.x + u_xlat30.x;
			        u_xlat8.x = vs_TEXCOORD0.y * vs_TEXCOORD0.y;
			        u_xlat26 = (-u_xlat26) * u_xlat26 + (-u_xlat8.x);
			        u_xlat26 = u_xlat18 * u_xlat26;
			        u_xlat26 = u_xlat26 * 4.0;
			        u_xlat26 = u_xlat42 * u_xlat42 + (-u_xlat26);
			        u_xlat26 = max(u_xlat26, 0.0);
			        u_xlat26 = sqrt(u_xlat26);
			        u_xlat42 = (-u_xlat30.x) * 2.0 + u_xlat26;
			        u_xlat18 = u_xlat18 + u_xlat18;
			        u_xlat42 = u_xlat42 / u_xlat18;
			        u_xlat26 = (-u_xlat30.x) * 2.0 + (-u_xlat26);
			        u_xlat26 = u_xlat26 / u_xlat18;
			        u_xlat18 = max(u_xlat26, u_xlat42);
			        u_xlatb30.x = u_xlat17>=22.5;
			        u_xlat26 = min(u_xlat26, u_xlat42);
			        u_xlatb30.y = 22.5>=u_xlat17;
			        u_xlat30.x = u_xlatb30.x ? float(1.0) : 0.0;
			        u_xlat30.y = u_xlatb30.y ? float(1.0) : 0.0;
			;
			        u_xlat26 = u_xlat26 * u_xlat30.y;
			        u_xlat26 = u_xlat18 * u_xlat30.x + u_xlat26;
			        u_xlat18 = (-u_xlat41) + 1.0;
			        u_xlat41 = u_xlat18 / u_xlat41;
			        u_xlatb29 = u_xlat7.x>=u_xlat29;
			        u_xlat18 = u_xlat17 + 45.0;
			        u_xlatb18 = u_xlat18>=u_xlat7.x;
			        u_xlatb29 = u_xlatb29 && u_xlatb18;
			        u_xlat18 = (u_xlatb29) ? 0.0 : 1.0;
			        u_xlat29 = u_xlatb29 ? 1.0 : float(0.0);
			        u_xlat26 = u_xlat26 * u_xlat41 + u_xlat26;
			        u_xlat26 = u_xlat26 * u_xlat29;
			        u_xlat7.x = u_xlat18 * u_xlat6.x + u_xlat26;
			        u_xlatb26 = u_xlat7.x>=1.0;
			        u_xlat26 = (u_xlatb26) ? 0.0 : 1.0;
			        u_xlat16_40 = u_xlat16_4.y * _XFlip;
			        u_xlat16_10.x = (-_XFlip) * u_xlat16_4.y + 1.0;
			        u_xlat29 = (-u_xlat7.x) + 1.0;
			        u_xlat29 = u_xlat16_40 * u_xlat29;
			        u_xlat6.x = u_xlat16_10.x * u_xlat7.x + u_xlat29;
			        u_xlat6.y = u_xlat7.y;
			    } else {
			        u_xlat16_40 = u_xlat16_4.y * _XFlip;
			        u_xlat16_16 = (-_XFlip) * u_xlat16_4.y + 1.0;
			        u_xlat29 = (-vs_TEXCOORD0.x) + 1.0;
			        u_xlat29 = u_xlat16_40 * u_xlat29;
			        u_xlat6.x = u_xlat16_16 * vs_TEXCOORD0.x + u_xlat29;
			        u_xlat6.y = vs_TEXCOORD0.y;
			        u_xlat7.xy = vs_TEXCOORD0.xy;
			        u_xlat26 = 1.0;
			    }
			    if(u_xlatb2){
			        u_xlatb2 = 0.0<abs(vs_TEXCOORD0.x);
			        u_xlat29 = u_xlatb2 ? 1.57079637 : float(0.0);
			        u_xlat41 = min(vs_TEXCOORD0.x, 0.0);
			        u_xlatb41 = u_xlat41<(-u_xlat41);
			        u_xlat2.x = (u_xlatb2) ? -1.57079637 : -0.0;
			        u_xlat2.x = (u_xlatb41) ? u_xlat2.x : u_xlat29;
			        u_xlat8.xz = u_xlat2.xx * vec2(57.2957764, 0.63499999);
			        u_xlat2.x = (-u_xlat17) + 45.0;
			        u_xlat29 = u_xlat2.x * 0.0174532942;
			        u_xlat9.x = sin(u_xlat29);
			        u_xlat11.x = cos(u_xlat29);
			        u_xlat29 = u_xlat9.x / u_xlat11.x;
			        u_xlat41 = float(1.0) / u_xlat29;
			        u_xlat41 = u_xlat41 + -1.0;
			        u_xlat41 = u_xlat41 * u_xlat41 + -2.0;
			        u_xlat30.x = vs_TEXCOORD0.x + vs_TEXCOORD0.x;
			        u_xlat42 = vs_TEXCOORD0.x * vs_TEXCOORD0.x;
			        u_xlat42 = u_xlat41 * (-u_xlat42);
			        u_xlat42 = u_xlat42 * 4.0;
			        u_xlat30.x = u_xlat30.x * u_xlat30.x + (-u_xlat42);
			        u_xlat30.x = max(u_xlat30.x, 0.0);
			        u_xlat30.x = sqrt(u_xlat30.x);
			        u_xlat42 = (-vs_TEXCOORD0.x) * 2.0 + u_xlat30.x;
			        u_xlat41 = u_xlat41 + u_xlat41;
			        u_xlat42 = u_xlat42 / u_xlat41;
			        u_xlat30.x = (-vs_TEXCOORD0.x) * 2.0 + (-u_xlat30.x);
			        u_xlat41 = u_xlat30.x / u_xlat41;
			        u_xlat30.x = max(u_xlat41, u_xlat42);
			        u_xlatb44 = u_xlat17>=22.5;
			        u_xlat44 = u_xlatb44 ? 1.0 : float(0.0);
			        u_xlat41 = min(u_xlat41, u_xlat42);
			        u_xlatb42 = 22.5>=u_xlat17;
			        u_xlat42 = u_xlatb42 ? 1.0 : float(0.0);
			        u_xlat41 = u_xlat41 * u_xlat42;
			        u_xlat41 = u_xlat30.x * u_xlat44 + u_xlat41;
			        u_xlat30.x = (-u_xlat29) + 1.0;
			        u_xlat29 = u_xlat30.x / u_xlat29;
			        u_xlatb2 = u_xlat8.x>=u_xlat2.x;
			        u_xlat17 = u_xlat17 + 45.0;
			        u_xlatb17 = u_xlat17>=u_xlat8.x;
			        u_xlatb2 = u_xlatb2 && u_xlatb17;
			        u_xlat17 = max(vs_TEXCOORD0.x, 0.0);
			        u_xlat17 = (u_xlatb2) ? 0.0 : u_xlat17;
			        u_xlat2.x = u_xlatb2 ? 1.0 : float(0.0);
			        u_xlat29 = u_xlat41 * u_xlat29 + u_xlat41;
			        u_xlat8.y = u_xlat2.x * u_xlat29 + u_xlat17;
			    }
			    u_xlat2.x = sqrt(_CornerToStraightBlend);
			    u_xlat17 = _SpeedScalar * _FlowSpeed;
			    u_xlat2.x = u_xlat5.x * u_xlat17 + (-u_xlat2.x);
			    u_xlatb5 = u_xlat2.x>=(-u_xlat2.x);
			    u_xlat2.x = fract(abs(u_xlat2.x));
			    u_xlat2.x = (u_xlatb5) ? u_xlat2.x : (-u_xlat2.x);
			    u_xlat5.xz = (-vs_TEXCOORD0.xx) + vec2(1.0, 1.0);
			    u_xlat41 = u_xlat16_24.y * vs_TEXCOORD0.x;
			    u_xlat41 = _XFlip * u_xlat5.x + u_xlat41;
			    u_xlatb30.x = 0.0>=u_xlat41;
			    u_xlat30.x = u_xlatb30.x ? 1.0 : float(0.0);
			    u_xlat41 = u_xlat41 + u_xlat30.x;
			    u_xlat30.x = (u_xlati14 != 0) ? 0.0 : 1.0;
			    u_xlat41 = u_xlat41 * u_xlat30.x;
			    u_xlat14 = float(op_and(u_xlati14, 1065353216));
			    u_xlatb9.xy = equal(vec4(vec4(_PreviousCellCurveData, _PreviousCellCurveData, _PreviousCellCurveData, _PreviousCellCurveData)), vec4(1.0, 2.0, 0.0, 0.0)).xy;
			    u_xlat33.x = u_xlatb9.x ? float(1.0) : 0.0;
			    u_xlat33.y = u_xlatb9.y ? float(1.0) : 0.0;
			;
			    u_xlat42 = u_xlat33.y * vs_TEXCOORD0.x;
			    u_xlat5.x = u_xlat33.x * u_xlat5.x + u_xlat42;
			    u_xlat30.x = u_xlat30.x * vs_TEXCOORD0.y;
			    u_xlat14 = u_xlat14 * u_xlat5.x + u_xlat30.x;
			    u_xlat14 = u_xlat14 * 0.600000024;
			    u_xlat14 = u_xlat41 * 0.5 + u_xlat14;
			    u_xlat5.x = max(u_xlat3.x, 0.0);
			    u_xlat14 = u_xlat14 + u_xlat5.x;
			    u_xlat5.x = u_xlat3.x + -0.469999999;
			    u_xlat5.x = max(u_xlat5.x, 0.0);
			    u_xlat14 = u_xlat14 + u_xlat5.x;
			    u_xlat14 = u_xlat16_12 + u_xlat14;
			    u_xlat14 = clamp(u_xlat14, 0.0, 1.0);
			    u_xlat5.xw = (-u_xlat6.xy) + vs_TEXCOORD0.xy;
			    u_xlat5.xw = vec2(u_xlat14) * u_xlat5.xw;
			    u_xlat30.xy = vec2(u_xlat27) + vec2(-0.550000012, -0.600000024);
			    u_xlat30.xy = u_xlat30.xy * vec2(2.22222233, 2.5);
			    u_xlat30.x = u_xlat30.x;
			    u_xlat30.x = clamp(u_xlat30.x, 0.0, 1.0);
			    u_xlat5.xw = u_xlat30.xx * u_xlat5.xw + u_xlat6.xy;
			    u_xlat5.xw = u_xlat16_4.xx * u_xlat5.xw;
			    u_xlat5.xw = u_xlat16_4.zz * u_xlat6.xy + u_xlat5.xw;
			    u_xlat3.x = u_xlat3.x + u_xlat5.x;
			    u_xlat3.x = u_xlat3.x + 0.100000001;
			    u_xlat3.x = u_xlat16_12 + u_xlat3.x;
			    u_xlat3.x = clamp(u_xlat3.x, 0.0, 1.0);
			    u_xlat3.x = u_xlat3.x * u_xlat3.x;
			    u_xlat33.xy = (-u_xlat5.xw) + vs_TEXCOORD0.xy;
			    u_xlat3.xz = u_xlat3.xx * u_xlat33.xy;
			    u_xlatb30.x = _PathLength!=_MyPathIndex;
			    u_xlat44 = u_xlatb30.x ? 1.0 : float(0.0);
			    u_xlat33.x = float(op_and(u_xlati13, 1065353216));
			    u_xlat45 = u_xlat15 + -0.550000012;
			    u_xlat45 = u_xlat45 * 2.22222233;
			    u_xlat11.x = max(u_xlat45, 0.0);
			    u_xlat3.xz = u_xlat11.xx * u_xlat3.xz + u_xlat5.xw;
			    u_xlat3.xz = u_xlat3.xz * u_xlat33.xx;
			    u_xlat11.xy = vec2(u_xlat44) * u_xlat5.xw + u_xlat3.xz;
			    u_xlati3.xz = ivec2(op_and(ivec2(u_xlatb9.xy) * -1, ivec2(u_xlati13)));
			    u_xlatb13.x = 0.550000012<u_xlat15;
			    u_xlat5.y = 1.0;
			    u_xlat5.xy = (-u_xlat8.yz) + u_xlat5.yz;
			    u_xlat5.xy = vec2(u_xlat14) * u_xlat5.xy;
			    u_xlat45 = u_xlat45;
			    u_xlat45 = clamp(u_xlat45, 0.0, 1.0);
			    u_xlat5.xy = vec2(u_xlat45) * u_xlat5.xy + u_xlat8.yz;
			    u_xlat41 = u_xlat2.x + (-vs_TEXCOORD0.y);
			    u_xlat5.z = (-u_xlat41) + u_xlat5.y;
			    u_xlati3.xz = ivec2(op_and(ivec2(u_xlatb13.xx) * -1, u_xlati3.xz));
			    u_xlatb13.x = 0.0>=u_xlat8.y;
			    u_xlat13.x = u_xlatb13.x ? 1.0 : float(0.0);
			    u_xlat8.x = u_xlat13.x + u_xlat8.y;
			    u_xlat9.x = 0.0;
			    u_xlat9.y = vs_TEXCOORD0.x;
			    u_xlat20.xz = (-u_xlat8.xz) + u_xlat9.xy;
			    u_xlat20.xz = vec2(u_xlat14) * u_xlat20.xz;
			    u_xlat8.xy = vec2(u_xlat45) * u_xlat20.xz + u_xlat8.xz;
			    u_xlat8.z = (-u_xlat41) + u_xlat8.y;
			    u_xlat11.z = (-u_xlat2.x) + u_xlat11.y;
			    u_xlat2.xy = (u_xlati3.z != 0) ? u_xlat8.xz : u_xlat11.xz;
			    u_xlat5.xy = (u_xlati3.x != 0) ? u_xlat5.xz : u_xlat2.xy;
			    u_xlatb13.x = 0.0>=u_xlat5.y;
			    u_xlat13.x = (u_xlatb13.x) ? -1.0 : -0.0;
			    u_xlat5.z = u_xlat13.x + u_xlat5.y;
			    u_xlat10_5 = texture2D(_TextureAtlas1, u_xlat5.xz);
			    u_xlat16_5 = u_xlat10_5.wwww * u_xlat10_5;
			    u_xlat13.x = max(u_xlat30.y, 0.0);
			    u_xlat13.x = log2(u_xlat13.x);
			    u_xlat13.x = u_xlat13.x * 2.5;
			    u_xlat13.x = exp2(u_xlat13.x);
			    u_xlat2.xy = (-u_xlat7.xy) + vs_TEXCOORD0.xy;
			    u_xlat2.xy = u_xlat13.xx * u_xlat2.xy + u_xlat7.xy;
			    u_xlat2.xy = u_xlat2.xy * u_xlat16_4.xx;
			    u_xlat8.xy = u_xlat16_4.zz * u_xlat7.xy + u_xlat2.xy;
			    u_xlat2.x = u_xlat1.x + u_xlat8.y;
			    u_xlat8.z = u_xlat2.x + -0.00999999978;
			    u_xlat2.xy = (-u_xlat8.xz) + vec2(1.0, 1.0);
			    u_xlat10_8 = texture2D(_HeadInnerShadow, u_xlat2.xy);
			    u_xlat8 = u_xlat16_0.xxxx * u_xlat10_8;
			    u_xlat16_9 = u_xlat8.wwww * u_xlat8;
			    u_xlat16_12 = (-u_xlat8.w) * u_xlat8.w + 1.0;
			    u_xlat16_5 = u_xlat16_5 * vec4(u_xlat16_12) + u_xlat16_9;
			    u_xlati2 = u_xlatb30.x ? u_xlati39 : int(0);
			    if(u_xlati2 != 0) {
			        u_xlat14 = u_xlat1.x + u_xlat7.y;
			        u_xlat7.zw = vec2(u_xlat14) + vec2(-0.00999999978, 0.0);
			        u_xlat8 = (-u_xlat7.xzxw) + vec4(1.0, 1.0, 1.0, 1.0);
			        u_xlat10_9 = texture2D(_HeadInnerShadow, u_xlat8.xy);
			        u_xlat9 = u_xlat16_0.xxxx * u_xlat10_9;
			        u_xlat16_10 = u_xlat9.wwww * u_xlat9;
			        u_xlat16_12 = (-u_xlat9.w) * u_xlat9.w + 1.0;
			        u_xlat16_9 = u_xlat16_5 * vec4(u_xlat16_12) + u_xlat16_10;
			        u_xlat10_14 = texture2D(_HeadMask, u_xlat8.zw).x;
			        u_xlat16_12 = u_xlat10_14;
			        u_xlat16_12 = clamp(u_xlat16_12, 0.0, 1.0);
			        u_xlat16_16 = u_xlat16_12 * -2.0 + 3.0;
			        u_xlat16_12 = u_xlat16_12 * u_xlat16_12;
			        u_xlat16_12 = u_xlat16_12 * u_xlat16_16;
			        u_xlat5 = vec4(u_xlat16_12) * u_xlat16_9;
			        u_xlat16_5 = u_xlat5;
			    }
			    u_xlat14 = (-u_xlat7.x) + 1.0;
			    u_xlat14 = u_xlat14 * _XFlip;
			    u_xlat7.x = u_xlat16_24.y * u_xlat7.x + u_xlat14;
			    u_xlat3.xz = (-u_xlat7.xy) + vs_TEXCOORD0.xy;
			    u_xlat3.xz = u_xlat13.xx * u_xlat3.xz + u_xlat7.xy;
			    u_xlat3.xz = u_xlat3.xz * u_xlat16_4.xx;
			    u_xlat4.xz = u_xlat16_4.zz * u_xlat7.xy + u_xlat3.xz;
			    u_xlat13.x = u_xlat1.x + u_xlat4.z;
			    u_xlat4.w = u_xlat38 * u_xlat13.x;
			    u_xlat3.xz = (-u_xlat4.xw) + vec2(1.0, 1.0);
			    u_xlat10_14 = texture2D(_HeadMask, u_xlat3.xz).x;
			    u_xlat16_12 = u_xlat10_14;
			    u_xlat16_12 = clamp(u_xlat16_12, 0.0, 1.0);
			    u_xlat16_36 = u_xlat16_12 * -2.0 + 3.0;
			    u_xlat16_12 = u_xlat16_12 * u_xlat16_12;
			    u_xlat14 = (-u_xlat16_36) * u_xlat16_12 + 1.0;
			    u_xlat25 = (u_xlati1.z != 0) ? 0.0 : u_xlat14;
			    u_xlat25 = u_xlat16_36 * u_xlat16_12 + u_xlat25;
			    u_xlat5 = vec4(u_xlat25) * u_xlat16_5;
			    u_xlat13.x = u_xlat13.x + -0.00999999978;
			    u_xlat4.y = u_xlat13.x * u_xlat38 + -0.143000007;
			    u_xlati13 = u_xlatb37 ? u_xlati2 : int(0);
			    if(u_xlati13 != 0) {
			        u_xlatb13.x = 0.0>=u_xlat6.x;
			        u_xlat13.x = u_xlatb13.x ? 1.0 : float(0.0);
			        u_xlat2.x = u_xlat13.x + u_xlat6.x;
			        u_xlatb13.xy = greaterThanEqual(vec4(0.0, 0.5, 0.0, 0.0), u_xlat4.xzxx).xy;
			        u_xlat13.x = u_xlatb13.x ? float(1.0) : 0.0;
			        u_xlat13.y = u_xlatb13.y ? float(1.0) : 0.0;
			;
			        u_xlat4.x = u_xlat13.x + u_xlat4.x;
			        u_xlatb13.x = 0.5>=u_xlat2.x;
			        u_xlat13.x = u_xlatb13.x ? 1.0 : float(0.0);
			        u_xlatb37 = u_xlat2.x>=0.5;
			        u_xlat37 = (u_xlatb37) ? -1.0 : -0.0;
			        u_xlat13.x = u_xlat37 + u_xlat13.x;
			        u_xlat7.x = u_xlat13.x * 0.0199999996 + u_xlat2.x;
			        u_xlatb13.x = 0.5>=u_xlat4.x;
			        u_xlat13.x = u_xlatb13.x ? 1.0 : float(0.0);
			        u_xlatb37 = u_xlat4.x>=0.5;
			        u_xlat37 = (u_xlatb37) ? -1.0 : -0.0;
			        u_xlat13.x = u_xlat37 + u_xlat13.x;
			        u_xlat3.xz = (-u_xlat4.xy) + vec2(1.0, 1.0);
			        u_xlat10_8 = texture2D(_HeadOuterShadow, u_xlat3.xz);
			        u_xlat8 = u_xlat16_0.xxxx * u_xlat10_8;
			        u_xlat4.xy = u_xlat13.xx * vec2(0.150000006, 0.0199999996) + u_xlat4.xx;
			        u_xlatb13.x = u_xlat4.z>=0.5;
			        u_xlat13.x = (u_xlatb13.x) ? -1.0 : -0.0;
			        u_xlat13.x = u_xlat13.x + u_xlat13.y;
			        u_xlat13.x = u_xlat13.x * 0.150000006 + u_xlat4.z;
			        u_xlat13.x = u_xlat1.x + u_xlat13.x;
			        u_xlat4.z = u_xlat38 * u_xlat13.x;
			        u_xlat9 = (-u_xlat4.xzyw) + vec4(1.0, 1.0, 1.0, 1.0);
			        u_xlat10_13 = texture2D(_HeadMask, u_xlat9.xy).x;
			        u_xlat16_12 = u_xlat10_13;
			        u_xlat16_12 = clamp(u_xlat16_12, 0.0, 1.0);
			        u_xlat16_36 = u_xlat16_12 * -2.0 + 3.0;
			        u_xlat16_12 = u_xlat16_12 * u_xlat16_12;
			        u_xlat16_12 = u_xlat16_12 * u_xlat16_36;
			        u_xlat10_13 = texture2D(_HeadMask, u_xlat9.zw).x;
			        u_xlat16_36 = u_xlat10_13;
			        u_xlat16_36 = clamp(u_xlat16_36, 0.0, 1.0);
			        u_xlat16_10.x = u_xlat16_36 * -2.0 + 3.0;
			        u_xlat16_36 = u_xlat16_36 * u_xlat16_36;
			        u_xlat16_36 = u_xlat16_36 * u_xlat16_10.x;
			        u_xlat9 = vec4(u_xlat16_36) * u_xlat8;
			        u_xlat7.y = u_xlat1.x + u_xlat6.y;
			        u_xlat2.y = u_xlat7.y + -0.153000012;
			        u_xlat1.xz = (-u_xlat2.xy) + vec2(1.0, 1.0);
			        u_xlat10_6 = texture2D(_HeadOuterShadow, u_xlat1.xz);
			        u_xlat6 = u_xlat16_0.xxxx * u_xlat10_6;
			        u_xlat1.xz = (-u_xlat7.xy) + vec2(1.0, 1.0);
			        u_xlat10_1 = texture2D(_HeadMask, u_xlat1.xz).x;
			        u_xlat16_36 = u_xlat10_1;
			        u_xlat16_36 = clamp(u_xlat16_36, 0.0, 1.0);
			        u_xlat16_10.x = u_xlat16_36 * -2.0 + 3.0;
			        u_xlat16_36 = u_xlat16_36 * u_xlat16_36;
			        u_xlat16_36 = u_xlat16_36 * u_xlat16_10.x;
			        u_xlat6 = vec4(u_xlat16_36) * u_xlat6;
			        u_xlat16_7.xyz = u_xlat9.xyz * u_xlat6.xyz;
			        u_xlat16_7.w = max(u_xlat6.w, u_xlat9.w);
			        u_xlat16_36 = min(u_xlat6.w, u_xlat9.w);
			        u_xlatb25 = 0.0500000007>=u_xlat16_36;
			        u_xlat16_10.xy = (bool(u_xlatb25)) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
			        u_xlat16_6 = vec4(u_xlat10_13) * u_xlat6;
			        u_xlat16_1 = u_xlat9 * vec4(u_xlat10_1) + u_xlat16_6;
			        u_xlat16_6 = u_xlat16_7 * u_xlat16_10.yyyy;
			        u_xlat16_1 = u_xlat16_10.xxxx * u_xlat16_1 + u_xlat16_6;
			        u_xlat2.x = u_xlat15 + -0.980000019;
			        u_xlat2.x = u_xlat2.x * 50.0;
			        u_xlat2.x = max(u_xlat2.x, 0.0);
			        u_xlat3 = u_xlat8 * vec4(u_xlat16_12) + (-u_xlat16_1);
			        u_xlat1 = u_xlat2.xxxx * u_xlat3 + u_xlat16_1;
			        u_xlat16_1 = u_xlat1;
			    } else {
			        u_xlat2.xy = (-u_xlat4.xy) + vec2(1.0, 1.0);
			        u_xlat10_3 = texture2D(_HeadOuterShadow, u_xlat2.xy);
			        u_xlat1 = u_xlat16_0.xxxx * u_xlat10_3;
			        u_xlat16_1 = u_xlat1;
			    }
			    u_xlat16_3 = u_xlat16_1.wwww * u_xlat16_1;
			    u_xlat16_0.x = (-u_xlat16_1.w) * u_xlat16_1.w + 1.0;
			    u_xlat16_1 = u_xlat5 * u_xlat16_0.xxxx + u_xlat16_3;
			    u_xlat2.x = (-u_xlat26) + 1.0;
			    u_xlat2.x = u_xlat16_24.x * u_xlat2.x + u_xlat26;
			    u_xlat1 = u_xlat16_1 * u_xlat2.xxxx;
			    u_xlatb2 = _MyPathIndex==1.0;
			    u_xlat16_0.x = u_xlat16_24.x * 0.0799999982;
			    u_xlat16_0.x = _IsCurved * 0.0599999987 + u_xlat16_0.x;
			    u_xlat14 = (-u_xlat16_0.x) + vs_TEXCOORD0.y;
			    u_xlat14 = u_xlat14 / u_xlat16_0.x;
			    u_xlat14 = clamp(u_xlat14, 0.0, 1.0);
			    u_xlat0 = u_xlat1 * vec4(u_xlat14);
			    SV_Target0 = (bool(u_xlatb2)) ? u_xlat0 : u_xlat1;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
