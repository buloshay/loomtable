//
//  DicePresetCatalog.swift
//  LoomTable
//
//  【职责说明】：内置 22 套 100% 原创桌面常用掷骰预设模板（攻击、豁免、先攻、伤害、属性检定、治疗、死亡豁免、秘境 d100 与狂暴爆骰），支持一键导入及收藏。
//  【设计模式】：静态目录工厂 (Preset Catalog)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import Foundation

/// 【职责说明】：提供开箱即用的内置掷骰预设目录。
/// 【设计模式】：目录模式 (Catalog)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum DicePresetCatalog {

    /// 生成稳定 UUID（由下标推导），避免每次重启生成重复内置预设记录。
    private static func stableUUID(_ index: Int) -> UUID {
        let suffix = String(format: "%012d", index)
        return UUID(uuidString: "30000000-0000-4000-8000-\(suffix)") ?? UUID()
    }

    /// 全量 22 套内置掷骰预设。
    public static let builtInPresets: [DicePreset] = [
        DicePreset(
            id: stableUUID(1),
            title: "常规 d20 检定",
            subtitle: "标准奇幻通用检定（含 +3 修正）",
            expression: "1d20+3",
            defaultMode: .normal,
            category: .skillCheck,
            modifierTraces: [DiceModifierTrace(label: "主属性/熟练基础", value: 3, category: .attribute)],
            sceneTag: "通用检定",
            isFavorite: true,
            isBuiltIn: true,
            sortOrder: 1
        ),
        DicePreset(
            id: stableUUID(2),
            title: "优势双骰检定",
            subtitle: "2d20 取最高面（隐蔽突袭 / 协同助力）",
            expression: "2d20kh1+5",
            defaultMode: .advantage,
            category: .attack,
            modifierTraces: [
                DiceModifierTrace(label: "敏锐打击修正", value: 3, category: .attribute),
                DiceModifierTrace(label: "熟练加值", value: 2, category: .proficiency)
            ],
            sceneTag: "优势攻击",
            isFavorite: true,
            isBuiltIn: true,
            sortOrder: 2
        ),
        DicePreset(
            id: stableUUID(3),
            title: "劣势压制检定",
            subtitle: "2d20 取最低面（毒雾 / 失明 / 恶劣地形）",
            expression: "2d20kl1+4",
            defaultMode: .disadvantage,
            category: .attack,
            modifierTraces: [DiceModifierTrace(label: "攻势基础", value: 4, category: .attribute)],
            sceneTag: "劣势攻击",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 3
        ),
        DicePreset(
            id: stableUUID(4),
            title: "先攻抢位投掷",
            subtitle: "开战瞬间决定行动顺位",
            expression: "1d20+2",
            defaultMode: .normal,
            category: .initiative,
            modifierTraces: [DiceModifierTrace(label: "敏捷反应", value: 2, category: .attribute)],
            sceneTag: "先攻投掷",
            isFavorite: true,
            isBuiltIn: true,
            sortOrder: 4
        ),
        DicePreset(
            id: stableUUID(5),
            title: "警觉先攻（优势）",
            subtitle: "高警觉游侠/哨兵双骰取高抢先攻",
            expression: "2d20kh1+4",
            defaultMode: .advantage,
            category: .initiative,
            modifierTraces: [DiceModifierTrace(label: "敏捷+警觉", value: 4, category: .attribute)],
            sceneTag: "先攻投掷",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 5
        ),
        DicePreset(
            id: stableUUID(6),
            title: "长剑单手斩击",
            subtitle: "经典单手近战物理伤害",
            expression: "1d8+4",
            defaultMode: .normal,
            category: .damage,
            modifierTraces: [DiceModifierTrace(label: "力量斩击", value: 4, category: .attribute)],
            sceneTag: "近战伤害",
            isFavorite: true,
            isBuiltIn: true,
            sortOrder: 6
        ),
        DicePreset(
            id: stableUUID(7),
            title: "巨斧重击爆发",
            subtitle: "暴击双倍主武器骰与力量加值",
            expression: "2d12+5",
            defaultMode: .normal,
            category: .damage,
            modifierTraces: [DiceModifierTrace(label: "重武专精", value: 5, category: .equipment)],
            sceneTag: "暴击爆发",
            isFavorite: true,
            isBuiltIn: true,
            sortOrder: 7
        ),
        DicePreset(
            id: stableUUID(8),
            title: "偷袭暗影连击",
            subtitle: "短剑穿刺外加 3d6 偷袭暗伤",
            expression: "1d6+4+3d6",
            defaultMode: .normal,
            category: .damage,
            modifierTraces: [DiceModifierTrace(label: "灵巧敏捷", value: 4, category: .attribute)],
            sceneTag: "潜行伏击",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 8
        ),
        DicePreset(
            id: stableUUID(9),
            title: "星辉爆裂范围伤",
            subtitle: "经典三环范围元素爆发伤害",
            expression: "8d6",
            defaultMode: .normal,
            category: .damage,
            modifierTraces: [],
            sceneTag: "奥术范围伤害",
            isFavorite: true,
            isBuiltIn: true,
            sortOrder: 9
        ),
        DicePreset(
            id: stableUUID(10),
            title: "体质专注豁免",
            subtitle: "受击时维持法术专注（DC = max(10, 伤害/2)）",
            expression: "1d20+3",
            defaultMode: .normal,
            category: .savingThrow,
            modifierTraces: [DiceModifierTrace(label: "体质豁免", value: 3, category: .attribute)],
            sceneTag: "专注维系",
            isFavorite: true,
            isBuiltIn: true,
            sortOrder: 10
        ),
        DicePreset(
            id: stableUUID(11),
            title: "敏捷躲避豁免",
            subtitle: "躲闪火球、落石与范围喷吐",
            expression: "1d20+4",
            defaultMode: .normal,
            category: .savingThrow,
            modifierTraces: [DiceModifierTrace(label: "敏捷反射", value: 4, category: .attribute)],
            sceneTag: "闪避豁免",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 11
        ),
        DicePreset(
            id: stableUUID(12),
            title: "感知心智抵抗",
            subtitle: "抗拒魅惑、恐惧与精神低语",
            expression: "1d20+3",
            defaultMode: .normal,
            category: .savingThrow,
            modifierTraces: [DiceModifierTrace(label: "感知定力", value: 3, category: .attribute)],
            sceneTag: "意志豁免",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 12
        ),
        DicePreset(
            id: stableUUID(13),
            title: "力量角力与破门",
            subtitle: "挣脱擒抱或撞开铁栓大门",
            expression: "1d20+5",
            defaultMode: .normal,
            category: .skillCheck,
            modifierTraces: [DiceModifierTrace(label: "运动精通", value: 5, category: .proficiency)],
            sceneTag: "角力破障",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 13
        ),
        DicePreset(
            id: stableUUID(14),
            title: "察觉与暗门搜寻",
            subtitle: "警戒巡逻与辨识微弱机械机关",
            expression: "1d20+5",
            defaultMode: .normal,
            category: .skillCheck,
            modifierTraces: [DiceModifierTrace(label: "感知敏锐", value: 5, category: .proficiency)],
            sceneTag: "探索侦查",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 14
        ),
        DicePreset(
            id: stableUUID(15),
            title: "治愈药剂饮用",
            subtitle: "标准红药水饮用回复 2d4+2 HP",
            expression: "2d4+2",
            defaultMode: .normal,
            category: .healing,
            modifierTraces: [DiceModifierTrace(label: "浓缩炼金萃", value: 2, category: .equipment)],
            sceneTag: "战地回血",
            isFavorite: true,
            isBuiltIn: true,
            sortOrder: 15
        ),
        DicePreset(
            id: stableUUID(16),
            title: "强效治疗祷言",
            subtitle: "四环司祭群疗恢复 3d8+4 HP",
            expression: "3d8+4",
            defaultMode: .normal,
            category: .healing,
            modifierTraces: [DiceModifierTrace(label: "施法主属性", value: 4, category: .spell)],
            sceneTag: "圣光群疗",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 16
        ),
        DicePreset(
            id: stableUUID(17),
            title: "生死边缘死亡豁免",
            subtitle: "无修正纯 d20（≥10 成功，20 起死回生，1 双败）",
            expression: "1d20",
            defaultMode: .normal,
            category: .deathSave,
            modifierTraces: [],
            sceneTag: "死亡豁免",
            isFavorite: true,
            isBuiltIn: true,
            sortOrder: 17
        ),
        DicePreset(
            id: stableUUID(18),
            title: "秘境 d100 百分检定",
            subtitle: "调查系规则通用百分掷骰（越低越精妙）",
            expression: "1d100",
            defaultMode: .normal,
            category: .investigation,
            modifierTraces: [],
            sceneTag: "d100 调查",
            isFavorite: true,
            isBuiltIn: true,
            sortOrder: 18
        ),
        DicePreset(
            id: stableUUID(19),
            title: "狂暴爆骰打击",
            subtitle: "掷出满点自动爆骰追加再投",
            expression: "2d6!+4",
            defaultMode: .exploding,
            category: .damage,
            modifierTraces: [DiceModifierTrace(label: "狂怒动能", value: 4, category: .attribute)],
            sceneTag: "爆骰连投",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 19
        ),
        DicePreset(
            id: stableUUID(20),
            title: "属性锻造 4d6 去最低",
            subtitle: "经典英雄属性单组投掷公式",
            expression: "4d6kh3",
            defaultMode: .normal,
            category: .skillCheck,
            modifierTraces: [],
            sceneTag: "属性锻造",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 20
        ),
        DicePreset(
            id: stableUUID(21),
            title: "叙事五象命运骰",
            subtitle: "4 颗命运骰 (-1/0/+1) 叠加风骨阶梯 +3",
            expression: "4dF+3",
            defaultMode: .normal,
            category: .investigation,
            modifierTraces: [DiceModifierTrace(label: "角色风骨阶", value: 3, category: .attribute)],
            sceneTag: "叙事五象",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 21
        ),
        DicePreset(
            id: stableUUID(22),
            title: "双手并击多池连投",
            subtitle: "同时投出主手斩击与副手刺击两组伤害池",
            expression: "1d8+4, 1d6+2",
            defaultMode: .normal,
            category: .damage,
            modifierTraces: [DiceModifierTrace(label: "双持精修", value: 6, category: .equipment)],
            sceneTag: "多池双持",
            isFavorite: false,
            isBuiltIn: true,
            sortOrder: 22
        )
    ]
}
