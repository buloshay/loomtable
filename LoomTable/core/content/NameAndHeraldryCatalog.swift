//
//  NameAndHeraldryCatalog.swift
//  LoomTable
//
//  【职责说明】：提供多文化原创名称库、称号库、铭文格言与程序化纹章配方随机生成器（支持可注入 RNG 供确定性单测）。
//  【设计模式】：工厂方法模式 (Factory Method) + 策略文化词表。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与 100% 原创版权红线。
//

import Foundation

/// 【职责说明】：六大原创桌面幻想与调查世界观文化圈。
/// 【设计模式】：强类型分类枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum CulturalNameOrigin: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case mistHarbor
    case starAcademy
    case northernIron
    case southernDune
    case sylvanWilds
    case clockworkGuild

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .mistHarbor: return "雾港海商"
        case .starAcademy: return "星塔学院"
        case .northernIron: return "北境铁裔"
        case .southernDune: return "南陆沙海"
        case .sylvanWilds: return "林渊游牧"
        case .clockworkGuild: return "古钟工匠"
        }
    }

    public var originLabel: String {
        switch self {
        case .mistHarbor: return "白雾自由港"
        case .starAcademy: return "星轨学院派"
        case .northernIron: return "寒礁铁裔"
        case .southernDune: return "南境星砂城"
        case .sylvanWilds: return "幽林巡界族"
        case .clockworkGuild: return "司钟工匠盟"
        }
    }
}

/// 【职责说明】：单次随机生成的完整角色身份提案（姓名、称号、出身与推荐纹章配色）。
/// 【设计模式】：不可变值对象 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct GeneratedIdentityProposal: Sendable, Equatable {
    public let origin: CulturalNameOrigin
    public let fullName: String
    public let epithet: String
    public let ancestryLabel: String
    public let heraldry: CharacterHeraldryConfig

    public init(
        origin: CulturalNameOrigin,
        fullName: String,
        epithet: String,
        ancestryLabel: String,
        heraldry: CharacterHeraldryConfig
    ) {
        self.origin = origin
        self.fullName = fullName
        self.epithet = epithet
        self.ancestryLabel = ancestryLabel
        self.heraldry = heraldry
    }
}

/// 【职责说明】：承载单个文化圈的原创姓氏、名字、称号与铭文词库。
/// 【设计模式】：值对象词表。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CulturalLexicon: Sendable, Equatable {
    public let origin: CulturalNameOrigin
    public let givenNames: [String]
    public let familyNames: [String]
    public let epithets: [String]
    public let mottos: [String]
    public let preferredEmblems: [ArcaneEmblem]
    public let preferredHexes: [String]
}

/// 【职责说明】：100% 原创多文化名称与纹章随机生成器，支持注入任意 `RandomNumberGenerator` 保证测试可复现。
/// 【设计模式】：工厂模式 (Factory)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
public enum OriginalNameGenerator {

