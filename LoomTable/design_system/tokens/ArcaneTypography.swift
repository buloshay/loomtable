//
//  ArcaneTypography.swift
//  LoomTable
//
//  【职责说明】：定义「星图羊皮纸」排版字阶、衬线手抄本标题与等宽数字样式。
//  【设计模式】：视觉令牌体系。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI

/// 【职责说明】：统一管理标题衬线体、正文字体、符文小标签及等宽数值字体。
/// 【设计模式】：设计令牌表。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ArcaneTypography {
    /// 大型展示标题（Onboarding 与详情页卷首标题）
    public static let displayHero: Font = .system(size: 30, weight: .bold, design: .serif)
    /// 页面主标题
    public static let pageTitle: Font = .system(size: 23, weight: .bold, design: .serif)
    /// 卡片与区块小标题
    public static let sectionHeader: Font = .system(size: 17, weight: .semibold, design: .serif)
    /// 实体主名称
    public static let cardTitle: Font = .system(size: 16, weight: .semibold, design: .serif)
    /// 正文叙事文字
    public static let bodyNarrative: Font = .system(size: 15, weight: .regular, design: .default)
    /// 次级说明与辅助描述
    public static let captionNote: Font = .system(size: 13, weight: .regular, design: .default)
    /// 微型符文徽章文字
    public static let microRune: Font = .system(size: 11, weight: .semibold, design: .rounded)
    /// 核心数值（HP / AC / 等级 / 属性值，使用等宽数字防止抖动）
    public static let numericLarge: Font = .system(size: 24, weight: .bold, design: .rounded).monospacedDigit()
    public static let numericMedium: Font = .system(size: 17, weight: .bold, design: .rounded).monospacedDigit()
    public static let numericSmall: Font = .system(size: 13, weight: .semibold, design: .rounded).monospacedDigit()
}

/// 【职责说明】：定义「星图羊皮纸」间距、圆角、线宽与阻尼动效基准常量。
/// 【设计模式】：设计令牌表。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ArcaneMetrics {
    public static let spacingXS: CGFloat = 4
    public static let spacingS: CGFloat = 8
    public static let spacingM: CGFloat = 14
    public static let spacingL: CGFloat = 20
    public static let spacingXL: CGFloat = 28

    public static let radiusSmall: CGFloat = 8
    public static let radiusCard: CGFloat = 14
    public static let radiusModal: CGFloat = 20

    public static let hairlineBorder: CGFloat = 1.0
    public static let brassFrameBorder: CGFloat = 1.4
    public static let minTouchTarget: CGFloat = 44

    /// 机械黄铜卡榫弹簧参数
    public static let mechanicalSpring: Animation = .spring(response: 0.32, dampingFraction: 0.76)
    /// 羊皮纸舒展过渡动画
    public static let parchmentEase: Animation = .easeOut(duration: 0.24)
}
