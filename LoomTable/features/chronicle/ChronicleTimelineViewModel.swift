//
//  ChronicleTimelineViewModel.swift
//  LoomTable
//
//  【职责说明】：管理编年史时间线、战役自定义历法推进（单日/一周/满月月相）、自动摘取团务与战局大事记及「上次发生了什么」开团回顾。
//  【设计模式】：MVVM ViewModel + 观察者订阅 + 命令调度。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
//

import Foundation
import Observation

/// 【职责说明】：编年史缩放粒度（全景纪元 / 近一年窗口 / 近一月细览）。
/// 【设计模式】：视图缩放策略枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ChronicleTimelineZoomLevel: String, CaseIterable, Sendable, Identifiable {
    case eraOverview
    case yearWindow
    case monthCloseUp

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .eraOverview: return "全景纪元"
        case .yearWindow: return "当年卷轴"
        case .monthCloseUp: return "近一月细览"
        }
    }
}

/// 【职责说明】：编年史时间线主 ViewModel。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class ChronicleTimelineViewModel {
    public let campaignId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var campaign: Campaign?
    public private(set) var events: [ChronicleEvent] = []
    public private(set) var sessions: [SessionLog] = []
    public private(set) var encounters: [CombatEncounter] = []
    public private(set) var locations: [Location] = []
    public private(set) var npcs: [NPC] = []
    public private(set) var quests: [Quest] = []
    public private(set) var characters: [Character] = []
    public private(set) var allRefs: [WikiEntityRef] = []
    public private(set) var pendingAutoExtractEvents: [ChronicleEvent] = []

    public var selectedCategory: ChronicleEventCategory? = nil
    public var searchKeyword: String = ""
    public var zoomLevel: ChronicleTimelineZoomLevel = .eraOverview
    public var selectedEventId: UUID? = nil
    public var sortDescending: Bool = true

    public init(campaignId: UUID, container: AppContainer) {
        self.campaignId = campaignId
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public var calendar: CampaignCalendarSystem {
        campaign?.calendarSystem ?? CampaignCalendarSystem.starClockHarborPreset()
    }

    public var formattedCurrentDate: String {
        CampaignCalendarEngine.formatDate(calendar.currentDate, in: calendar)
    }

    public var currentMoonReadings: [MoonPhaseReading] {
        CampaignCalendarEngine.moonPhases(on: calendar.currentDate, in: calendar)
    }

    public var todayFestivals: [CalendarFestivalDefinition] {
        CampaignCalendarEngine.festivals(on: calendar.currentDate, in: calendar)
    }

    public var upcomingFestivals: [UpcomingFestivalNotice] {
        CampaignCalendarEngine.upcomingFestivals(from: calendar.currentDate, withinDays: 21, in: calendar)
    }

    public func reload() {
        do {
            self.campaign = try container.campaignRepository.fetchCampaign(id: campaignId)
            self.events = try container.chronicleRepository.fetchEvents(campaignId: campaignId)
            self.sessions = try container.sessionRepository.fetchSessions(campaignId: campaignId)
            self.encounters = try container.encounterRepository.fetchEncounters(campaignId: campaignId)
            self.locations = try container.locationRepository.fetchLocations(campaignId: campaignId)
            self.npcs = try container.npcRepository.fetchNPCs(campaignId: campaignId)
            self.quests = try container.questRepository.fetchQuests(campaignId: campaignId)
            self.characters = try container.characterRepository.fetchCharacters(campaignId: campaignId)
            let items = try container.itemRepository.fetchItems(campaignId: campaignId)
            let factions = try container.factionRepository.fetchFactions(campaignId: campaignId)

            self.allRefs = WikiLinkParserAndIndexEngine.collectAllRefs(
                npcs: npcs,
                locations: locations,
                quests: quests,
                items: items,
                factions: factions
            )
            if let campaign {
                self.pendingAutoExtractEvents = ChronicleAutoExtractEngine.extractMissingEvents(
                    campaign: campaign,
                    sessions: sessions,
                    encounters: encounters,
                    existingEvents: events,
                    locations: locations,
                    npcs: npcs
                )
            }
        } catch {
            container.router.showToast("读取编年史失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public var filteredEvents: [ChronicleEvent] {
        let nowAbs = CampaignCalendarEngine.absoluteDay(for: calendar.currentDate, in: calendar)
        let yearDays = CampaignCalendarEngine.daysInYear(for: calendar)
        let keyword = searchKeyword.trimmingCharacters(in: .whitespacesAndNewlines)

        let filtered = events.filter { ev in
            if let cat = selectedCategory, ev.category != cat { return false }
            if !keyword.isEmpty {
                let hay = "\(ev.title) \(ev.summary) \(ev.inGameDateLabel) \(ev.tags.joined(separator: " "))"
                if !hay.localizedCaseInsensitiveContains(keyword) { return false }
            }
            let evAbs = CampaignCalendarEngine.absoluteDay(for: ev.inGameDate, in: calendar)
            switch zoomLevel {
            case .eraOverview:
                return true
            case .yearWindow:
                return abs(evAbs - nowAbs) <= yearDays
            case .monthCloseUp:
                return abs(evAbs - nowAbs) <= 35
            }
        }
        return filtered.sorted { lhs, rhs in
            if lhs.inGameDate != rhs.inGameDate {
                return sortDescending ? (lhs.inGameDate > rhs.inGameDate) : (lhs.inGameDate < rhs.inGameDate)
            }
            return sortDescending ? (lhs.createdAt > rhs.createdAt) : (lhs.createdAt < rhs.createdAt)
        }
    }

    public var rulerAxisBounds: (minDay: Int, maxDay: Int, currentDay: Int, markers: [ChronicleAxisMarker]) {
        let nowAbs = CampaignCalendarEngine.absoluteDay(for: calendar.currentDate, in: calendar)
        let allDays = filteredEvents.map { CampaignCalendarEngine.absoluteDay(for: $0.inGameDate, in: calendar) } + [nowAbs]
        let minDay: Int
        let maxDay: Int
        switch zoomLevel {
        case .eraOverview:
            minDay = (allDays.min() ?? nowAbs) - 10
            maxDay = (allDays.max() ?? nowAbs) + 10
        case .yearWindow:
            let half = max(30, CampaignCalendarEngine.daysInYear(for: calendar) / 2)
            minDay = nowAbs - half
            maxDay = nowAbs + half
        case .monthCloseUp:
            minDay = nowAbs - 20
            maxDay = nowAbs + 20
        }
        let markers = filteredEvents.map { ev in
            ChronicleAxisMarker(
                id: ev.id,
                title: ev.title,
                absoluteDay: CampaignCalendarEngine.absoluteDay(for: ev.inGameDate, in: calendar),
                colorHex: ev.category.colorHex,
                isPinned: ev.isPinnedMilestone,
                isSelected: ev.id == selectedEventId
            )
        }
        return (minDay, max(minDay + 2, maxDay), nowAbs, markers)
    }

    // MARK: - 历法推进与编年动作

    public func advanceInGameDays(_ delta: Int) {
        guard let campaign else { return }
        var nextCalendar = campaign.calendarSystem
        nextCalendar.currentDate = CampaignCalendarEngine.advance(
            date: nextCalendar.currentDate,
            byDays: delta,
            in: nextCalendar
        )
        let sign = delta >= 0 ? "+\(delta)" : "\(delta)"
        let cmd = UpdateCampaignCalendarCommand(
            previous: campaign,
            newCalendar: nextCalendar,
            repository: container.campaignRepository,
            eventBus: container.eventBus,
            customTitle: "世界历法推进 \(sign) 天"
        )
        do {
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("推进历法失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func autoExtractMissingEvents() {
        guard !pendingAutoExtractEvents.isEmpty else {
            container.router.showToast("所有团务与战局均已同步至编年史", tone: .arcaneBrass)
            return
        }
        let cmd = BatchImportChronicleEventsCommand(
            events: pendingAutoExtractEvents,
            repository: container.chronicleRepository,
            eventBus: container.eventBus
        )
        do {
            try container.commandHistory.perform(cmd)
            container.router.showToast("已自动摘取 \(pendingAutoExtractEvents.count) 条大事记入编年史", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("同步编年史失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func openCreateEvent() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.createChronicleEvent(campaignId: campaignId))
    }

    public func openEditEvent(_ event: ChronicleEvent) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.editChronicleEvent(event))
    }

    public func openCalendarEditor() {
        guard let campaign else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.campaignCalendarEditor(campaign))
    }

    public func openLastTimeRecap() {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.lastTimeRecap(campaignId: campaignId))
    }

    public func deleteEvent(_ event: ChronicleEvent) {
        do {
            try container.commandHistory.perform(
                DeleteChronicleEventCommand(event: event, repository: container.chronicleRepository, eventBus: container.eventBus)
            )
        } catch {
            container.router.showToast("删除大事记失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
