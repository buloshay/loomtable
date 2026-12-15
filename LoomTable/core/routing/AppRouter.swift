//
//  AppRouter.swift
//  LoomTable
//
//  【职责说明】：集中管理「织局 LoomTable」的全局 Tab 切换、NavigationStack 堆栈、模态弹窗、火漆确认框与轻提示。
//  【设计模式】：中介者模式 (Mediator) + 外观模式 (Facade)。
//  【设计原则】：遵循迪米特法则 (LoD) 与单一职责原则 (SRP)，子页面不直接持有彼此或全局弹窗实现。
//

import Foundation
import Observation

/// 【职责说明】：应用底部黄铜星盘 Tab 栏枚举。
/// 【设计模式】：类型安全路由键。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum MainTab: String, CaseIterable, Sendable, Identifiable {
    case campaigns
    case characters
    case dice
    case combat
    case desk

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .campaigns: return "战役台"
        case .characters: return "角色阁"
        case .dice: return "骰子盘"
        case .combat: return "先攻台"
        case .desk: return "案头录"
        }
    }

    public var systemSymbol: String {
        switch self {
        case .campaigns: return "book.closed.fill"
        case .characters: return "person.text.rectangle.fill"
        case .dice: return "die.face.5.fill"
        case .combat: return "bolt.shield.fill"
        case .desk: return "compass.drawing"
        }
    }
}

/// 【职责说明】：战役导航栈内二级目的地。
/// 【设计模式】：类型安全路由枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CampaignDestination: Hashable, Sendable {
    case campaignDetail(UUID)
    case characterDetail(UUID)
    case sessionDetail(UUID)
    case sessionConsole(UUID)
    case sessionWrapUp(UUID)
    case combatEncounter(UUID)
    case wikiHub(campaignId: UUID, initialTab: WikiEntityKind)
    case wikiNPCDetail(campaignId: UUID, npcId: UUID)
    case wikiLocationDetail(campaignId: UUID, locationId: UUID)
    case wikiQuestDetail(campaignId: UUID, questId: UUID)
    case wikiItemDetail(campaignId: UUID, itemId: UUID)
    case wikiFactionDetail(campaignId: UUID, factionId: UUID)
    case constellationGraph(campaignId: UUID, focusEntityId: UUID?)
    case chronicleTimeline(campaignId: UUID)
    case gmPrepStudio(campaignId: UUID)
    case globalSearch(campaignId: UUID?)
}

/// 【职责说明】：角色阁导航栈内二级目的地。
/// 【设计模式】：类型安全路由枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CharacterDestination: Hashable, Sendable {
    case characterDetail(UUID)
}

/// 【职责说明】：先攻台导航栈内二级目的地。
/// 【设计模式】：类型安全路由枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CombatDestination: Hashable, Sendable {
    case encounterCommand(UUID)
}

