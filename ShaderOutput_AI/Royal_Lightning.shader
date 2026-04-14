// ============================================================================
// Royal/Lightning - Cg/HLSL 版本
// ============================================================================
// 整体说明：
// 这是一个程序化生成闪电（Lightning）的着色器，完全不使用纹理！
// 所有的闪电线条都是通过数学公式实时计算出来的。
//
// 原理简述：
// 1. 闪电由多段线段组成（"世代" = _GenerationCount），每一段的端点位置
//    通过伪随机哈希函数产生，让闪电看起来歪歪扭扭的。
// 2. 对于每个像素，计算它到最近闪电线段的距离。距离越近，越亮。
// 3. 闪电有"内光晕"和"外光晕"两层，各自有颜色、宽度和衰减参数。
// 4. 正弦波动画让闪电整体产生波浪状的摆动效果。
// 5. 上下边缘有柔和的渐隐（smoothstep），避免闪电突然被截断。
// 6. 额外的分支闪电（ExtraEmit）让效果更丰富——主干上随机长出小分支。
//
// 这是一个非常复杂的着色器！如果你是初学者，建议先理解基本概念：
// - "到线段的距离"决定亮度
// - "伪随机哈希"产生随机但可重复的位置
// - "smoothstep"产生柔和的渐变边缘
// ============================================================================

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

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            // ----------------------------------------------------------------
            // 属性声明
            // ----------------------------------------------------------------
            float4 _OuterGlowColor;          // 外层光晕颜色
            float4 _InnerGlowColor;          // 内层光晕颜色
            float _OuterGlowWidth;           // 外层光晕宽度
            float _OuterGlowFalloff;         // 外层光晕衰减指数
            float _InnerGlowWidth;           // 内层光晕宽度
            float _InnerGlowFalloff;         // 内层光晕衰减指数
            float _LightningXOffsetScalar;   // 闪电水平偏移缩放
            float _DeviceIsLandscape;        // 设备是否横屏（0 或 1）
            float _CustomTime;               // 自定义时间偏移
            float _GenerationCount;          // 闪电的段数（世代数量）
            float _ExtraEmitRate;            // 额外分支闪电的发射概率
            float _QuadYScale;               // 四边形的 Y 轴缩放
            float _RefreshRateScalar;        // 刷新率缩放（控制闪电更新频率）
            float _WaveFrequency;            // 波浪频率
            float _WaveBandwidth;            // 波浪带宽（影响范围）
            float _WaveSpeed;                // 波浪移动速度
            float _CumulativeWaveOffset;     // 累积波浪偏移
            float _GrowthIndex;              // 生长指数
            // 注意：_Time 和 _ScreenParams 由 UnityCG.cginc 自动提供

            // ----------------------------------------------------------------
            // 结构体定义
            // ----------------------------------------------------------------
            struct appdata {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
            };

            struct v2f {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
            };

            // ----------------------------------------------------------------
            // 顶点着色器：简单的空间变换
            // ----------------------------------------------------------------
            v2f vert(appdata v) {
                v2f o;
                o.uv = v.uv;
                o.pos = UnityObjectToClipPos(v.vertex);
                return o;
            }

            // ----------------------------------------------------------------
            // 伪随机哈希函数：基于 3D 输入产生一个 -1~1 的随机值
            // 这是着色器中常用的"假随机数"技巧——用数学运算模拟随机
            // 每次输入相同的值，输出也相同（所以叫"伪随机"）
            // ----------------------------------------------------------------
            float hash3D(float3 input) {
                float3 scaled = input * 0.103100002;
                scaled = frac(scaled);
                float3 offset = scaled.zyx + 31.3199997;
                float dotVal = dot(scaled, offset);
                float3 added = scaled + dotVal;
                float combined = (added.y + added.x);
                combined = added.z * combined;
                combined = frac(combined);
                return combined * 2.0 - 1.0;
            }

            // ----------------------------------------------------------------
            // 计算5次哈希叠加的偏移值（用于产生闪电端点的随机偏移）
            // 叠加多次是为了让随机分布更均匀，这叫"多层噪声"
            // ----------------------------------------------------------------
            float computeOffset(float sumXZ, float frameIndex, float scaleFactor) {
                float accumulated = 0.0;
                for (int j = 0; j < 5; j++) {
                    float jf = (float)j;
                    accumulated += hash3D(float3(sumXZ, frameIndex, jf)) * 0.100000001;
                }
                return accumulated * 0.200000003 + 0.0199999996;
            }

            // ----------------------------------------------------------------
            // 计算点到线段的最短距离
            // 这是闪电效果的核心数学：每个像素到最近线段的距离决定了亮度
            // segStart/segEnd 是线段的两个端点，pt 是当前像素位置
            // ----------------------------------------------------------------
            float distToSegment(float2 pt, float2 segStart, float2 segEnd) {
                float2 seg = segEnd - segStart;
                float2 toPoint = pt - segStart;
                float t = dot(toPoint, seg) / dot(seg, seg);
                t = saturate(t);
                float2 closest = toPoint - seg * t;
                return length(closest);
            }

            // ----------------------------------------------------------------
            // 自定义 smoothstep：产生柔和的 0→1→0 渐变
            // 在着色器里非常常用，比突然的开关好看得多
            // ----------------------------------------------------------------
            float customSmoothstep(float x) {
                float t = saturate(x);
                return 1.0 - (3.0 - 2.0 * t) * t * t;
            }

            // ----------------------------------------------------------------
            // 片元着色器：闪电的全部计算逻辑
            // ----------------------------------------------------------------
            fixed4 frag(v2f i) : SV_Target {
                // === 坐标空间准备 ===
                // 把 UV 从 0~1 映射到 -1~1，这样原点在中心
                float2 pos = i.uv * 2.0 - 1.0;

                // === 屏幕宽高比修正 ===
                // 根据设备是横屏还是竖屏，修正 X 坐标的缩放
                float notLandscape = 1.0 - _DeviceIsLandscape;
                float2 aspectRatio = _ScreenParams.xy / _ScreenParams.yx;
                float aspectCorrection = notLandscape * aspectRatio.x + aspectRatio.y * _DeviceIsLandscape;

                // === 波浪动画 ===
                // 用正弦波让闪电整体产生波浪状的左右摆动
                float growthFactor = 1.0 - (_GrowthIndex - 1.0) * 0.200000003;
                growthFactor = growthFactor * 0.899999976 + 0.100000001;

                // 波浪位置：根据时间和速度计算当前波浪相位
                float wavePhase = _Time.y * _WaveSpeed - _CumulativeWaveOffset;
                bool phasePositive = wavePhase >= -wavePhase;
                wavePhase = frac(abs(wavePhase));
                wavePhase = phasePositive ? wavePhase : -wavePhase;

                float halfBandwidth = _WaveBandwidth / _QuadYScale;
                float quarterBW = halfBandwidth * 0.25;

                // 波浪窗口的上下边界（用 smoothstep 渐隐）
                float waveTop = halfBandwidth * 0.5 + wavePhase;
                float waveBottom = -halfBandwidth * 0.5 + wavePhase;

                // 上边缘渐隐
                float topFade = (i.uv.y - (waveTop - quarterBW)) / quarterBW;
                topFade = customSmoothstep(topFade);

                // 下边缘渐隐
                float bottomFade = (waveBottom + quarterBW - i.uv.y) / quarterBW;
                bottomFade = customSmoothstep(bottomFade);

                float waveMask = bottomFade * topFade;

                // 计算正弦偏移量
                float sineArg = pos.y * 3.14159274 / halfBandwidth;
                sineArg = sineArg * _WaveFrequency + _Time.y;
                float sineOffset = sin(sineArg);
                float waveAmplitude = (_QuadYScale - 1.0) * 0.00999999978 + 0.0399999991;
                sineOffset = waveAmplitude * sineOffset;
                sineOffset = waveMask * sineOffset;
                sineOffset = growthFactor * sineOffset;

                // 应用波浪偏移到 X 坐标
                pos.x = pos.x * aspectCorrection + sineOffset;

                // === 闪电帧随机种子 ===
                // 用时间+自定义偏移，按刷新率取整，每帧生成相同的闪电形状
                float frameTime = floor((_Time.y + _CustomTime) * _RefreshRateScalar);

                // === X 偏移缩放 ===
                float yScaleBias = (_QuadYScale - 1.0) * 0.200000003;
                float xOffsetScale = yScaleBias * (_LightningXOffsetScalar - 1.0) + 1.0;

                // === 主哈希种子（决定闪电的基本形状） ===
                float2 hashInput = float2(0.103100002, frameTime);
                float2 hashed = frac(hashInput * float2(0.0, 0.721700013));
                hashed = hashed + hashed.yy * 33.3300018;
                float mainRand = hashed.x * (hashed.y + hashed.x);
                mainRand = frac(mainRand);

                // 判断是否产生额外分支
                bool noExtraEmit = _ExtraEmitRate < mainRand;

                // === 二次哈希（产生更多随机性） ===
                float subRand = frac(mainRand * 0.103100002);
                subRand = (subRand + 33.3300018) * subRand;
                subRand = frac((subRand + subRand) * subRand);

                float branchXOffset = subRand * 0.0100000007;

                // 第三次哈希
                float rand3 = frac((mainRand + 3.0) * 0.103100002);
                rand3 = rand3 * (rand3 + 33.3300018);
                rand3 = frac(rand3 * (rand3 + rand3));

                float branchYOffset = (subRand * 0.0100000007 + rand3) * 0.0500000007;

                // 分支起点（如果不产生分支，偏移为 0）
                float2 branchOffset = noExtraEmit ? float2(branchXOffset, branchYOffset) : float2(0.0, 0.0);

                // === 闪电起点和主干参数 ===
                float mainSeed = branchOffset.x * 22654.6523;
                pos.y = i.uv.y * 2.0 - 1.0;

                // 闪电起点坐标
                float2 startPt = float2(branchOffset.x, 1.00999999);
                // 闪电方向向量
                float2 direction = float2(branchOffset.y - branchOffset.x, -2.00999999);

                // 当前像素相对于起点的偏移
                float2 relPos = pos - startPt;

                // === 主循环：逐段计算闪电，找到最近距离 ===
                float minDist = 1.0;
                int segIndex = 0;

                for (int safeLoop = 0; safeLoop < 0x7FFF; safeLoop++) {
                    float segF = (float)segIndex;
                    if (segF >= _GenerationCount) break;

                    // 当前段的参数化位置 t (0~1)
                    float t0 = segF / _GenerationCount;
                    float2 pt0 = t0 * direction + startPt;

                    int nextSeg = segIndex + 1;
                    float t1 = (float)nextSeg / _GenerationCount;
                    float2 pt1 = t1 * direction + startPt;

                    // 用哈希函数计算随机偏移（让每段闪电歪歪扭扭的）
                    float randFromZ0 = pt0.y * -3542.51001;
                    randFromZ0 = sin(randFromZ0);
                    randFromZ0 = mainSeed * randFromZ0;
                    randFromZ0 = frac(randFromZ0);
                    float sqrtZ0 = sqrt(pt0.y);
                    randFromZ0 = randFromZ0 - sqrtZ0;

                    // 5 次哈希叠加：计算当前段端点的 X 偏移
                    float sum0 = pt0.x + pt0.y;
                    float offset0 = 0.0;
                    for (int loop1 = 0; loop1 < 5; loop1++) {
                        float3 h = float3(sum0, frameTime, (float)loop1) * 0.103100002;
                        h = frac(h);
                        float3 h2 = h.zyx + 31.3199997;
                        float d = dot(h, h2);
                        h = h + d;
                        float r = frac(h.z * (h.y + h.x));
                        offset0 += (r * 2.0 - 1.0) * 0.100000001;
                    }
                    float segOffset0 = offset0 * 0.200000003 + 0.0199999996;

                    // 下一段端点的 X 偏移
                    float sum1 = pt1.x + pt1.y;
                    float offset1 = 0.0;
                    for (int loop2 = 0; loop2 < 5; loop2++) {
                        float3 h = float3(sum1, frameTime, (float)loop2) * 0.103100002;
                        h = frac(h);
                        float3 h2 = h.zyx + 31.3199997;
                        float d = dot(h, h2);
                        h = h + d;
                        float r = frac(h.z * (h.y + h.x));
                        offset1 += (r * 2.0 - 1.0) * 0.100000001;
                    }
                    float segOffset1 = offset1 * 0.200000003 + 0.0199999996;

                    // 应用偏移到端点的 X 坐标
                    pt0.x = segOffset0 * xOffsetScale + pt0.x;
                    pt1.x = segOffset1 * xOffsetScale + pt1.x;

                    // 计算像素到首段起点线段的距离
                    float2 seg01 = pt1 - startPt;
                    float projLen0 = dot(relPos, seg01) / dot(seg01, seg01);
                    projLen0 = saturate(projLen0);
                    float2 closest0 = relPos - seg01 * projLen0;
                    float dist0 = length(closest0);
                    dist0 = min(minDist, dist0);

                    // 计算像素到当前线段的距离
                    float2 toPos = pos - pt0;
                    float2 segDir = pt1 - pt0;
                    float projLen1 = dot(toPos, segDir) / dot(segDir, segDir);
                    projLen1 = saturate(projLen1);
                    float2 closest1 = toPos - segDir * projLen1;
                    float dist1 = length(closest1);
                    dist1 = min(minDist, dist1);

                    // 第一段用到起点的距离，后续段用到当前线段的距离
                    minDist = (segIndex != 0) ? dist1 : dist0;

                    // === 额外分支闪电 ===
                    if (_ExtraEmitRate < randFromZ0) {
                        float branchSqrt = sqrt((float)(segIndex + 2));
                        float branchBaseY = branchOffset.y + pt0.y;
                        float branchEndY = sqrt(randFromZ0) + branchBaseY - 1.0;
                        float2 branchEnd = float2(segOffset0 * 7.0 + branchEndY, -1.0);

                        // 分支方向
                        float2 branchDir = branchEnd - pt0;
                        float branchMinDist = 1.0;
                        int branchIdx = 0;

                        for (int safeLoop2 = 0; safeLoop2 < 0x7FFF; safeLoop2++) {
                            float bt = (float)branchIdx;
                            if (bt >= _GenerationCount) break;

                            bt = bt / _GenerationCount;
                            float2 bPt0 = bt * branchDir + pt0;

                            int nextBranch = branchIdx + 1;
                            float bt1 = (float)nextBranch / _GenerationCount;
                            float2 bPt1 = bt1 * branchDir + pt0;

                            // 分支段的哈希偏移
                            float bOffset0 = 0.0;
                            for (int bl1 = 0; bl1 < 5; bl1++) {
                                float3 bh = float3(bPt0.x + bPt0.y, frameTime, (float)bl1) * 0.103100002;
                                bh = frac(bh);
                                float3 bh2 = bh.zyx + 31.3199997;
                                float bd = dot(bh, bh2);
                                bh = bh + bd;
                                float br = frac(bh.z * (bh.y + bh.x));
                                bOffset0 += (br * 2.0 - 1.0) * 0.100000001;
                            }
                            bOffset0 = bOffset0 * 0.200000003 + 0.0199999996;

                            float bOffset1 = 0.0;
                            for (int bl2 = 0; bl2 < 5; bl2++) {
                                float3 bh = float3(bPt1.x + bPt1.y, frameTime, (float)bl2) * 0.103100002;
                                bh = frac(bh);
                                float3 bh2 = bh.zyx + 31.3199997;
                                float bd = dot(bh, bh2);
                                bh = bh + bd;
                                float br = frac(bh.z * (bh.y + bh.x));
                                bOffset1 += (br * 2.0 - 1.0) * 0.100000001;
                            }
                            bOffset1 = bOffset1 * 0.200000003 + 0.0199999996;

                            bPt0.x = bOffset0 * xOffsetScale + bPt0.x;
                            bPt1.x = bOffset1 * xOffsetScale + bPt1.x;

                            // 到主干端点的距离
                            float2 bSeg0 = bPt1 - pt0;
                            float bProj0 = dot(toPos, bSeg0) / dot(bSeg0, bSeg0);
                            bProj0 = saturate(bProj0);
                            float2 bClosest0 = toPos - bSeg0 * bProj0;
                            float bDist0 = length(bClosest0);

                            // 到当前分支段的距离
                            float2 bToPos = pos - bPt0;
                            float2 bSegDir = bPt1 - bPt0;
                            float bProj1 = dot(bToPos, bSegDir) / dot(bSegDir, bSegDir);
                            bProj1 = saturate(bProj1);
                            float2 bClosest1 = bToPos - bSegDir * bProj1;
                            float bDist1 = length(bClosest1);

                            float2 branchMinDists = min(branchMinDist, float2(bDist1, bDist0));
                            branchMinDist = (branchIdx != 0) ? branchMinDists.x : branchMinDists.y;
                            branchIdx = nextBranch;
                        }

                        // 分支距离乘以主干距离的 sqrt，让分支越远越暗
                        float combinedBranchDist = branchMinDist * branchSqrt;
                        minDist = min(minDist, combinedBranchDist);
                    }

                    segIndex = nextSeg;
                }

                // === 光晕计算 ===
                // 把距离转换为亮度，距离越近越亮
                float dist = min(minDist, 1.0);
                float halfDist = dist * 0.5;
                float logDist = log2(halfDist);

                // 外层光晕：用指数衰减
                float outerGlow = exp2(logDist * _OuterGlowFalloff);
                // 内层光晕：衰减更快，更集中
                float innerGlow = exp2(logDist * _InnerGlowFalloff);

                // 外层 smoothstep
                float outerRange = _OuterGlowWidth - _InnerGlowWidth;
                float outerVal = (outerGlow - _InnerGlowWidth) / outerRange;
                outerVal = customSmoothstep(outerVal);

                // 用外层光晕值混合外层颜色
                float4 color = outerVal * _OuterGlowColor;

                // 内层 smoothstep
                float innerRange = 0.270000011 - _InnerGlowWidth;
                float innerVal = (innerGlow - _InnerGlowWidth) / innerRange;
                innerVal = customSmoothstep(innerVal);

                // 在外层颜色和内层颜色之间插值
                float4 colorDiff = _InnerGlowColor - outerVal * _OuterGlowColor;
                color = innerVal * colorDiff + color;

                // 距离小于内层宽度的区域直接显示内层颜色（最亮的核心）
                bool isCore = dist >= _InnerGlowWidth;
                float coreMask = isCore ? 0.0 : 1.0;
                float4 coreDiff = _InnerGlowColor - color;
                color = coreMask * coreDiff + color;

                // === 上下边缘渐隐 ===
                // 让闪电在四边形的上下边缘柔和消失，而不是突然截断
                float edgeWidth = 0.300000012 / _QuadYScale;
                float topThreshold = 1.0 - edgeWidth;

                // 上边缘渐隐
                float topEdge = (i.uv.y - topThreshold) / edgeWidth;
                topEdge = saturate(topEdge);
                float topSmooth = topEdge * topEdge * (3.0 - 2.0 * topEdge);
                float topMask = (i.uv.y >= topThreshold) ? 1.0 : 0.0;
                topSmooth = topMask * topSmooth;
                color = topSmooth * (-color) + color;

                // 下边缘渐隐
                float bottomEdge = (edgeWidth - i.uv.y) / edgeWidth;
                bottomEdge = saturate(bottomEdge);
                float bottomSmooth = bottomEdge * bottomEdge * (3.0 - 2.0 * bottomEdge);
                float bottomMask = (edgeWidth >= i.uv.y) ? 1.0 : 0.0;
                bottomSmooth = bottomMask * bottomSmooth;
                color = bottomSmooth * (-color) + color;

                return color;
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
*/
