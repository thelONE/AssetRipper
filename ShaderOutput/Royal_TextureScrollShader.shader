Shader "Royal/TextureScrollShader" {
	Properties {
		[HideInInspector] _TextureGroupCount ("Texture Group Count", Float) = 0
		[HideInInspector] _IsCurved ("Is Curved", Float) = 0
		[HideInInspector] _XFlip ("X Flip", Float) = 0
		[HideInInspector] _VOffsetMultiplier ("V Offset", Vector) = (0,0,0,0)
		[HideInInspector] _FlowSpeedArray ("Scroll Speeds", Vector) = (0,0,0,0)
		[HideInInspector] _FlowDirectionArray ("Flow Directions", Vector) = (0,0,0,0)
		[HideInInspector] _FramesPerSecond ("Frames Per Second", Vector) = (0,0,0,0)
		[HideInInspector] _RandomTimeOffset ("Random Time Offset", Float) = 0
		[HideInInspector] _TextureAtlas1 ("Texture Atlas 1", 2D) = "white" {}
		[HideInInspector] _TextureAtlas2 ("Texture Atlas 2", 2D) = "white" {}
		[HideInInspector] _TextureAtlas3 ("Texture Atlas 3", 2D) = "white" {}
		[HideInInspector] _TextureAtlas4 ("Texture Atlas 4", 2D) = "white" {}
		[HideInInspector] _TextureSampleLengths ("Texture Atlas Data 1", Vector) = (0,0,0,0)
		_BevelScalar ("Bevel Scalar", Range(1, 19)) = 1
		[NoScaleOffset] _MagnetMaskTex ("Magnet Mask Texture", 2D) = "white" {}
		[HideInInspector] _ScrollFadeStartTime ("Head is moving", Float) = 0
		[HideInInspector] _FadeCell ("Fade Cell", Float) = 0
		[Toggle(PATH)] _PathingEnabled ("Enable Pathing", Float) = 0
		[HideInInspector] _MyPathIndex ("My Path Index", Float) = 0
		[HideInInspector] _PathStartOffset ("Path Start Offset", Float) = 0
		[HideInInspector] _PathLength ("Path Length", Float) = 0
		[HideInInspector] _PathDataA ("Path Data A", Vector) = (0,0,0,0)
		[HideInInspector] _PathDataB ("Path Data B", Vector) = (0,0,0,0)
		[HideInInspector] _PathDataC ("Path Data C", Vector) = (0,0,0,0)
		[HideInInspector] _PathDataD ("Path Data D", Vector) = (0,0,0,0)
		[Toggle(FLOWMAP)] _FlowMapEnabled ("Enable Flow Map", Float) = 0
		[NoScaleOffset] _FlowMap ("Flow Map", 2D) = "black" {}
		_MinFlowThreshold ("Minimum Flow Threshold", Float) = 0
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
			uniform 	mediump float _TextureGroupCount;
			uniform 	mediump vec4 _TextureSampleLengths;
			uniform 	vec4 _FlowSpeedArray;
			uniform 	vec4 _FlowDirectionArray;
			uniform 	mediump float _XFlip;
			uniform 	mediump float _IsCurved;
			uniform 	mediump float _BevelScalar;
			uniform 	mediump float _MyPathIndex;
			uniform 	mediump float _PathStartOffset;
			uniform 	mediump float _PathLength;
			uniform 	float _ScrollFadeStartTime;
			uniform 	mediump float _FadeCell;
			uniform 	mediump float _RandomTimeOffset;
			uniform lowp sampler2D _TextureAtlas1;
			uniform lowp sampler2D _TextureAtlas2;
			uniform lowp sampler2D _TextureAtlas3;
			uniform lowp sampler2D _TextureAtlas4;
			uniform lowp sampler2D _MagnetMaskTex;
			varying highp vec2 vs_TEXCOORD0;
			#define SV_Target0 gl_FragData[0]
			vec4 u_xlat0;
			lowp float u_xlat10_0;
			bvec2 u_xlatb0;
			vec2 u_xlat1;
			vec4 u_xlat2;
			mediump vec4 u_xlat16_2;
			lowp vec4 u_xlat10_2;
			vec4 u_xlat3;
			lowp vec4 u_xlat10_3;
			bool u_xlatb3;
			float u_xlat4;
			int u_xlati4;
			bool u_xlatb4;
			mediump float u_xlat16_5;
			lowp vec4 u_xlat10_5;
			mediump vec2 u_xlat16_6;
			vec2 u_xlat7;
			int u_xlati7;
			bool u_xlatb7;
			mediump float u_xlat16_9;
			bool u_xlatb10;
			float u_xlat11;
			bool u_xlatb11;
			mediump vec2 u_xlat16_13;
			float u_xlat14;
			bool u_xlatb14;
			float u_xlat15;
			float u_xlat17;
			bool u_xlatb17;
			float u_xlat18;
			bool u_xlatb18;
			float u_xlat21;
			bool u_xlatb21;
			float u_xlat22;
			bool u_xlatb22;
			float u_xlat24;
			bool u_xlatb24;
			float u_xlat25;
			bool u_xlatb25;
			void main()
			{
			    u_xlatb0.xy = equal(vec4(_IsCurved, _MyPathIndex, _IsCurved, _IsCurved), vec4(1.0, 0.0, 0.0, 0.0)).xy;
			    if(u_xlatb0.x){
			        u_xlatb14 = _XFlip==1.0;
			        u_xlat21 = (-vs_TEXCOORD0.x) + 1.0;
			        u_xlat1.x = (u_xlatb14) ? u_xlat21 : vs_TEXCOORD0.x;
			        u_xlat16_2.x = (u_xlatb14) ? -1.0 : 1.0;
			        u_xlat14 = log2(u_xlat1.x);
			        u_xlat14 = u_xlat14 * _BevelScalar;
			        u_xlat3.x = exp2(u_xlat14);
			        u_xlat14 = log2(vs_TEXCOORD0.y);
			        u_xlat14 = u_xlat14 * _BevelScalar;
			        u_xlat1.y = exp2(u_xlat14);
			        u_xlat14 = u_xlat1.x + (-vs_TEXCOORD0.y);
			        u_xlatb14 = u_xlat14<0.0;
			        u_xlat3.y = vs_TEXCOORD0.y;
			        u_xlat21 = dot(u_xlat3.xy, u_xlat3.xy);
			        u_xlat21 = sqrt(u_xlat21);
			        u_xlat15 = dot(u_xlat1.xy, u_xlat1.xy);
			        u_xlat15 = sqrt(u_xlat15);
			        u_xlat14 = (u_xlatb14) ? u_xlat21 : u_xlat15;
			        u_xlatb21 = u_xlat14>=1.0;
			        u_xlat21 = (u_xlatb21) ? 0.0 : 1.0;
			        u_xlat15 = min(abs(u_xlat1.x), abs(vs_TEXCOORD0.y));
			        u_xlat22 = max(abs(u_xlat1.x), abs(vs_TEXCOORD0.y));
			        u_xlat22 = float(1.0) / u_xlat22;
			        u_xlat15 = u_xlat22 * u_xlat15;
			        u_xlat22 = u_xlat15 * u_xlat15;
			        u_xlat3.x = u_xlat22 * 0.0208350997 + -0.0851330012;
			        u_xlat3.x = u_xlat22 * u_xlat3.x + 0.180141002;
			        u_xlat3.x = u_xlat22 * u_xlat3.x + -0.330299497;
			        u_xlat22 = u_xlat22 * u_xlat3.x + 0.999866009;
			        u_xlat3.x = u_xlat22 * u_xlat15;
			        u_xlatb10 = abs(u_xlat1.x)<abs(vs_TEXCOORD0.y);
			        u_xlat3.x = u_xlat3.x * -2.0 + 1.57079637;
			        u_xlat3.x = u_xlatb10 ? u_xlat3.x : float(0.0);
			        u_xlat15 = u_xlat15 * u_xlat22 + u_xlat3.x;
			        u_xlatb22 = u_xlat1.x<(-u_xlat1.x);
			        u_xlat22 = u_xlatb22 ? -3.14159274 : float(0.0);
			        u_xlat15 = u_xlat22 + u_xlat15;
			        u_xlat22 = min(u_xlat1.x, vs_TEXCOORD0.y);
			        u_xlat3.x = max(u_xlat1.x, vs_TEXCOORD0.y);
			        u_xlatb22 = u_xlat22<(-u_xlat22);
			        u_xlatb3 = u_xlat3.x>=(-u_xlat3.x);
			        u_xlatb22 = u_xlatb22 && u_xlatb3;
			        u_xlat15 = (u_xlatb22) ? (-u_xlat15) : u_xlat15;
			        u_xlat15 = u_xlat15 * 0.5;
			    } else {
			        u_xlat1.x = vs_TEXCOORD0.x;
			        u_xlat14 = float(0.0);
			        u_xlat21 = float(0.0);
			        u_xlat15 = 0.0;
			        u_xlat16_2.x = 1.0;
			    }
			    u_xlat14 = u_xlat14 * _IsCurved;
			    u_xlat16_9 = (-_IsCurved) + 1.0;
			    u_xlat22 = u_xlat1.x * u_xlat16_9;
			    u_xlat3.x = u_xlat14 * u_xlat16_2.x + u_xlat22;
			    u_xlat14 = u_xlat16_9 * vs_TEXCOORD0.y;
			    u_xlat14 = _IsCurved * u_xlat15 + u_xlat14;
			    u_xlat15 = _IsCurved * 1.21500003 + u_xlat16_9;
			    u_xlat22 = u_xlat14 * u_xlat15;
			    u_xlatb4 = 0.0<_TextureGroupCount;
			    if(u_xlatb4){
			        u_xlat4 = _Time.y * _FlowSpeedArray.x;
			        u_xlatb11 = u_xlat4>=(-u_xlat4);
			        u_xlat4 = fract(abs(u_xlat4));
			        u_xlat4 = (u_xlatb11) ? u_xlat4 : (-u_xlat4);
			        u_xlat16_2.x = _MyPathIndex + _PathStartOffset;
			        u_xlat11 = u_xlat14 * u_xlat15 + u_xlat16_2.x;
			        u_xlat11 = u_xlat11 / _TextureSampleLengths.x;
			        u_xlat4 = u_xlat4 * _FlowDirectionArray.x + _RandomTimeOffset;
			        u_xlat3.y = (-u_xlat4) + u_xlat11;
			        u_xlat10_2 = texture2D(_TextureAtlas1, u_xlat3.xy);
			        u_xlat16_2 = u_xlat10_2.wwww * u_xlat10_2;
			        u_xlati4 = 1;
			    } else {
			        u_xlat16_2.x = float(0.0);
			        u_xlat16_2.y = float(0.0);
			        u_xlat16_2.z = float(0.0);
			        u_xlat16_2.w = float(0.0);
			        u_xlati4 = 0;
			    }
			    u_xlat16_5 = float(u_xlati4);
			    u_xlatb11 = u_xlat16_5<_TextureGroupCount;
			    if(u_xlatb11){
			        u_xlat18 = _Time.y * _FlowSpeedArray.y;
			        u_xlatb25 = u_xlat18>=(-u_xlat18);
			        u_xlat18 = fract(abs(u_xlat18));
			        u_xlat18 = (u_xlatb25) ? u_xlat18 : (-u_xlat18);
			        u_xlat16_5 = _MyPathIndex + _PathStartOffset;
			        u_xlat25 = u_xlat14 * u_xlat15 + u_xlat16_5;
			        u_xlat25 = u_xlat25 / _TextureSampleLengths.y;
			        u_xlat18 = u_xlat18 * _FlowDirectionArray.y + _RandomTimeOffset;
			        u_xlat3.z = (-u_xlat18) + u_xlat25;
			        u_xlat10_5 = texture2D(_TextureAtlas2, u_xlat3.xz);
			        u_xlat16_2 = u_xlat10_5 * u_xlat10_5.wwww + u_xlat16_2;
			        u_xlati4 = 2;
			    }
			    u_xlat16_6.x = float(u_xlati4);
			    u_xlatb17 = u_xlat16_6.x<_TextureGroupCount;
			    u_xlatb17 = u_xlatb17 && u_xlatb11;
			    if(u_xlatb17){
			        u_xlat11 = _Time.y * _FlowSpeedArray.z;
			        u_xlatb18 = u_xlat11>=(-u_xlat11);
			        u_xlat11 = fract(abs(u_xlat11));
			        u_xlat11 = (u_xlatb18) ? u_xlat11 : (-u_xlat11);
			        u_xlat16_6.x = _MyPathIndex + _PathStartOffset;
			        u_xlat18 = u_xlat14 * u_xlat15 + u_xlat16_6.x;
			        u_xlat18 = u_xlat18 / _TextureSampleLengths.z;
			        u_xlat11 = u_xlat11 * _FlowDirectionArray.z + _RandomTimeOffset;
			        u_xlat3.w = (-u_xlat11) + u_xlat18;
			        u_xlat10_5 = texture2D(_TextureAtlas3, u_xlat3.xw);
			        u_xlat16_2 = u_xlat10_5 * u_xlat10_5.wwww + u_xlat16_2;
			        u_xlati4 = 3;
			    }
			    u_xlat16_6.x = float(u_xlati4);
			    u_xlatb24 = u_xlat16_6.x<_TextureGroupCount;
			    u_xlatb17 = u_xlatb24 && u_xlatb17;
			    if(u_xlatb17){
			        u_xlat17 = _Time.y * _FlowSpeedArray.w;
			        u_xlatb24 = u_xlat17>=(-u_xlat17);
			        u_xlat17 = fract(abs(u_xlat17));
			        u_xlat17 = (u_xlatb24) ? u_xlat17 : (-u_xlat17);
			        u_xlat16_6.x = _MyPathIndex + _PathStartOffset;
			        u_xlat24 = u_xlat14 * u_xlat15 + u_xlat16_6.x;
			        u_xlat24 = u_xlat24 / _TextureSampleLengths.w;
			        u_xlat17 = u_xlat17 * _FlowDirectionArray.w + _RandomTimeOffset;
			        u_xlat3.y = (-u_xlat17) + u_xlat24;
			        u_xlat10_3 = texture2D(_TextureAtlas4, u_xlat3.xy);
			        u_xlat16_2 = u_xlat10_3 * u_xlat10_3.wwww + u_xlat16_2;
			    }
			    u_xlat3.x = (-u_xlat21) + 1.0;
			    u_xlat0.x = (u_xlatb0.x) ? 0.0 : u_xlat3.x;
			    u_xlat0.x = u_xlat0.x + u_xlat21;
			    u_xlat2 = u_xlat0.xxxx * u_xlat16_2;
			    u_xlat16_6.x = (u_xlatb0.y) ? 1.0 : 0.0;
			    u_xlat16_13.x = _PathLength + -1.0;
			    u_xlatb0.x = u_xlat16_13.x==_MyPathIndex;
			    u_xlatb7 = _MyPathIndex!=0.0;
			    u_xlatb0.x = u_xlatb7 && u_xlatb0.x;
			    u_xlat16_13.xy = (u_xlatb0.x) ? vec2(1.0, -1.0) : vec2(0.0, 1.0);
			    u_xlat1.y = vs_TEXCOORD0.y;
			    u_xlat0.xy = u_xlat16_13.yy * u_xlat1.xy + u_xlat16_13.xx;
			    u_xlat10_0 = texture2D(_MagnetMaskTex, u_xlat0.xy).x;
			    u_xlat16_6.x = u_xlat16_13.x + u_xlat16_6.x;
			    u_xlat16_6.x = min(u_xlat16_6.x, 1.0);
			    u_xlat16_6.x = (-u_xlat16_6.x) + 1.0;
			    u_xlat7.x = (-u_xlat10_0) + 1.0;
			    u_xlat0.x = u_xlat16_6.x * u_xlat7.x + u_xlat10_0;
			    u_xlat2 = u_xlat0.xxxx * u_xlat2;
			    u_xlatb0.x = _FadeCell!=0.0;
			    u_xlati7 = int((_FadeCell>=0.0) ? -1 : 0);
			    u_xlatb7 = u_xlati7==0;
			    u_xlatb7 = u_xlatb7 && u_xlatb0.x;
			    u_xlat16_6.xy = (bool(u_xlatb7)) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
			    u_xlat7.x = _Time.y + (-_ScrollFadeStartTime);
			    u_xlat21 = _IsCurved * 0.0250000004 + 0.25999999;
			    u_xlat7.x = u_xlat7.x / u_xlat21;
			    u_xlatb21 = u_xlat7.x>=(-u_xlat7.x);
			    u_xlat7.x = fract(abs(u_xlat7.x));
			    u_xlat7.x = (u_xlatb21) ? u_xlat7.x : (-u_xlat7.x);
			    u_xlat14 = (-u_xlat14) * u_xlat15 + 1.0;
			    u_xlat21 = u_xlat22 * u_xlat16_6.y;
			    u_xlat7.y = u_xlat16_6.x * u_xlat14 + u_xlat21;
			    u_xlat21 = u_xlat7.x + -0.0500000007;
			    u_xlat7.xy = (-vec2(u_xlat21)) + u_xlat7.xy;
			    u_xlat7.x = float(1.0) / u_xlat7.x;
			    u_xlat7.x = u_xlat7.x * u_xlat7.y;
			    u_xlat7.x = clamp(u_xlat7.x, 0.0, 1.0);
			    u_xlat14 = u_xlat7.x * -2.0 + 3.0;
			    u_xlat7.x = u_xlat7.x * u_xlat7.x;
			    u_xlat7.x = u_xlat7.x * u_xlat14;
			    u_xlat16_6.x = (u_xlatb0.x) ? 0.0 : 1.0;
			    u_xlat0.x = u_xlatb0.x ? u_xlat7.x : float(0.0);
			    u_xlat0.x = u_xlat0.x + u_xlat16_6.x;
			    u_xlat0 = u_xlat0.xxxx * u_xlat2;
			    SV_Target0 = u_xlat0;
			    return;
			}
			
			#endif
			
			ENDGLSL
		}
	}
}