/// 【职责说明】：全局模态 Sheet 弹窗类型枚举。
/// 【设计模式】：类型安全路由枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SheetDestination: Identifiable, Sendable {
    case createCampaign
    case editCampaign(Campaign)
    case createCharacter(defaultCampaignId: UUID?, defaultRuleset: RulesetKind?)
    case editCharacter(Character)
    case characterLevelUp(Character)
    case characterRest(Character)
    case characterFullSheet(Character)
    case characterComparison([Character])
    case campaignRosterImport(campaignId: UUID)
    case createSession(campaignId: UUID)
    case editSession(SessionLog)
    case npcInspector(NPC)
    case quickDiceRoller(DiceQuickLaunchContext)
    case createWikiNPC(campaignId: UUID, prefillName: String?)
    case editWikiNPC(NPC)
    case createWikiLocation(campaignId: UUID, parentId: UUID?, prefillName: String?)
    case editWikiLocation(Location)
    case createWikiQuest(campaignId: UUID, prefillName: String?)
    case editWikiQuest(Quest)
    case createWikiItem(campaignId: UUID, prefillName: String?)
    case editWikiItem(Item)
    case createWikiFaction(campaignId: UUID, prefillName: String?)
    case editWikiFaction(Faction)
    case campaignCalendarEditor(Campaign)
    case createChronicleEvent(campaignId: UUID)
    case editChronicleEvent(ChronicleEvent)
    case lastTimeRecap(campaignId: UUID)
    case wikiParchmentExport(WikiExportRequest)
    case sessionPlayerHandoutExport(sessionId: UUID)
    case sessionSceneEditor(sessionId: UUID, editing: SessionSceneEntry?)
    case sessionTemplatePicker(sessionId: UUID)
    case widgetCompanionConfig

    public var id: String {
        switch self {
        case .createCampaign:
            return "createCampaign"
        case .editCampaign(let c):
            return "editCampaign-\(c.id.uuidString)"
        case .createCharacter(let cid, _):
            return "createCharacter-\(cid?.uuidString ?? "none")"
        case .editCharacter(let ch):
            return "editCharacter-\(ch.id.uuidString)"
        case .characterLevelUp(let ch):
            return "characterLevelUp-\(ch.id.uuidString)"
        case .characterRest(let ch):
            return "characterRest-\(ch.id.uuidString)"
        case .characterFullSheet(let ch):
            return "characterFullSheet-\(ch.id.uuidString)"
        case .characterComparison(let list):
            let ids = list.map(\.id.uuidString).joined(separator: "_")
            return "characterComparison-\(ids)"
        case .campaignRosterImport(let cid):
            return "campaignRosterImport-\(cid.uuidString)"
        case .createSession(let cid):
            return "createSession-\(cid.uuidString)"
        case .editSession(let s):
            return "editSession-\(s.id.uuidString)"
        case .npcInspector(let npc):
            return "npcInspector-\(npc.id.uuidString)"
        case .quickDiceRoller(let ctx):
            return "quickDiceRoller-\(ctx.id.uuidString)"
        case .createWikiNPC(let cid, let prefill):
            return "createWikiNPC-\(cid.uuidString)-\(prefill ?? "")"
        case .editWikiNPC(let npc):
            return "editWikiNPC-\(npc.id.uuidString)"
        case .createWikiLocation(let cid, _, let prefill):
            return "createWikiLocation-\(cid.uuidString)-\(prefill ?? "")"
        case .editWikiLocation(let loc):
            return "editWikiLocation-\(loc.id.uuidString)"
        case .createWikiQuest(let cid, let prefill):
            return "createWikiQuest-\(cid.uuidString)-\(prefill ?? "")"
        case .editWikiQuest(let q):
            return "editWikiQuest-\(q.id.uuidString)"
        case .createWikiItem(let cid, let prefill):
            return "createWikiItem-\(cid.uuidString)-\(prefill ?? "")"
        case .editWikiItem(let item):
            return "editWikiItem-\(item.id.uuidString)"
        case .createWikiFaction(let cid, let prefill):
            return "createWikiFaction-\(cid.uuidString)-\(prefill ?? "")"
        case .editWikiFaction(let fac):
            return "editWikiFaction-\(fac.id.uuidString)"
        case .campaignCalendarEditor(let camp):
            return "campaignCalendarEditor-\(camp.id.uuidString)"
        case .createChronicleEvent(let cid):
            return "createChronicleEvent-\(cid.uuidString)"
        case .editChronicleEvent(let ev):
            return "editChronicleEvent-\(ev.id.uuidString)"
        case .lastTimeRecap(let cid):
            return "lastTimeRecap-\(cid.uuidString)"
        case .wikiParchmentExport(let req):
            return req.id
        case .sessionPlayerHandoutExport(let sid):
            return "sessionPlayerHandoutExport-\(sid.uuidString)"
        case .sessionSceneEditor(let sid, let editing):
            return "sessionSceneEditor-\(sid.uuidString)-\(editing?.id.uuidString ?? "new")"
        case .sessionTemplatePicker(let sid):
            return "sessionTemplatePicker-\(sid.uuidString)"
        case .widgetCompanionConfig:
            return "widgetCompanionConfig"
        }
    }
}