    public static let lexicons: [CulturalNameOrigin: CulturalLexicon] = [
        .mistHarbor: CulturalLexicon(
            origin: .mistHarbor,
            givenNames: ["沈砚", "林溯", "潮生", "海伦", "维拉", "泊舟", "白鹭", "诺兰", "清漪", "卡斯帕", "汐羽", "商陆"],
            familyNames: ["泊岸", "灯塔", "盐风", "潮汐", "航标", "雾港", "碎浪", "舵轮", "珊瑚", "海鸥"],
            epithets: ["潮汐测绘师", "防波堤守望者", "夜雾摆渡人", "港务密探", "风暴领航员", "礁石哨兵"],
            mottos: ["潮落星明", "灯塔不熄", "风浪知归途", "锚定深海"],
            preferredEmblems: [.lighthouse, .anchorShield, .astrolabe],
            preferredHexes: ["#C89B54", "#3D8B74", "#9BA9C4"]
        ),
        .starAcademy: CulturalLexicon(
            origin: .starAcademy,
            givenNames: ["星尘", "季岚", "知微", "奥莉安", "曜灵", "司南", "墨衡", "瑟琳", "望舒", "艾弗里", "清晏", "微光"],
            familyNames: ["观星台", "天衡", "星矩", "银墨", "秘契", "弧光", "星轨", "书楼", "棱镜", "微澜"],
            epithets: ["观星抄录师", "星矩解析者", "古卷解读者", "塔楼夜巡使", "占星学徒", "天体绘图官"],
            mottos: ["万象归轨", "星火映卷", "以矩度天", "真理长存"],
            preferredEmblems: [.astrolabe, .ancientScroll, .ravenQuill],
            preferredHexes: ["#E5C17B", "#5B6EE1", "#C89B54"]
        ),
        .northernIron: CulturalLexicon(
            origin: .northernIron,
            givenNames: ["洛迦", "托林", "霜铁", "布伦", "凯拉", "重砧", "维格", "赫尔嘉", "寒松", "砾石", "坦恩", "艾斯琳"],
            familyNames: ["铁锚", "熔炉", "断崖", "重盾", "寒岩", "裂斧", "深矿", "黑铁", "余烬", "霜壁"],
            epithets: ["熔炉卫士", "破浪铁壁", "寒铁誓卫", "雪原开路人", "高炉锻匠", "礁岩守卫"],
            mottos: ["铁骨不弯", "余烬未冷", "盾在人在", "誓如磐石"],
            preferredEmblems: [.anchorShield, .crossedBlades, .thornCrown],
            preferredHexes: ["#DF7435", "#B54434", "#C89B54"]
        ),
        .southernDune: CulturalLexicon(
            origin: .southernDune,
            givenNames: ["阿芙拉", "萨米尔", "赤霞", "砂金", "纳迪娅", "琉璃", "法里斯", "夕照", "泽因", "米拉", "灼华", "卡琳"],
            familyNames: ["沙海", "星砂", "日晷", "绿洲", "骆铃", "赤铜", "风帆", "弦月", "amber", "蜃楼"]
                .map { $0 == "amber" ? "琥珀" : $0 },
            epithets: ["沙海星商", "弦月斥候", "古墓考古使", "日晷占卜师", "风帆护航者", "绿洲密使"],
            mottos: ["沙尽见星", "风行无疆", "砂铸金信", "日暮长歌"],
            preferredEmblems: [.crescentMoon, .hourglass, .waxSeal],
            preferredHexes: ["#DF7435", "#E5C17B", "#B54434"]
        ),
        .sylvanWilds: CulturalLexicon(
            origin: .sylvanWilds,
            givenNames: ["青槐", "风吟", "艾洛温", "苔衣", "松影", "苏璃", "鹿鸣", "林溪", "苍岚", "茜草", "羽箭", "木槿"],
            familyNames: ["灰羽", "巡界", "苍林", "苔石", "霜叶", "鹿角", "溪涧", "长风", "夜枭", "橡果"],
            epithets: ["雾夜信使", "长弓巡林官", "荒原追猎者", "秘林向导", "风语哨兵", "群鸟之友"],
            mottos: ["林风引路", "无痕而行", "弦满星落", "万物共生"],
            preferredEmblems: [.ravenQuill, .crescentMoon, .thornCrown],
            preferredHexes: ["#3D8B74", "#9BA9C4", "#5B6EE1"]
        ),
        .clockworkGuild: CulturalLexicon(
            origin: .clockworkGuild,
            givenNames: ["布伦南", "发条", "格里姆", "零号", "巧心", "维克多", "艾达", "铜芯", "游丝", "卡伦", "铆钉", "星轮"],
            familyNames: ["司钟", "齿轮", "焊锡", "发条", "铜匠", "弹簧", "摆锤", "压力阀", "蒸汽", "校准"],
            epithets: ["司钟机械师", "精密校准匠", "铜雀驯养者", "发条工程师", "钟楼维修官", "炼金调剂员"],
            mottos: ["分秒不差", "齿合运转", "以巧破力", "校准世界"],
            preferredEmblems: [.starClock, .arcaneKey, .waxSeal],
            preferredHexes: ["#C89B54", "#DF7435", "#5B6EE1"]
        )
    ]

    /// 【业务意图】：生成指定文化圈的完整随机身份提案（姓名、称号、出身与程序化纹章）。
    public static func generateIdentity<R: RandomNumberGenerator>(
        origin: CulturalNameOrigin? = nil,
        using rng: inout R
    ) -> GeneratedIdentityProposal {
        let resolvedOrigin = origin ?? CulturalNameOrigin.allCases.randomElement(using: &rng) ?? .mistHarbor
        let lexicon = lexicons[resolvedOrigin] ?? lexicons[.mistHarbor]!

        let given = lexicon.givenNames.randomElement(using: &rng) ?? "季岚"
        let family = lexicon.familyNames.randomElement(using: &rng) ?? "星轨"
        let fullName = "\(given)·\(family)"
        let epithet = lexicon.epithets.randomElement(using: &rng) ?? "星图旅者"
        let motto = lexicon.mottos.randomElement(using: &rng) ?? "星火不熄"
        let emblem = lexicon.preferredEmblems.randomElement(using: &rng) ?? .astrolabe
        let primaryHex = lexicon.preferredHexes.randomElement(using: &rng) ?? "#C89B54"
        let shield = HeraldryShieldStyle.allCases.randomElement(using: &rng) ?? .astrolabeRing
        let pattern = HeraldryPattern.allCases.randomElement(using: &rng) ?? .solidStarfield
        let seed = Int.random(in: 1...999, using: &rng)

        let heraldry = CharacterHeraldryConfig(
            coreEmblem: emblem,
            shieldStyle: shield,
            pattern: pattern,
            primaryHex: primaryHex,
            secondaryHex: "#1C2B47",
            mottoRibbon: motto,
            constellationSeed: seed
        )

        return GeneratedIdentityProposal(
            origin: resolvedOrigin,
            fullName: fullName,
            epithet: epithet,
            ancestryLabel: resolvedOrigin.originLabel,
            heraldry: heraldry
        )
    }

    /// 【业务意图】：使用系统默认随机源快捷生成一条身份提案。
    public static func generateIdentity(origin: CulturalNameOrigin? = nil) -> GeneratedIdentityProposal {
        var rng = SystemRandomNumberGenerator()
        return generateIdentity(origin: origin, using: &rng)
    }
}
