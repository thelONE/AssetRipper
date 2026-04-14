// ============================================================================
// Royal/ShinyFXRotatable - Cg/HLSL 转换版
// ============================================================================
// 【着色器用途】
// 这是一个"可旋转闪光特效"着色器，用于Sprite精灵图上。
// 它在精灵图表面叠加一条可旋转角度的高光条纹（闪光带），
// 常见于卡牌游戏中卡片的"闪亮"效果。
//
// 【核心原理】
// 1. 把UV坐标转换到图集空间(Atlas UV)，然后居中到(-0.5, 0.5)范围
// 2. 用 _ShineAngle 角度旋转UV，投影到一维方向上
// 3. 根据 _ShinyFX_Pos_1 控制闪光条的位置
// 4. 用 smoothstep 式的平滑过渡（手动实现的 3t^2 - 2t^3）生成闪光强度
// 5. 闪光强度 * _ShinyFX_Intensity_1 叠加到原始颜色上
// ============================================================================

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

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------
            // 【Uniform 变量声明】
            // _AtlasUV: 图集中精灵的UV范围 (xMin, xMax, yMin, yMax)
            // _SpriteFade: 精灵整体淡入淡出控制
            // _ShinyFX_Pos_1: 闪光条当前位置 (0~1)
            // _ShinyFX_Size_1: 闪光条宽度
            // _ShinyFX_Smooth_1: 边缘平滑过渡范围
            // _ShinyFX_Intensity_1: 闪光亮度强度
            // _ShineAngle: 闪光条旋转角度（度数）
            // ----------------------------------------------------------
            sampler2D _MainTex;
            float4 _AtlasUV;
            float _SpriteFade;
            float _ShinyFX_Pos_1;
            float _ShinyFX_Size_1;
            float _ShinyFX_Smooth_1;
            float _ShinyFX_Intensity_1;
            float _ShineAngle;

            // ----------------------------------------------------------
            // 【顶点输入结构体】
            // 精灵渲染需要：位置、顶点颜色、UV坐标
            // ----------------------------------------------------------
            struct appdata
            {
                float4 vertex : POSITION;
                float4 color : COLOR;
                float2 texcoord : TEXCOORD0;
            };

            // ----------------------------------------------------------
            // 【顶点到片元的传递结构体】
            // ----------------------------------------------------------
            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float4 color : COLOR0;
            };

            // ----------------------------------------------------------
            // 【顶点着色器】
            // 标准的精灵顶点变换：模型空间 → 裁剪空间，传递UV和顶点颜色。
            // ----------------------------------------------------------
            v2f vert(appdata v)
            {
                v2f o;
                o.uv = v.texcoord;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.color = v.color;
                return o;
            }

            // ----------------------------------------------------------
            // 【片元着色器】
            // 这是闪光效果的核心逻辑。
            // ----------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target
            {
                // --- 步骤1: 将UV从图集空间归一化到(0,1)范围，再居中到(-0.5, 0.5) ---
                // 为什么要这样做？因为精灵可能是图集的一部分，
                // 我们需要在精灵自身的局部坐标系中计算闪光位置。
                float2 normalizedUV = (i.uv - _AtlasUV.xz) / (_AtlasUV.yw - _AtlasUV.xz);
                float2 centeredUV = normalizedUV - 0.5;

                // --- 步骤2: 根据 _ShineAngle 旋转UV方向 ---
                // 将角度从"度"转换为"弧度"，然后用cos/sin投影到旋转方向上。
                // 这样闪光条就可以沿任意角度扫过精灵。
                float angleRad = _ShineAngle * 0.0174532924; // 度 → 弧度
                float2 rotDir = float2(cos(angleRad), sin(-angleRad));
                float projectedPos = dot(rotDir, centeredUV) + 0.5;

                // --- 步骤3: 计算闪光条中心位置 ---
                // _ShinyFX_Pos_1 范围0~1，映射到 -0.5 ~ 1.5 的范围
                float shineCenter = _ShinyFX_Pos_1 * 2.0 - 0.5;

                // --- 步骤4: 计算到闪光条的距离，生成平滑的闪光强度 ---
                // 这里手动实现了 smoothstep 效果：t = 3t^2 - 2t^3
                float distToCenter = abs(shineCenter - projectedPos);
                float outerEdge = _ShinyFX_Smooth_1 + _ShinyFX_Size_1;
                float rawFactor = (distToCenter - outerEdge) / (_ShinyFX_Size_1 - outerEdge);
                float clampedFactor = saturate(rawFactor);
                float smoothFactor = clampedFactor * clampedFactor * (3.0 - 2.0 * clampedFactor);

                // --- 步骤5: 采样主纹理，叠加闪光，输出最终颜色 ---
                fixed4 texColor = tex2D(_MainTex, i.uv);
                float3 finalRGB = texColor.rgb + smoothFactor * _ShinyFX_Intensity_1;
                float finalAlpha = texColor.a * _SpriteFade;

                return fixed4(finalRGB, finalAlpha) * i.color;
            }

            ENDCG
        }
    }
}

// ============================================================================
// 【原始 GLSL 代码保留】
// 以下是 AssetRipper 导出的原始 GLSLPROGRAM 代码，供参考对照。
// ============================================================================
/*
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
*/