/// 【职责说明】：自定义火漆确认对话框数据载荷（彻底替代系统 `.alert`）。
/// 【设计模式】：值对象载荷。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ConfirmDialogPayload: Identifiable {
    public let id = UUID()
    public let title: String
    public let message: String
    public let confirmTitle: String
    public let cancelTitle: String
    public let isDestructive: Bool
    public let onConfirm: @MainActor () -> Void

    public init(
        title: String,
        message: String,
        confirmTitle: String = "确认执行",
        cancelTitle: String = "暂且搁置",
        isDestructive: Bool = true,
        onConfirm: @escaping @MainActor () -> Void
    ) {
        self.title = title
        self.message = message
        self.confirmTitle = confirmTitle
        self.cancelTitle = cancelTitle
        self.isDestructive = isDestructive
        self.onConfirm = onConfirm
    }
}

/// 【职责说明】：顶部奥术羊皮纸轻提示横幅载荷。
/// 【设计模式】：值对象载荷。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ToastPayload: Identifiable, Equatable, Sendable {
    public enum Tone: Sendable, Equatable {
        case arcaneBrass
        case emeraldSuccess
        case crimsonAlert
    }

    public let id: UUID
    public let message: String
    public let tone: Tone

    public init(id: UUID = UUID(), message: String, tone: Tone = .arcaneBrass) {
        self.id = id
        self.message = message
        self.tone = tone
    }
}

/// 【职责说明】：全应用导航与浮层路由状态协调器。
/// 【设计模式】：中介者模式 (Mediator) + 外观模式 (Facade)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
@MainActor
@Observable
public final class AppRouter {
    public var selectedTab: MainTab = .campaigns
    public var campaignPath: [CampaignDestination] = []
    public var characterPath: [CharacterDestination] = []
    public var combatPath: [CombatDestination] = []
    public var activeSheet: SheetDestination?
    public var confirmDialog: ConfirmDialogPayload?
    public var activeToast: ToastPayload?

    private var toastDismissTask: Task<Void, Never>?

    public init() {}

    public func switchTab(to tab: MainTab) {
        selectedTab = tab
    }

    public func pushCampaignDetail(_ campaignId: UUID) {
        selectedTab = .campaigns
        campaignPath.append(.campaignDetail(campaignId))
    }

    public func pushCharacterFromCampaign(_ characterId: UUID) {
        campaignPath.append(.characterDetail(characterId))
    }

    public func pushSessionDetail(_ sessionId: UUID) {
        campaignPath.append(.sessionDetail(sessionId))
    }

    public func pushSessionConsole(_ sessionId: UUID, campaignId: UUID? = nil) {
        if let campaignId {
            selectedTab = .campaigns
            if !campaignPath.contains(.campaignDetail(campaignId)) {
                campaignPath = [.campaignDetail(campaignId)]
            }
        }
        campaignPath.append(.sessionConsole(sessionId))
    }

    public func pushSessionWrapUp(_ sessionId: UUID, campaignId: UUID? = nil) {
        if let campaignId {
            selectedTab = .campaigns
            if !campaignPath.contains(.campaignDetail(campaignId)) {
                campaignPath = [.campaignDetail(campaignId)]
            }
        }
        campaignPath.append(.sessionWrapUp(sessionId))
    }

    /// 【业务意图】：消费来自 WidgetKit 小组件或灵动岛的 `LoomTableDeepLink`，直达对应页面。
    public func handleDeepLink(_ link: LoomTableDeepLink, resolvedSessionCampaignId: UUID? = nil) {
        activeSheet = nil
        switch link {
        case .sessionConsole(let sid, let cid):
            selectedTab = .campaigns
            let targetCamp = cid ?? resolvedSessionCampaignId
            if let targetCamp {
                campaignPath = [.campaignDetail(targetCamp), .sessionConsole(sid)]
            } else {
                campaignPath = [.sessionConsole(sid)]
            }
        case .sessionDetail(let sid, let cid):
            selectedTab = .campaigns
            let targetCamp = cid ?? resolvedSessionCampaignId
            if let targetCamp {
                campaignPath = [.campaignDetail(targetCamp), .sessionDetail(sid)]
            } else {
                campaignPath = [.sessionDetail(sid)]
            }
        case .sessionWrapUp(let sid, let cid):
            selectedTab = .campaigns
            let targetCamp = cid ?? resolvedSessionCampaignId
            if let targetCamp {
                campaignPath = [.campaignDetail(targetCamp), .sessionWrapUp(sid)]
            } else {
                campaignPath = [.sessionWrapUp(sid)]
            }
        case .campaignDetail(let cid):
            selectedTab = .campaigns
            campaignPath = [.campaignDetail(cid)]
        case .gmPrepStudio(let cid):
            selectedTab = .campaigns
            campaignPath = [.campaignDetail(cid), .gmPrepStudio(campaignId: cid)]
        case .chronicleTimeline(let cid):
            selectedTab = .campaigns
            campaignPath = [.campaignDetail(cid), .chronicleTimeline(campaignId: cid)]
        case .diceWorkbench(let expr, let label, let cid):
            selectedTab = .dice
            if let expr, !expr.isEmpty {
                activeSheet = .quickDiceRoller(DiceQuickLaunchContext(
                    campaignId: cid,
                    rollerName: "桌面捷径",
                    label: label ?? "命运骰子",
                    expression: expr
                ))
            }
        case .combatEncounter(let eid):
            selectedTab = .combat
            combatPath = [.encounterCommand(eid)]
        case .characterDetail(let chId):
            selectedTab = .characters
            characterPath = [.characterDetail(chId)]
        }
    }

