Shader "Royal/Lightning" {
	Properties {
		_OuterGlowColor ("Outer Glow Color", Vector) = (0.2,0,0.9,1)
		_OuterGlowWidth ("Outer Glow Width", Range(0, 1)) = 0.2
		_OuterGlowFalloff ("Outer Glow Falloff", Range(0, 1)) = 0.5
		_InnerGlowColor ("Inner Glow Color", Vector) = (0.9,0.9,0.9,1)
		_InnerGlowWidth ("Inner Glow Width", Range(0, 1)) = 0.1
		_InnerGlowFalloff ("Inner Glow Falloff", Range(0, 1)) = 0.5
		[Toggle(LOWEND)] _LowEndEnabled ("Enable LowEnd", Float) = 0
		[Toggle(FLOWMAP)] _FlowMapEnabled ("Enable Flow Map", Float) = 0
		[NoScaleOffset] _FlowMap ("Flow Map", 2D) = "black" {}
		_FlowScalar ("Flow Strength Scalar", Float) = 0
		_FlowScrollSpeed ("Flow Scroll Speed", Float) = 1
		[Toggle(VERTDISPLACE)] _DisplaceVertices ("Displace Vertices", Float) = 1
		_LightningXOffsetScalar ("Lightning X Offset Scalar", Float) = 1
		[Toggle] _DeviceIsLandscape ("Device is Landscape", Float) = 0
		_CustomTime ("TimeDiff", Float) = 0.5
		_QuadYScale ("Quad Y Scale", Float) = 1
		_CumulativeWaveOffset ("Cumulative Wave Offset", Float) = 0
		_GrowthIndex ("Growth Index", Float) = 0
		_GenerationCount ("Generation Count", Float) = 10
		_ExtraEmitRate ("Extra Emit Rate", Range(0, 1)) = 0.9
		_RefreshRateScalar ("Refresh Rate Scalar", Float) = 60
		_WaveFrequency ("Frequency", Range(0, 8)) = 2
		_WaveAmplitude ("Amplitude", Range(0, 1)) = 0.4
		_WaveBandwidth ("Bandwidth", Float) = 1
		_WaveSpeed ("Speed", Float) = 1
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
			uniform 	vec4 _Time;
			uniform 	vec4 _ScreenParams;
			uniform 	vec4 _OuterGlowColor;
			uniform 	vec4 _InnerGlowColor;
			uniform 	float _OuterGlowWidth;
			uniform 	float _OuterGlowFalloff;
			uniform 	float _InnerGlowWidth;
			uniform 	float _InnerGlowFalloff;
			uniform 	float _LightningXOffsetScalar;
			uniform 	mediump float _DeviceIsLandscape;
			uniform 	float _CustomTime;
			uniform 	float _GenerationCount;
			uniform 	float _ExtraEmitRate;
			uniform 	float _QuadYScale;
			uniform 	float _RefreshRateScalar;
			uniform 	float _WaveFrequency;
			uniform 	float _WaveBandwidth;
			uniform 	float _WaveSpeed;
			uniform 	float _CumulativeWaveOffset;
			uniform 	float _GrowthIndex;
			varying highp vec2 vs_TEXCOORD0;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			bool u_xlatb0;
			vec4 u_xlat1;
			mediump float u_xlat16_1;
			vec4 u_xlat2;
			bool u_xlatb2;
			vec4 u_xlat3;
			vec2 u_xlat4;
			vec4 u_xlat5;
			vec4 u_xlat6;
			vec3 u_xlat7;
			bool u_xlatb7;
			vec3 u_xlat8;
			float u_xlat9;
			int u_xlati9;
			bool u_xlatb9;
			vec3 u_xlat10;
			int u_xlati10;
			vec3 u_xlat11;
			vec3 u_xlat12;
			vec2 u_xlat13;
			float u_xlat15;
			bool u_xlatb15;
			vec2 u_xlat16;
			float u_xlat19;
			float u_xlat20;
			int u_xlati20;
			bool u_xlatb20;
			float u_xlat21;
			vec3 u_xlat22;
			bool u_xlatb22;
			vec3 u_xlat23;
			int u_xlati23;
			bool u_xlatb23;
			vec2 u_xlat26;
			float u_xlat28;
			float u_xlat29;
			int u_xlati30;
			float u_xlat31;
			float u_xlat32;
			float u_xlat34;
			int u_xlati34;
			vec2 u_xlat35;
			int u_xlati35;
			bool u_xlatb36;
			float u_xlat39;
			float u_xlat41;
			float u_xlat43;
			int u_xlati43;
			float u_xlat46;
			int u_xlati46;
			float u_xlat47;
			float u_xlat48;
			bool u_xlatb48;
			void main()
			{
			    u_xlat0.xy = vs_TEXCOORD0.xy * vec2(2.0, 2.0) + vec2(-1.0, -1.0);
			    u_xlat16_1 = (-_DeviceIsLandscape) + 1.0;
			    u_xlat26.xy = _ScreenParams.xy / _ScreenParams.yx;
			    u_xlat39 = u_xlat26.y * _DeviceIsLandscape;
			    u_xlat26.x = u_xlat16_1 * u_xlat26.x + u_xlat39;
			    u_xlat39 = _GrowthIndex + -1.0;
			    u_xlat39 = (-u_xlat39) * 0.200000003 + 1.0;
			    u_xlat39 = u_xlat39 * 0.899999976 + 0.100000001;
			    u_xlat2.x = _Time.y * _WaveSpeed + (-_CumulativeWaveOffset);
			    u_xlatb15 = u_xlat2.x>=(-u_xlat2.x);
			    u_xlat2.x = fract(abs(u_xlat2.x));
			    u_xlat2.x = (u_xlatb15) ? u_xlat2.x : (-u_xlat2.x);
			    u_xlat15 = _WaveBandwidth / _QuadYScale;
			    u_xlat28 = u_xlat15 * 0.25;
			    u_xlat41 = u_xlat15 * 0.5 + u_xlat2.x;
			    u_xlat2.x = (-u_xlat15) * 0.5 + u_xlat2.x;
			    u_xlat3.x = _QuadYScale + -1.0;
			    u_xlat16.x = u_xlat3.x * 0.200000003;
			    u_xlat3.x = u_xlat3.x * 0.00999999978 + 0.0399999991;
			    u_xlat41 = (-u_xlat15) * 0.25 + u_xlat41;
			    u_xlat41 = (-u_xlat41) + vs_TEXCOORD0.y;
			    u_xlat28 = float(1.0) / u_xlat28;
			    u_xlat41 = u_xlat28 * u_xlat41;
			    u_xlat41 = clamp(u_xlat41, 0.0, 1.0);
			    u_xlat29 = u_xlat41 * -2.0 + 3.0;
			    u_xlat41 = u_xlat41 * u_xlat41;
			    u_xlat41 = (-u_xlat29) * u_xlat41 + 1.0;
			    u_xlat2.x = u_xlat15 * 0.25 + u_xlat2.x;
			    u_xlat2.x = u_xlat2.x + (-vs_TEXCOORD0.y);
			    u_xlat2.x = u_xlat28 * u_xlat2.x;
			    u_xlat2.x = clamp(u_xlat2.x, 0.0, 1.0);
			    u_xlat28 = u_xlat2.x * -2.0 + 3.0;
			    u_xlat2.x = u_xlat2.x * u_xlat2.x;
			    u_xlat2.x = (-u_xlat28) * u_xlat2.x + 1.0;
			    u_xlat2.x = u_xlat2.x * u_xlat41;
			    u_xlat13.x = u_xlat0.y * 3.14159274;
			    u_xlat13.x = u_xlat13.x / u_xlat15;
			    u_xlat13.x = u_xlat13.x * _WaveFrequency + _Time.y;
			    u_xlat13.x = sin(u_xlat13.x);
			    u_xlat13.x = u_xlat3.x * u_xlat13.x;
			    u_xlat13.x = u_xlat2.x * u_xlat13.x;
			    u_xlat13.x = u_xlat39 * u_xlat13.x;
			    u_xlat0.x = u_xlat0.x * u_xlat26.x + u_xlat13.x;
			    u_xlat26.x = _Time.y + _CustomTime;
			    u_xlat26.x = u_xlat26.x * _RefreshRateScalar;
			    u_xlat1.y = floor(u_xlat26.x);
			    u_xlat26.x = _LightningXOffsetScalar + -1.0;
			    u_xlat26.x = u_xlat16.x * u_xlat26.x + 1.0;
			    u_xlat1.z = 0.103100002;
			    u_xlat2.xy = u_xlat1.zy * vec2(0.0, 0.721700013);
			    u_xlat2.xy = fract(u_xlat2.xy);
			    u_xlat2.xy = u_xlat2.yy * vec2(33.3300018, 33.3300018) + u_xlat2.xy;
			    u_xlat39 = u_xlat2.y + u_xlat2.x;
			    u_xlat39 = u_xlat2.x * u_xlat39;
			    u_xlat39 = fract(u_xlat39);
			    u_xlatb2 = _ExtraEmitRate<u_xlat39;
			    u_xlat15 = u_xlat39 * 0.103100002;
			    u_xlat15 = fract(u_xlat15);
			    u_xlat28 = u_xlat15 + 33.3300018;
			    u_xlat15 = u_xlat28 * u_xlat15;
			    u_xlat28 = u_xlat15 + u_xlat15;
			    u_xlat15 = u_xlat28 * u_xlat15;
			    u_xlat15 = fract(u_xlat15);
			    u_xlat3.x = u_xlat15 * 0.0100000007;
			    u_xlat39 = u_xlat39 + 3.0;
			    u_xlat39 = u_xlat39 * 0.103100002;
			    u_xlat39 = fract(u_xlat39);
			    u_xlat28 = u_xlat39 + 33.3300018;
			    u_xlat39 = u_xlat39 * u_xlat28;
			    u_xlat28 = u_xlat39 + u_xlat39;
			    u_xlat39 = u_xlat39 * u_xlat28;
			    u_xlat39 = fract(u_xlat39);
			    u_xlat39 = u_xlat15 * 0.0100000007 + u_xlat39;
			    u_xlat3.y = u_xlat39 * 0.0500000007;
			    u_xlat2.xy = bool(u_xlatb2) ? u_xlat3.xy : vec2(0.0, 0.0);
			    u_xlat2.z = 1.00999999;
			    u_xlat16.x = (-u_xlat2.x) + u_xlat2.y;
			    u_xlat16.y = -2.00999999;
			    u_xlat39 = u_xlat2.x * 22654.6523;
			    u_xlat0.y = vs_TEXCOORD0.y * 2.0 + -1.0;
			    u_xlat3.xw = u_xlat0.xy + (-u_xlat2.xz);
			    u_xlat4.y = -1.0;
			    u_xlat5.w = u_xlat1.y;
			    u_xlat6.w = u_xlat5.w;
			    u_xlat41 = 1.0;
			    u_xlati30 = 0;
			    for(int u_xlati_while_true_0 = 0 ; u_xlati_while_true_0 < 0x7FFF ; u_xlati_while_true_0++){
			        u_xlat43 = float(u_xlati30);
			        u_xlatb7 = u_xlat43>=_GenerationCount;
			        if(u_xlatb7){break;}
			        u_xlat43 = u_xlat43 / _GenerationCount;
			        u_xlat7.yz = vec2(u_xlat43) * u_xlat16.xy + u_xlat2.xz;
			        u_xlati43 = u_xlati30 + 1;
			        u_xlat46 = float(u_xlati43);
			        u_xlat46 = u_xlat46 / _GenerationCount;
			        u_xlat8.yz = vec2(u_xlat46) * u_xlat16.xy + u_xlat2.xz;
			        u_xlat46 = u_xlat7.z * -3542.51001;
			        u_xlat46 = sin(u_xlat46);
			        u_xlat46 = u_xlat39 * u_xlat46;
			        u_xlat46 = fract(u_xlat46);
			        u_xlat47 = sqrt(u_xlat7.z);
			        u_xlat46 = u_xlat46 + (-u_xlat47);
			        u_xlat1.x = u_xlat7.y + u_xlat7.z;
			        u_xlat47 = 0.0;
			        for(int u_xlati_loop_1 = 0 ; u_xlati_loop_1<5 ; u_xlati_loop_1++)
			        {
			            u_xlat1.w = float(u_xlati_loop_1);
			            u_xlat22.xyz = u_xlat1.xyw * vec3(0.103100002, 0.103100002, 0.103100002);
			            u_xlat22.xyz = fract(u_xlat22.xyz);
			            u_xlat10.xyz = u_xlat22.zyx + vec3(31.3199997, 31.3199997, 31.3199997);
			            u_xlat10.x = dot(u_xlat22.xyz, u_xlat10.xyz);
			            u_xlat22.xyz = u_xlat22.xyz + u_xlat10.xxx;
			            u_xlat22.x = u_xlat22.y + u_xlat22.x;
			            u_xlat22.x = u_xlat22.z * u_xlat22.x;
			            u_xlat22.x = fract(u_xlat22.x);
			            u_xlat22.x = u_xlat22.x * 2.0 + -1.0;
			            u_xlat47 = u_xlat22.x * 0.100000001 + u_xlat47;
			        }
			        u_xlat9 = u_xlat47 * 0.200000003 + 0.0199999996;
			        u_xlat5.x = u_xlat8.y + u_xlat8.z;
			        u_xlat22.x = float(0.0);
			        for(int u_xlati_loop_2 = int(0) ; u_xlati_loop_2<5 ; u_xlati_loop_2++)
			        {
			            u_xlat5.y = float(u_xlati_loop_2);
			            u_xlat10.xyz = u_xlat5.xwy * vec3(0.103100002, 0.103100002, 0.103100002);
			            u_xlat10.xyz = fract(u_xlat10.xyz);
			            u_xlat11.xyz = u_xlat10.zyx + vec3(31.3199997, 31.3199997, 31.3199997);
			            u_xlat48 = dot(u_xlat10.xyz, u_xlat11.xyz);
			            u_xlat10.xyz = vec3(u_xlat48) + u_xlat10.xyz;
			            u_xlat48 = u_xlat10.y + u_xlat10.x;
			            u_xlat48 = u_xlat10.z * u_xlat48;
			            u_xlat48 = fract(u_xlat48);
			            u_xlat48 = u_xlat48 * 2.0 + -1.0;
			            u_xlat22.x = u_xlat48 * 0.100000001 + u_xlat22.x;
			        }
			        u_xlat35.x = u_xlat22.x * 0.200000003 + 0.0199999996;
			        u_xlat7.x = u_xlat9 * u_xlat26.x + u_xlat7.y;
			        u_xlat8.x = u_xlat35.x * u_xlat26.x + u_xlat8.y;
			        u_xlat35.xy = (-u_xlat2.xz) + u_xlat8.xz;
			        u_xlat20 = dot(u_xlat3.xw, u_xlat35.xy);
			        u_xlat21 = dot(u_xlat35.xy, u_xlat35.xy);
			        u_xlat20 = u_xlat20 / u_xlat21;
			        u_xlat20 = clamp(u_xlat20, 0.0, 1.0);
			        u_xlat35.xy = (-u_xlat35.xy) * vec2(u_xlat20) + u_xlat3.xw;
			        u_xlat20 = dot(u_xlat35.xy, u_xlat35.xy);
			        u_xlat20 = sqrt(u_xlat20);
			        u_xlat20 = min(u_xlat41, u_xlat20);
			        u_xlat35.xy = u_xlat0.xy + (-u_xlat7.xz);
			        u_xlat8.xy = (-u_xlat7.xz) + u_xlat8.xz;
			        u_xlat34 = dot(u_xlat35.xy, u_xlat8.xy);
			        u_xlat10.x = dot(u_xlat8.xy, u_xlat8.xy);
			        u_xlat34 = u_xlat34 / u_xlat10.x;
			        u_xlat34 = clamp(u_xlat34, 0.0, 1.0);
			        u_xlat8.xy = (-u_xlat8.xy) * vec2(u_xlat34) + u_xlat35.xy;
			        u_xlat8.x = dot(u_xlat8.xy, u_xlat8.xy);
			        u_xlat8.x = sqrt(u_xlat8.x);
			        u_xlat8.x = min(u_xlat41, u_xlat8.x);
			        u_xlat41 = (u_xlati30 != 0) ? u_xlat8.x : u_xlat20;
			        u_xlatb20 = _ExtraEmitRate<u_xlat46;
			        if(u_xlatb20){
			            u_xlati20 = u_xlati30 + 2;
			            u_xlat20 = float(u_xlati20);
			            u_xlat20 = sqrt(u_xlat20);
			            u_xlat8.x = u_xlat2.y + u_xlat7.z;
			            u_xlat46 = sqrt(u_xlat46);
			            u_xlat46 = u_xlat46 + u_xlat8.x;
			            u_xlat46 = u_xlat46 + -1.0;
			            u_xlat4.x = u_xlat9 * 7.0 + u_xlat46;
			            u_xlat8.xy = u_xlat4.xy + (-u_xlat7.xz);
			            u_xlat4.x = 1.0;
			            u_xlati46 = 0;
			            for(int u_xlati_while_true_1 = 0 ; u_xlati_while_true_1 < 0x7FFF ; u_xlati_while_true_1++){
			                u_xlat34 = float(u_xlati46);
			                u_xlatb9 = u_xlat34>=_GenerationCount;
			                if(u_xlatb9){break;}
			                u_xlat34 = u_xlat34 / _GenerationCount;
			                u_xlat6.xy = vec2(u_xlat34) * u_xlat8.xy + u_xlat7.xz;
			                u_xlati34 = u_xlati46 + 1;
			                u_xlat9 = float(u_xlati34);
			                u_xlat9 = u_xlat9 / _GenerationCount;
			                u_xlat5.xy = vec2(u_xlat9) * u_xlat8.xy + u_xlat7.xz;
			                u_xlat9 = 0.0;
			                for(int u_xlati_loop_3 = 0 ; u_xlati_loop_3<5 ; u_xlati_loop_3++)
			                {
			                    u_xlat6.z = float(u_xlati_loop_3);
			                    u_xlat23.xyz = u_xlat6.ywz * vec3(0.103100002, 0.103100002, 0.103100002);
			                    u_xlat23.xyz = fract(u_xlat23.xyz);
			                    u_xlat11.xyz = u_xlat23.zyx + vec3(31.3199997, 31.3199997, 31.3199997);
			                    u_xlat32 = dot(u_xlat23.xyz, u_xlat11.xyz);
			                    u_xlat23.xyz = vec3(u_xlat32) + u_xlat23.xyz;
			                    u_xlat32 = u_xlat23.y + u_xlat23.x;
			                    u_xlat32 = u_xlat23.z * u_xlat32;
			                    u_xlat32 = fract(u_xlat32);
			                    u_xlat32 = u_xlat32 * 2.0 + -1.0;
			                    u_xlat9 = u_xlat32 * 0.100000001 + u_xlat9;
			                }
			                u_xlat32 = u_xlat9 * 0.200000003 + 0.0199999996;
			                u_xlat10.x = float(0.0);
			                for(int u_xlati_loop_4 = int(0) ; u_xlati_loop_4<5 ; u_xlati_loop_4++)
			                {
			                    u_xlat5.z = float(u_xlati_loop_4);
			                    u_xlat11.xyz = u_xlat5.ywz * vec3(0.103100002, 0.103100002, 0.103100002);
			                    u_xlat11.xyz = fract(u_xlat11.xyz);
			                    u_xlat12.xyz = u_xlat11.zyx + vec3(31.3199997, 31.3199997, 31.3199997);
			                    u_xlat31 = dot(u_xlat11.xyz, u_xlat12.xyz);
			                    u_xlat11.xyz = vec3(u_xlat31) + u_xlat11.xyz;
			                    u_xlat31 = u_xlat11.y + u_xlat11.x;
			                    u_xlat31 = u_xlat11.z * u_xlat31;
			                    u_xlat31 = fract(u_xlat31);
			                    u_xlat31 = u_xlat31 * 2.0 + -1.0;
			                    u_xlat10.x = u_xlat31 * 0.100000001 + u_xlat10.x;
			                }
			                u_xlat31 = u_xlat10.x * 0.200000003 + 0.0199999996;
			                u_xlat6.x = u_xlat32 * u_xlat26.x + u_xlat6.x;
			                u_xlat5.x = u_xlat31 * u_xlat26.x + u_xlat5.x;
			                u_xlat23.xy = (-u_xlat7.xz) + u_xlat5.xy;
			                u_xlat31 = dot(u_xlat35.xy, u_xlat23.xy);
			                u_xlat32 = dot(u_xlat23.xy, u_xlat23.xy);
			                u_xlat31 = u_xlat31 / u_xlat32;
			                u_xlat31 = clamp(u_xlat31, 0.0, 1.0);
			                u_xlat23.xy = (-u_xlat23.xy) * vec2(u_xlat31) + u_xlat35.xy;
			                u_xlat31 = dot(u_xlat23.xy, u_xlat23.xy);
			                u_xlat5.z = sqrt(u_xlat31);
			                u_xlat23.xy = u_xlat0.xy + (-u_xlat6.xy);
			                u_xlat5.xy = u_xlat5.xy + (-u_xlat6.xy);
			                u_xlat6.x = dot(u_xlat23.xy, u_xlat5.xy);
			                u_xlat19 = dot(u_xlat5.xy, u_xlat5.xy);
			                u_xlat6.x = u_xlat6.x / u_xlat19;
			                u_xlat6.x = clamp(u_xlat6.x, 0.0, 1.0);
			                u_xlat5.xy = (-u_xlat5.xy) * u_xlat6.xx + u_xlat23.xy;
			                u_xlat5.x = dot(u_xlat5.xy, u_xlat5.xy);
			                u_xlat5.x = sqrt(u_xlat5.x);
			                u_xlat5.xz = min(u_xlat4.xx, u_xlat5.xz);
			                u_xlat4.x = (u_xlati46 != 0) ? u_xlat5.x : u_xlat5.z;
			                u_xlati46 = u_xlati34;
			            }
			            u_xlat5.x = u_xlat4.x * u_xlat20;
			            u_xlat41 = min(u_xlat41, u_xlat5.x);
			        }
			        u_xlati30 = u_xlati43;
			    }
			    u_xlat0.x = min(u_xlat41, 1.0);
			    u_xlat13.x = u_xlat0.x * 0.5;
			    u_xlat13.x = log2(u_xlat13.x);
			    u_xlat13.xy = u_xlat13.xx * vec2(_OuterGlowFalloff, _InnerGlowFalloff);
			    u_xlat13.xy = exp2(u_xlat13.xy);
			    u_xlat39 = (-_InnerGlowWidth) + _OuterGlowWidth;
			    u_xlat13.xy = u_xlat13.xy + (-vec2(vec2(_InnerGlowWidth, _InnerGlowWidth)));
			    u_xlat39 = float(1.0) / u_xlat39;
			    u_xlat13.x = u_xlat39 * u_xlat13.x;
			    u_xlat13.x = clamp(u_xlat13.x, 0.0, 1.0);
			    u_xlat39 = u_xlat13.x * -2.0 + 3.0;
			    u_xlat13.x = u_xlat13.x * u_xlat13.x;
			    u_xlat13.x = (-u_xlat39) * u_xlat13.x + 1.0;
			    u_xlat1 = u_xlat13.xxxx * _OuterGlowColor;
			    u_xlat39 = (-_InnerGlowWidth) + 0.270000011;
			    u_xlat39 = float(1.0) / u_xlat39;
			    u_xlat26.x = u_xlat39 * u_xlat13.y;
			    u_xlat26.x = clamp(u_xlat26.x, 0.0, 1.0);
			    u_xlat39 = u_xlat26.x * -2.0 + 3.0;
			    u_xlat26.x = u_xlat26.x * u_xlat26.x;
			    u_xlat26.x = (-u_xlat39) * u_xlat26.x + 1.0;
			    u_xlat2 = (-u_xlat13.xxxx) * _OuterGlowColor + _InnerGlowColor;
			    u_xlat1 = u_xlat26.xxxx * u_xlat2 + u_xlat1;
			    u_xlatb0 = u_xlat0.x>=_InnerGlowWidth;
			    u_xlat0.x = (u_xlatb0) ? 0.0 : 1.0;
			    u_xlat2 = (-u_xlat1) + _InnerGlowColor;
			    u_xlat0 = u_xlat0.xxxx * u_xlat2 + u_xlat1;
			    u_xlat2.x = 0.300000012 / _QuadYScale;
			    u_xlat15 = (-u_xlat2.x) + 1.0;
			    u_xlat28 = (-u_xlat15) + vs_TEXCOORD0.y;
			    u_xlat41 = float(1.0) / u_xlat2.x;
			    u_xlat28 = u_xlat41 * u_xlat28;
			    u_xlat28 = clamp(u_xlat28, 0.0, 1.0);
			    u_xlat3.x = u_xlat28 * -2.0 + 3.0;
			    u_xlat28 = u_xlat28 * u_xlat28;
			    u_xlat28 = u_xlat28 * u_xlat3.x;
			    u_xlatb15 = vs_TEXCOORD0.y>=u_xlat15;
			    u_xlat15 = u_xlatb15 ? 1.0 : float(0.0);
			    u_xlat15 = u_xlat15 * u_xlat28;
			    u_xlat0 = vec4(u_xlat15) * (-u_xlat0) + u_xlat0;
			    u_xlat15 = u_xlat2.x + (-vs_TEXCOORD0.y);
			    u_xlat15 = u_xlat41 * u_xlat15;
			    u_xlat15 = clamp(u_xlat15, 0.0, 1.0);
			    u_xlat28 = u_xlat15 * -2.0 + 3.0;
			    u_xlat15 = u_xlat15 * u_xlat15;
			    u_xlat15 = u_xlat15 * u_xlat28;
			    u_xlatb2 = u_xlat2.x>=vs_TEXCOORD0.y;
			    u_xlat2.x = u_xlatb2 ? 1.0 : float(0.0);
			    u_xlat2.x = u_xlat2.x * u_xlat15;
			    u_xlat0 = u_xlat2.xxxx * (-u_xlat0) + u_xlat0;
			    SV_Target0 = u_xlat0;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
