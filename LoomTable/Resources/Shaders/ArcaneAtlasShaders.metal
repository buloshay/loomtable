//
//  ArcaneAtlasShaders.metal
//  LoomTable
//
//  【职责说明】：为「星图羊皮纸 · Arcane Atlas」设计系统提供程序化表面肌理与奥术光影 Metal 着色器。
//  【设计模式】：与设计系统层的装饰器模式 (Decorator) 协同工作，通过 SwiftUI `.colorEffect` 注入纹理与光泽。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，渲染细节与业务逻辑完全解耦。
//

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

/// 计算二维哈希伪随机数（值域 [0.0, 1.0]），用于无外部贴图的程序化纸张纤维与星尘生成。
static inline float arcaneHash21(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

/// 计算平滑二维值噪声（Value Noise），用于模拟羊皮纸天然纤维起伏与边缘氧化斑驳。
static inline float arcaneValueNoise(float2 uv) {
    float2 i = floor(uv);
    float2 f = fract(uv);
    float2 u = f * f * (3.0 - 2.0 * f);

    float a = arcaneHash21(i);
    float b = arcaneHash21(i + float2(1.0, 0.0));
    float c = arcaneHash21(i + float2(0.0, 1.0));
    float d = arcaneHash21(i + float2(1.0, 1.0));

    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

/// 【业务意图】：羊皮纸纤维与微颗粒噪声着色器。
/// 在保留底层 SwiftUI 颜色的基础上叠加细微横向纤维、纸张暗斑与边缘微压暗，消除纯色扁平感。
/// [position] 当前像素逻辑坐标；[color] 原像素色值；[size] 视图尺寸；[intensity] 肌理强度（0.0 ~ 1.0）。
[[ stitchable ]] half4 parchmentGrainEffect(
    float2 position,
    half4 color,
    float4 bounds,
    float intensity
) {
    if (color.a <= 0.001h) {
        return color;
    }

    float2 safeSize = max(bounds.zw, float2(1.0, 1.0));
    float2 uv = (position - bounds.xy) / safeSize;

    // 细颗粒纸张噪点
    float fineGrain = arcaneHash21(position * 0.75) - 0.5;
    // 长周期纤维斑块
    float coarseFiber = arcaneValueNoise(uv * float2(14.0, 22.0)) - 0.5;
    // 横向手抄本纸纹
    float horizontalWeave = sin(position.y * 0.42 + arcaneValueNoise(uv * 8.0) * 2.5) * 0.5;

    // 四角微暗角（模拟旧羊皮纸边缘陈化）
    float2 centered = uv - 0.5;
    float vignette = dot(centered, centered) * 0.38;

    float delta = (fineGrain * 0.055 + coarseFiber * 0.065 + horizontalWeave * 0.015 - vignette * 0.14) * intensity;
    half3 adjusted = clamp(color.rgb + half3(half(delta), half(delta * 0.92), half(delta * 0.78)), half3(0.0h), half3(1.0h));
    return half4(adjusted, color.a);
}

/// 【业务意图】：烛光暖晕与轻微呼吸脉动着色器。
/// 以锚点为中心扩散温暖烛橙光晕，随时间产生如真实烛火摇曳般的细微明暗呼吸。
/// [position] 像素坐标；[color] 原像素色；[size] 视图尺寸；[time] 运行时间秒数；[intensity] 暖晕强度。
[[ stitchable ]] half4 candlelightAuraEffect(
    float2 position,
    half4 color,
    float4 bounds,
    float time,
    float intensity
) {
    if (color.a <= 0.001h) {
        return color;
    }

    float2 safeSize = max(bounds.zw, float2(1.0, 1.0));
    float2 uv = (position - bounds.xy) / safeSize;

    // 双频缓变呼吸，避免机械周期感
    float flicker = 0.88 + 0.08 * sin(time * 2.1) + 0.04 * sin(time * 5.3 + 1.1);
    float2 flameCenter = float2(0.5 + 0.03 * sin(time * 1.3), 0.18);
    float dist = length((uv - flameCenter) * float2(1.0, 0.85));
    float aura = exp(-dist * 2.9) * flicker * intensity;

    half3 candleTint = half3(0.875h, 0.455h, 0.208h); // 烛橙 #DF7435
    half3 lit = clamp(color.rgb + candleTint * half(aura * 0.28), half3(0.0h), half3(1.0h));
    return half4(lit, color.a);
}

/// 【业务意图】：黄铜金属拉丝与斜向扫光高光着色器。
/// 用于主按钮、星盘环框或重要徽章，提供随时间微弱流转的金属质感光斑。
/// [position] 像素坐标；[color] 原像素色；[size] 视图尺寸；[time] 运行时间；[sheenStrength] 扫光强度。
[[ stitchable ]] half4 brassSheenEffect(
    float2 position,
    half4 color,
    float4 bounds,
    float time,
    float sheenStrength
) {
    if (color.a <= 0.001h) {
        return color;
    }

    float2 safeSize = max(bounds.zw, float2(1.0, 1.0));
    float2 uv = (position - bounds.xy) / safeSize;

    // 水平拉丝纹路
    float brushLine = (arcaneValueNoise(float2(uv.x * 6.0, position.y * 0.8)) - 0.5) * 0.05;
    // 周期性斜向扫光带
    float cycle = fract(time * 0.16);
    float bandPos = mix(-0.4, 1.4, cycle);
    float diag = uv.x * 0.72 + uv.y * 0.28;
    float sheen = exp(-pow((diag - bandPos) * 7.5, 2.0)) * sheenStrength;

    half3 brassHighlight = half3(0.95h, 0.84h, 0.60h);
    half3 result = clamp(color.rgb + half3(half(brushLine)) + brassHighlight * half(sheen * 0.35), half3(0.0h), half3(1.0h));
    return half4(result, color.a);
}

/// 【业务意图】：星图夜幕微星闪烁着色器。
/// 在深墨蓝星图底板上叠加随机星尘与周期错峰闪烁，增强深邃夜幕层次感。
/// [position] 像素坐标；[color] 原像素色；[size] 视图尺寸；[time] 运行时间；[density] 星空闪烁强度。
[[ stitchable ]] half4 starlightTwinkleEffect(
    float2 position,
    half4 color,
    float4 bounds,
    float time,
    float density
) {
    if (color.a <= 0.001h) {
        return color;
    }

    float2 cellSize = float2(28.0, 28.0);
    float2 cell = floor(position / cellSize);
    float2 local = fract(position / cellSize) - 0.5;

    float rnd = arcaneHash21(cell);
    float starMask = step(0.84, rnd);
    float2 jitter = (float2(arcaneHash21(cell + 13.7), arcaneHash21(cell + 29.1)) - 0.5) * 0.55;
    float d = length(local - jitter);
    float core = smoothstep(0.14, 0.01, d) * starMask;
    float twinkle = 0.55 + 0.45 * sin(time * (1.2 + rnd * 2.6) + rnd * 12.0);

    half3 starColor = half3(0.92h, 0.84h, 0.65h);
    half3 finalRGB = clamp(color.rgb + starColor * half(core * twinkle * density), half3(0.0h), half3(1.0h));
    return half4(finalRGB, color.a);
}