    public func pushCombatFromCampaign(_ encounterId: UUID) {
        campaignPath.append(.combatEncounter(encounterId))
    }

    public func pushCombatEncounter(_ encounterId: UUID) {
        selectedTab = .combat
        combatPath.append(.encounterCommand(encounterId))
    }

    public func pushCharacterDetail(_ characterId: UUID) {
        selectedTab = .characters
        characterPath.append(.characterDetail(characterId))
    }

    public func pushWikiHub(campaignId: UUID, initialTab: WikiEntityKind = .npc) {
        selectedTab = .campaigns
        campaignPath.append(.wikiHub(campaignId: campaignId, initialTab: initialTab))
    }

    public func pushWikiEntry(campaignId: UUID, kind: WikiEntityKind, entityId: UUID) {
        selectedTab = .campaigns
        switch kind {
        case .npc:
            campaignPath.append(.wikiNPCDetail(campaignId: campaignId, npcId: entityId))
        case .location:
            campaignPath.append(.wikiLocationDetail(campaignId: campaignId, locationId: entityId))
        case .quest:
            campaignPath.append(.wikiQuestDetail(campaignId: campaignId, questId: entityId))
        case .item:
            campaignPath.append(.wikiItemDetail(campaignId: campaignId, itemId: entityId))
        case .faction:
            campaignPath.append(.wikiFactionDetail(campaignId: campaignId, factionId: entityId))
        }
    }

    public func pushConstellation(campaignId: UUID, focusEntityId: UUID? = nil) {
        selectedTab = .campaigns
        campaignPath.append(.constellationGraph(campaignId: campaignId, focusEntityId: focusEntityId))
    }

    public func pushChronicle(campaignId: UUID) {
        selectedTab = .campaigns
        campaignPath.append(.chronicleTimeline(campaignId: campaignId))
    }

    public func pushGMPrep(campaignId: UUID) {
        selectedTab = .campaigns
        campaignPath.append(.gmPrepStudio(campaignId: campaignId))
    }

    public func pushGlobalSearch(campaignId: UUID? = nil) {
        selectedTab = .campaigns
        campaignPath.append(.globalSearch(campaignId: campaignId))
    }

    public func popCampaignPath() {
        if !campaignPath.isEmpty {
            campaignPath.removeLast()
        }
    }

    public func presentSheet(_ sheet: SheetDestination) {
        activeSheet = sheet
    }

    public func dismissSheet() {
        activeSheet = nil
    }

    public func presentConfirm(_ payload: ConfirmDialogPayload) {
        confirmDialog = payload
    }

    public func dismissConfirm() {
        confirmDialog = nil
    }

    public func showToast(_ message: String, tone: ToastPayload.Tone = .arcaneBrass) {
        toastDismissTask?.cancel()
        let toast = ToastPayload(message: message, tone: tone)
        activeToast = toast
        toastDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2.8))
            guard !Task.isCancelled, self?.activeToast?.id == toast.id else { return }
            self?.activeToast = nil
        }
    }

    public func dismissToast() {
        toastDismissTask?.cancel()
        activeToast = nil
    }
}
