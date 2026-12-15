//
//  DomainValidator.swift
//  LoomTable
//
//  【职责说明】：集中校验各核心领域实体的输入合法性，避免非法状态进入持久化层或命令栈。
//  【设计模式】：无状态领域服务 (Domain Service)。
//  【设计原则】：遵循单一职责原则 (SRP)，使校验规则可在 ViewModel、Command 与单元测试间复用。
//

import Foundation

/// 【职责说明】：提供针对战役、角色与团务日志的确定性业务边界校验。
/// 【设计模式】：领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum DomainValidator {

    /// 【业务意图】：校验战役实体的必填项与文本边界。
    /// - Parameter campaign: 待校验的战役实体。
    /// - Throws: `DomainValidationError` 当标题为空或自定义规则名缺失时抛出。
    public static func validate(_ campaign: Campaign) throws {
        let trimmedTitle = campaign.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedTitle.isEmpty {
            throw DomainValidationError(field: "title", message: "战役名称不能为空，请为这段星图编年命名。")
        }
        if trimmedTitle.count > 80 {
            throw DomainValidationError(field: "title", message: "战役名称请控制在 80 个字符以内。")
        }
        if campaign.rulesetKind == .custom {
            let customName = campaign.customRulesetName.trimmingCharacters(in: .whitespacesAndNewlines)
            if customName.isEmpty {
                throw DomainValidationError(field: "customRulesetName", message: "选择「自定义法则」时，请填写规则名称。")
            }
        }
    }

    /// 【业务意图】：校验角色实体的必填字段与生命/等级数值边界。
    /// - Parameter character: 待校验的角色实体。
    /// - Throws: `DomainValidationError` 当角色名空、最大生命非正数或当前生命越界时抛出。
    public static func validate(_ character: Character) throws {
        let trimmedName = character.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty {
            throw DomainValidationError(field: "name", message: "角色姓名不能为空。")
        }
        if trimmedName.count > 60 {
            throw DomainValidationError(field: "name", message: "角色姓名请控制在 60 个字符以内。")
        }
        if character.maxHP < 1 {
            throw DomainValidationError(field: "maxHP", message: "最大生命值必须至少为 1。")
        }
        if character.currentHP < 0 || character.currentHP > character.maxHP {
            throw DomainValidationError(field: "currentHP", message: "当前生命值必须位于 0 与最大生命值之间。")
        }
        if character.levelOrTier < 1 || character.levelOrTier > 100 {
            throw DomainValidationError(field: "levelOrTier", message: "等级/位阶需位于 1 ~ 100 之间。")
        }
    }

    /// 【业务意图】：校验团务日志实体的期数、标题与时长约束。
    /// - Parameter session: 待校验的团务日志。
    /// - Throws: `DomainValidationError` 当标题为空或期数非正时抛出。
    public static func validate(_ session: SessionLog) throws {
        let trimmedTitle = session.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedTitle.isEmpty {
            throw DomainValidationError(field: "title", message: "团务章节标题不能为空。")
        }
        if session.sessionNumber < 1 {
            throw DomainValidationError(field: "sessionNumber", message: "团务期数必须从第 1 幕起计。")
        }
        if session.durationMinutes < 0 || session.durationMinutes > 1440 {
            throw DomainValidationError(field: "durationMinutes", message: "单次开团时长需在 0 ~ 1440 分钟内。")
        }
    }

    /// 【业务意图】：校验设定集 NPC 实体的必填名称与战斗防线数值合法性。
    public static func validate(_ npc: NPC) throws {
        let trimmed = npc.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            throw DomainValidationError(field: "name", message: "NPC 姓名或称谓不能为空。")
        }
        if trimmed.count > 60 {
            throw DomainValidationError(field: "name", message: "NPC 姓名请控制在 60 个字符以内。")
        }
        if npc.combatMaxHP < 1 {
            throw DomainValidationError(field: "combatMaxHP", message: "NPC 最大生命值至少为 1。")
        }
    }

    /// 【业务意图】：校验世界地点实体的名称、层级防自环与险度边界。
    public static func validate(_ location: Location) throws {
        let trimmed = location.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            throw DomainValidationError(field: "name", message: "地点名称不能为空。")
        }
        if location.parentLocationId == location.id {
            throw DomainValidationError(field: "parentLocationId", message: "地点不能将自身设为上级疆域。")
        }
        if location.hazardRating < 0 || location.hazardRating > 10 {
            throw DomainValidationError(field: "hazardRating", message: "险度评级需在 0 ~ 10 之间。")
        }
    }

    /// 【业务意图】：校验任务与线索实体的标题合法性。
    public static func validate(_ quest: Quest) throws {
        let trimmed = quest.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            throw DomainValidationError(field: "title", message: "任务标题不能为空。")
        }
        if trimmed.count > 80 {
            throw DomainValidationError(field: "title", message: "任务标题请控制在 80 个字符以内。")
        }
    }

    /// 【业务意图】：校验物品与遗物实体的名称、数量及充能边界。
    public static func validate(_ item: Item) throws {
        let trimmed = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            throw DomainValidationError(field: "name", message: "物品名称不能为空。")
        }
        if item.quantity < 0 {
            throw DomainValidationError(field: "quantity", message: "物品数量不能为负数。")
        }
        if item.chargesCurrent < 0 || item.chargesCurrent > item.chargesMax {
            throw DomainValidationError(field: "chargesCurrent", message: "当前充能数需位于 0 与上限之间。")
        }
    }

    /// 【业务意图】：校验派系与组织实体的名称、影响层级与声望边界。
    public static func validate(_ faction: Faction) throws {
        let trimmed = faction.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            throw DomainValidationError(field: "name", message: "派系名称不能为空。")
        }
        if faction.influenceTier < 1 || faction.influenceTier > 10 {
            throw DomainValidationError(field: "influenceTier", message: "派系影响力需位于 1 ~ 10 阶之间。")
        }
        if faction.reputationScore < -100 || faction.reputationScore > 100 {
            throw DomainValidationError(field: "reputationScore", message: "队伍声望值需位于 -100 ~ +100 之间。")
        }
    }

    /// 【业务意图】：校验编年史大事记实体的标题与游戏内日期合法性。
    public static func validate(_ event: ChronicleEvent) throws {
        let trimmed = event.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            throw DomainValidationError(field: "title", message: "编年史大事记标题不能为空。")
        }
        if event.inGameDate.day < 1 {
            throw DomainValidationError(field: "inGameDate", message: "日期日序不能小于 1。")
        }
    }

    /// 【业务意图】：校验自定义历法系统的月份、星期与卫星配置。
    public static func validate(_ calendar: CampaignCalendarSystem) throws {
        let trimmed = calendar.calendarName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            throw DomainValidationError(field: "calendarName", message: "历法名称不能为空。")
        }
        if calendar.months.isEmpty {
            throw DomainValidationError(field: "months", message: "历法至少需要包含 1 个月份。")
        }
        for month in calendar.months {
            if month.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                throw DomainValidationError(field: "months", message: "月份名称不能为空。")
            }
            if month.dayCount < 1 {
                throw DomainValidationError(field: "months", message: "月份「\(month.name)」天数至少为 1。")
            }
        }
    }
}
