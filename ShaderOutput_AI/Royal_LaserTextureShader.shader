// ============================================================================
// Royal/LaserTextureShader - Cg/HLSL 版本
// ============================================================================
// 整体说明：
// 这是一个激光束纹理着色器。它模拟了一道从下往上扫描的激光效果。
// 激光有三层：主纹理（激光本体）、内层纹理（快速滚动的能量流）、
// 外层纹理（慢速滚动的光晕）。三层混合在一起产生丰富的视觉效果。
// 激光有一个"发射动画"——从开始时间算起，激光头部逐渐向上移动。
// 激光头部边缘有渐变（通过 clamp+乘以 25 实现淡入效果）。
// ============================================================================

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

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------------
            // 属性声明
            // ----------------------------------------------------------------
            sampler2D _MainTex;       // 主纹理（激光本体的颜色和形状）
            sampler2D _InnerTex;      // 内层纹理（激光内部快速流动的能量效果）
            sampler2D _OuterTex;      // 外层纹理（激光外围的光晕效果）
            float _InnerSpeed;        // 内层纹理滚动速度
            float _OuterSpeed;        // 外层纹理滚动速度
            float _TileValue;         // 纹理平铺（重复）的倍数——值越大，纹理越密集
            float _MoveDuration;      // 激光从底部移动到顶部的持续时间
            float _LaserStartTime;    // 激光发射的起始时间
            // 注意：_Time 由 UnityCG.cginc 自动提供，不需要手动声明

            // ----------------------------------------------------------------
            // 顶点输入结构体
            // ----------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;    // 顶点位置
                float2 uv : TEXCOORD0;       // UV 坐标
            };

            // ----------------------------------------------------------------
            // 顶点到片元的插值数据
            // ----------------------------------------------------------------
            struct v2f {
                float4 pos : SV_POSITION;    // 裁剪空间坐标
                float2 uv : TEXCOORD0;       // UV 坐标
            };

            // ----------------------------------------------------------------
            // 顶点着色器：标准的空间变换，没有特殊处理
            // ----------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                return o;
            }

            // ----------------------------------------------------------------
            // 片元着色器：激光效果的核心计算
            // ----------------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target {
                // === 第一步：计算激光头部的位置 ===
                // 用当前时间减去发射时间，除以移动持续时间，得到激光头部走了多远
                // 再减去当前像素的 Y 坐标，判断这个像素是否已经被激光覆盖
                float laserProgress = (_Time.y - _LaserStartTime) / _MoveDuration;
                float distFromHead = laserProgress - i.uv.y;

                // 激光头部前方 0.03 以内的像素如果还没被覆盖，就丢弃（不绘制）
                // discard 就像说"这个像素不要了"，它就变成透明的
                float headEdge = distFromHead + 0.03;
                if (headEdge < 0.0) {
                    discard;
                }

                // === 第二步：采样主纹理 ===
                // 主纹理用原始 X 坐标和 headEdge 作为 UV
                float2 mainUV = float2(i.uv.x, headEdge);
                float4 mainColor = tex2D(_MainTex, mainUV);

                // === 第三步：计算内层和外层纹理的滚动 UV ===
                // _TileValue 控制纹理重复密度，_Time.y 乘以速度让纹理持续滚动
                float tiledY = headEdge * _TileValue;
                float innerScrollY = _Time.y * _InnerSpeed + tiledY;
                float outerScrollY = _Time.y * _OuterSpeed + tiledY;

                // === 第四步：计算头部淡入系数 ===
                // 乘以 25 再 clamp 到 0~1，让激光头部有一个窄窄的渐变过渡
                float headFade = saturate(tiledY * 25.0);

                // === 第五步：采样内层和外层纹理 ===
                // 注意：X 坐标用 vs_TEXCOORD0.x（原始 UV），Y 坐标用滚动后的值
                float4 innerColor = tex2D(_InnerTex, float2(i.uv.x, innerScrollY));
                float4 outerColor = tex2D(_OuterTex, float2(i.uv.x, outerScrollY));

                // === 第六步：混合三层纹理 ===

                // 外层：用 alpha 预乘颜色（outerColor.w * outerColor），让透明部分自然消失
                float4 outerPremul = outerColor.wwww * outerColor;

                // 内层：alpha 缩小到 25%，颜色也按比例缩小，营造微弱的内部流动感
                float innerAlpha = innerColor.w * 0.25;
                float3 innerRGB = innerColor.xyz * innerAlpha;
                float innerAlphaSq = innerAlpha * innerAlpha;

                // 主纹理预乘 alpha + 加上内层效果
                float4 combined = mainColor * mainColor.wwww + float4(innerRGB, innerAlphaSq);

                // 外层增强 1.2 倍亮度，用 alpha 做 lerp 混合
                // 这里相当于：根据主纹理的 alpha 在"外层效果"和"当前混合结果"之间插值
                float4 outerBoosted = outerPremul * float4(1.2, 1.2, 1.2, 1.0);
                float4 diff = combined - outerBoosted;
                float4 blended = combined.wwww * diff + outerBoosted;

                // 最终 alpha 再增强 1.2 倍
                blended = blended * float4(1.0, 1.0, 1.0, 1.2);

                // === 第七步：应用头部淡入系数 ===
                float4 finalColor = headFade * blended;

                return finalColor;
            }
            ENDCG
        }
    }
}

/*
=== 原始反编译 GLSL 代码（供参考）===
以下是从游戏资源中提取的原始 GLES GLSL 着色器代码。
上方的 Cg/HLSL 版本是基于此代码转换而来，功能完全等价。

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
*/
