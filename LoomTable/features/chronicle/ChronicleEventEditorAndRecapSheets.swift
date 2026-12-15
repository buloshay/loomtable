//
//  ChronicleEventEditorAndRecapSheets.swift
//  LoomTable
//
//  【职责说明】：提供编年史大事记创建/编辑弹窗（绑定战役历法日期与 `[[` 链接）以及「上次发生了什么」开团回顾全屏卷宗视图。
//  【设计模式】：MVVM Sheet Views。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI
import UIKit

// MARK: - 1. 编年史大事记编辑器 Sheet

/// 【职责说明】：编写或修订单条编年史大事记的模态表单。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ChronicleEventEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let campaignId: UUID
    private let originalEvent: ChronicleEvent?
    private let calendar: CampaignCalendarSystem
    private let availableRefs: [WikiEntityRef]

    @State private var title: String
    @State private var summary: String
    @State private var category: ChronicleEventCategory
    @State private var inGameDate: InGameCalendarDate
    @State private var gmSecretNote: String
    @State private var isPinnedMilestone: Bool
    @State private var isRevealedToPlayers: Bool
    @State private var tagsInput: String
    @State private var titleError: String? = nil

    public init(container: AppContainer, campaignId: UUID, editing event: ChronicleEvent? = nil) {
        self.container = container
        self.campaignId = campaignId
        self.originalEvent = event

        let campaign = try? container.campaignRepository.fetchCampaign(id: campaignId)
        let cal = campaign?.calendarSystem ?? .starClockHarborPreset()
        self.calendar = cal

        let npcs = (try? container.npcRepository.fetchNPCs(campaignId: campaignId)) ?? []
        let locs = (try? container.locationRepository.fetchLocations(campaignId: campaignId)) ?? []
        let quests = (try? container.questRepository.fetchQuests(campaignId: campaignId)) ?? []
        let items = (try? container.itemRepository.fetchItems(campaignId: campaignId)) ?? []
        let facs = (try? container.factionRepository.fetchFactions(campaignId: campaignId)) ?? []
        self.availableRefs = WikiLinkParserAndIndexEngine.collectAllRefs(npcs: npcs, locations: locs, quests: quests, items: items, factions: facs)

        if let event {
            _title = State(initialValue: event.title)
            _summary = State(initialValue: event.summary)
            _category = State(initialValue: event.category)
            _inGameDate = State(initialValue: event.inGameDate)
            _gmSecretNote = State(initialValue: event.gmSecretNote)
            _isPinnedMilestone = State(initialValue: event.isPinnedMilestone)
            _isRevealedToPlayers = State(initialValue: event.isRevealedToPlayers)
            _tagsInput = State(initialValue: event.tags.joined(separator: "，"))
        } else {
            _title = State(initialValue: "")
            _summary = State(initialValue: "")
            _category = State(initialValue: .worldHistory)
            _inGameDate = State(initialValue: cal.currentDate)
            _gmSecretNote = State(initialValue: "")
            _isPinnedMilestone = State(initialValue: false)
            _isRevealedToPlayers = State(initialValue: true)
            _tagsInput = State(initialValue: "")
        }
    }

    private var safeMonthIndex: Int {
        max(0, min(calendar.months.count - 1, inGameDate.monthIndex))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: originalEvent == nil ? "记入编年史" : "修订大事记", subtitle: "CHRONICLE EDITOR") {
                HStack(spacing: 8) {
                    ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                        container.router.dismissSheet()
                    }
                    ArcaneButton("保存", variant: .brassPrimary, compact: true) {
                        saveEvent()
                    }
                    .accessibilityIdentifier("chronicleEditor.topSaveButton")
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("事件纲要与历法坐标")
                            ArcaneTextField(
                                label: "事件标题（必填）",
                                placeholder: "例如：外礁黑曜石密门初开",
                                text: $title,
                                systemImage: "hourglass",
                                errorMessage: titleError,
                                inputIdentifier: "chronicleEditor.titleField"
                            )

                            Text("事件类别")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(ChronicleEventCategory.allCases) { cat in
                                        ArcaneChipTag(cat.displayName, tintColor: Color(hex: cat.colorHex), isSelected: category == cat) {
                                            category = cat
                                        }
                                    }
                                }
                            }

                            ArcaneStepper(title: "历法年份", value: $inGameDate.year, range: 1...9999)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(Array(calendar.months.enumerated()), id: \.offset) { idx, m in
                                        ArcaneChipTag(m.name, isSelected: inGameDate.monthIndex == idx) {
                                            inGameDate.monthIndex = idx
                                            inGameDate = CampaignCalendarEngine.normalizedDate(inGameDate, in: calendar)
                                        }
                                    }
                                }
                            }
                            ArcaneStepper(title: "日序", value: $inGameDate.day, range: 1...max(1, calendar.months[safeMonthIndex].dayCount))

                            Text("日期预览：\(CampaignCalendarEngine.formatDate(inGameDate, in: calendar))")
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.brassBrightHighlight)
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("编年正文与密注", subtitle: "支持输入 [[ 唤起条目引用")
                            WikiLinkTextEditor(
                                label: "大事记详述（支持 [[链接]]）",
                                placeholder: "写明因果、在场人物与世界影响...",
                                text: $summary,
                                availableRefs: availableRefs,
                                minHeight: 96,
                                inputIdentifier: "chronicleEditor.summaryField"
                            )
                            ArcaneTextField(label: "GM 隐秘附注", placeholder: "对玩家隐瞒的真实内情...", text: $gmSecretNote)
                            ArcaneToggleRow(title: "置顶为关键里程碑", systemImage: "pin.fill", isOn: $isPinnedMilestone)
                            ArcaneToggleRow(title: "公开于开团回顾", systemImage: "eye", isOn: $isRevealedToPlayers)
                            ArcaneTextField(label: "标签（逗号分隔）", placeholder: "转折点，星象", text: $tagsInput)
                        }
                    }

                    ArcaneButton(originalEvent == nil ? "落笔入编年" : "保存修订", systemImage: "checkmark.seal.fill", variant: .brassPrimary, fullWidth: true) {
                        saveEvent()
                    }
                    .accessibilityIdentifier("chronicleEditor.saveButton")
                }
                .padding(ArcaneMetrics.spacingM)
                .padding(.bottom, 40)
            }
        }
        .arcaneBackdrop(starSeed: 853, showStarMap: false)
    }

    private func saveEvent() {
        titleError = nil
        let parsedTags = tagsInput
            .split { $0 == "," || $0 == "，" || $0 == "、" }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let normDate = CampaignCalendarEngine.normalizedDate(inGameDate, in: calendar)
        let dateLabel = CampaignCalendarEngine.formatDate(normDate, in: calendar, includeWeekday: false)
        let now = Date()

        let draft = ChronicleEvent(
            id: originalEvent?.id ?? UUID(),
            campaignId: campaignId,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            source: originalEvent?.source ?? .manual,
            inGameDate: normDate,
            inGameDateLabel: dateLabel,
            sessionNumber: originalEvent?.sessionNumber,
            linkedSessionId: originalEvent?.linkedSessionId,
            linkedEncounterId: originalEvent?.linkedEncounterId,
            linkedEntityIds: originalEvent?.linkedEntityIds ?? [],
            gmSecretNote: gmSecretNote.trimmingCharacters(in: .whitespacesAndNewlines),
            isPinnedMilestone: isPinnedMilestone,
            isRevealedToPlayers: isRevealedToPlayers,
            tags: parsedTags,
            isSample: originalEvent?.isSample ?? false,
            createdAt: originalEvent?.createdAt ?? now,
            updatedAt: now
        )

        do {
            try DomainValidator.validate(draft)
            try container.commandHistory.perform(
                SaveChronicleEventCommand(previous: originalEvent, updated: draft, repository: container.chronicleRepository, eventBus: container.eventBus)
            )
            container.router.dismissSheet()
        } catch let err as DomainValidationError {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            if err.field == "title" {
                titleError = err.message
            } else {
                container.router.showToast(err.message, tone: .crimsonAlert)
            }
        } catch {
            container.router.showToast("保存失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}

// MARK: - 2. 「上次发生了什么」开团回顾 Sheet

/// 【职责说明】：开团前 60 秒回顾全屏卷宗页，聚合作战回顾、未解悬念、星象月相与紧急任务。
/// 【设计模式】：Projection Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LastTimeOnRecapSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let campaignId: UUID

    @State private var snapshot: LastTimeRecapSnapshot? = nil

    public init(container: AppContainer, campaignId: UUID) {
        self.container = container
        self.campaignId = campaignId
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "上次发生了什么", subtitle: "PREVIOUSLY ON · 开团回顾") {
                HStack(spacing: 8) {
                    if let snapshot {
                        ArcaneButton("复制口播", systemImage: "doc.on.doc", variant: .parchmentSecondary, compact: true) {
                            UIPasteboard.general.string = snapshot.spokenRecapScript
                            container.sensoryDispatcher.dispatch(.quillStroke)
                            container.router.showToast("开团提要已复制到剪贴板", tone: .emeraldSuccess)
                        }
                    }
                    ArcaneButton("关闭", variant: .ghostOutline, compact: true) {
                        container.router.dismissSheet()
                    }
                }
            }

            if let snapshot {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        ArcaneCard(showContourBackdrop: true, contourSeed: 991, showCandleGlow: true) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("《\(snapshot.campaignTitle)》")
                                    .font(ArcaneTypography.pageTitle)
                                    .foregroundStyle(theme.primaryText)
                                Text(snapshot.currentInGameDateLabel)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.brassBrightHighlight)
                                Text(snapshot.partyStatusSummary)
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.emeraldSuccess)
                            }
                        }

                        if let headline = snapshot.latestSessionHeadline {
                            ArcaneCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    ArcaneSectionHeader("上回正章 · \(headline)")
                                    Text(snapshot.latestSessionSummary.isEmpty ? "暂无公开战报。" : snapshot.latestSessionSummary)
                                        .font(ArcaneTypography.bodyNarrative)
                                        .foregroundStyle(theme.primaryText)
                                        .lineSpacing(4)
                                    if !snapshot.unresolvedCliffhanger.isEmpty {
                                        ArcaneDivider()
                                        Text("悬念定格：\(snapshot.unresolvedCliffhanger)")
                                            .font(ArcaneTypography.bodyNarrative.weight(.semibold))
                                            .foregroundStyle(theme.candleAccent)
                                    }
                                }
                            }
                        }

                        if !snapshot.urgentQuestTitles.isEmpty {
                            ArcaneCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    ArcaneSectionHeader("当前进行中首要目标")
                                    ForEach(snapshot.urgentQuestTitles, id: \.self) { line in
                                        Text(line)
                                            .font(ArcaneTypography.captionNote)
                                            .foregroundStyle(theme.primaryText)
                                    }
                                }
                            }
                        }

                        if !snapshot.recentChronicleEvents.isEmpty {
                            ArcaneCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    ArcaneSectionHeader("近期公开编年大事")
                                    ForEach(snapshot.recentChronicleEvents) { ev in
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("\(ev.inGameDateLabel) · \(ev.title)")
                                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                                .foregroundStyle(theme.brassBrightHighlight)
                                            Text(ev.summary)
                                                .font(.system(size: 12))
                                                .foregroundStyle(theme.secondaryText)
                                        }
                                        .padding(8)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(theme.inputSlotBackground)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                }
                            }
                        }

                        ArcaneButton("导出前情回顾羊皮纸长图", systemImage: "photo.on.rectangle", variant: .brassPrimary, fullWidth: true) {
                            container.router.presentSheet(.wikiParchmentExport(.lastTimeRecap(campaignId: campaignId)))
                        }
                    }
                    .padding(ArcaneMetrics.spacingM)
                    .padding(.bottom, 40)
                }
            } else {
                ProgressView().padding()
                Spacer()
            }
        }
        .arcaneBackdrop(starSeed: 887, showStarMap: true)
        .task {
            loadSnapshot()
        }
    }

    private func loadSnapshot() {
        guard let campaign = try? container.campaignRepository.fetchCampaign(id: campaignId) else { return }
        let sessions = (try? container.sessionRepository.fetchSessions(campaignId: campaignId)) ?? []
        let events = (try? container.chronicleRepository.fetchEvents(campaignId: campaignId)) ?? []
        let quests = (try? container.questRepository.fetchQuests(campaignId: campaignId)) ?? []
        let chars = (try? container.characterRepository.fetchCharacters(campaignId: campaignId)) ?? []
        self.snapshot = ChronicleAutoExtractEngine.buildLastTimeRecap(
            campaign: campaign,
            sessions: sessions,
            chronicleEvents: events,
            quests: quests,
            characters: chars
        )
    }
}
