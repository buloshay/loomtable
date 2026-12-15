//
//  CampaignLifecycleState.swift
//  LoomTable
//
//  【职责说明】：通过状态模式管理战役生命周期的合法状态转换、界面呈现与操作权限。
//  【设计模式】：状态模式 (State)。
//  【设计原则】：遵循开闭原则 (OCP) 与里氏替换原则 (LSP)，消除业务层深层 if/else 分支。
//

import Foundation

/// 【职责说明】：定义战役生命周期状态的统一契约。
/// 【设计模式】：状态模式 (State) 抽象状态接口。
/// 【设计原则】：遵循接口隔离原则 (ISP) 与开闭原则 (OCP)。
public protocol ICampaignLifecycleState: Sendable {
    /// 当前对应的持久化枚举阶段
    var phase: CampaignPhase { get }
    /// 状态徽印名称
    var badgeTitle: String { get }
    /// 状态叙事指引
    var guidanceText: String { get }
    /// 是否允许新增或实时推进团务（例如秘藏归档状态下只读保护）
    var allowsActivePlay: Bool { get }
    /// 从当前状态合法跃迁的目标阶段列表
    var allowedTransitions: [CampaignPhase] { get }
    /// 面向 UI 按钮的流转动作文案
    func actionLabel(to target: CampaignPhase) -> String
}

public extension ICampaignLifecycleState {
    /// 【业务意图】：校验从当前状态跃迁到目标阶段是否合法。
    func canTransition(to target: CampaignPhase) -> Bool {
        allowedTransitions.contains(target)
    }
}

/// 筹备中状态：允许正式启幕开团或直接封存归档。
public struct DraftingCampaignState: ICampaignLifecycleState {
    public let phase: CampaignPhase = .drafting
    public let badgeTitle: String = "筹备星图"
    public let guidanceText: String = "正在编织世界轮廓与招揽冒险者，随时可启幕开团。"
    public let allowsActivePlay: Bool = true
    public let allowedTransitions: [CampaignPhase] = [.active, .archived]

    public init() {}

    public func actionLabel(to target: CampaignPhase) -> String {
        switch target {
        case .active: return "启幕开团"
        case .archived: return "暂存归档"
        default: return target.displayName
        }
    }
}

/// 连载开团状态：战役处于活跃推进中，可休整、终章或归档。
public struct ActiveCampaignState: ICampaignLifecycleState {
    public let phase: CampaignPhase = .active
    public let badgeTitle: String = "连载开团"
    public let guidanceText: String = "星盘正在运转，团务日志与角色命运持续书写中。"
    public let allowsActivePlay: Bool = true
    public let allowedTransitions: [CampaignPhase] = [.hiatus, .concluded, .archived]

    public init() {}

    public func actionLabel(to target: CampaignPhase) -> String {
        switch target {
        case .hiatus: return "转入休整"
        case .concluded: return "宣告终章"
        case .archived: return "封存归档"
        default: return target.displayName
        }
    }
}

/// 休整待续状态：可随时重新恢复连载，或直接封存。
public struct HiatusCampaignState: ICampaignLifecycleState {
    public let phase: CampaignPhase = .hiatus
    public let badgeTitle: String = "休整待续"
    public let guidanceText: String = "桌台暂歇等待档期重聚，全部卷宗妥善封存。"
    public let allowsActivePlay: Bool = true
    public let allowedTransitions: [CampaignPhase] = [.active, .concluded, .archived]

    public init() {}

    public func actionLabel(to target: CampaignPhase) -> String {
        switch target {
        case .active: return "重燃灯火"
        case .concluded: return "谱写终章"
        case .archived: return "移入书库"
        default: return target.displayName
        }
    }
}

/// 终章完结状态：可重启番外连载，或归档典藏。
public struct ConcludedCampaignState: ICampaignLifecycleState {
    public let phase: CampaignPhase = .concluded
    public let badgeTitle: String = "终章完结"
    public let guidanceText: String = "主线长卷已落款，星图上的众生迎来各自归宿。"
    public let allowsActivePlay: Bool = false
    public let allowedTransitions: [CampaignPhase] = [.active, .archived]

    public init() {}

    public func actionLabel(to target: CampaignPhase) -> String {
        switch target {
        case .active: return "加开后日谈"
        case .archived: return "典藏归档"
        default: return target.displayName
        }
    }
}

/// 秘藏归档状态：可随时解封恢复连载或回到草稿阶段。
public struct ArchivedCampaignState: ICampaignLifecycleState {
    public let phase: CampaignPhase = .archived
    public let badgeTitle: String = "秘藏归档"
    public let guidanceText: String = "卷宗已封印于暗阁书架，解封后方可再次修订。"
    public let allowsActivePlay: Bool = false
    public let allowedTransitions: [CampaignPhase] = [.active, .drafting]

    public init() {}

    public func actionLabel(to target: CampaignPhase) -> String {
        switch target {
        case .active: return "解封复团"
        case .drafting: return "退回重修"
        default: return target.displayName
        }
    }
}

/// 【职责说明】：状态对象工厂，根据 `CampaignPhase` 返回对应的状态机实例。
/// 【设计模式】：简单工厂 + 状态模式。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum CampaignLifecycleStateFactory {
    public static func state(for phase: CampaignPhase) -> any ICampaignLifecycleState {
        switch phase {
        case .drafting: return DraftingCampaignState()
        case .active: return ActiveCampaignState()
        case .hiatus: return HiatusCampaignState()
        case .concluded: return ConcludedCampaignState()
        case .archived: return ArchivedCampaignState()
        }
    }
}
