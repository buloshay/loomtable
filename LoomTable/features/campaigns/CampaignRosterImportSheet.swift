//
//  CampaignRosterImportSheet.swift
//  LoomTable
//
//  【职责说明】：允许主持人（GM）或玩家在战役详情页从角色阁批量选择既有常备角色或跨战役角色导入本战役，全流程走可撤销命令。
//  【设计模式】：模态选择器视图 + `AssignCharacterCampaignCommand`。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

/// 【职责说明】：战役角色导入模态表单。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CampaignRosterImportSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let campaignId: UUID

    @State private var campaign: Campaign?
    @State private var candidateCharacters: [Character] = []
    @State private var selectedIds: Set<UUID> = []
    @State private var searchQuery: String = ""

    public init(campaignId: UUID, container: AppContainer) {
        self.campaignId = campaignId
        self.container = container
    }

    private var filteredCandidates: [Character] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return candidateCharacters }
        return candidateCharacters.filter {
            $0.name.lowercased().contains(q)
                || $0.archetypeOrClass.lowercased().contains(q)
                || $0.playerName.lowercased().contains(q)
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: "导入冒险者入席",
                subtitle: campaign.map { "目标战役：《\($0.title)》" } ?? "选择角色阁档案"
            ) {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneTextField(
                        label: "",
                        placeholder: "搜索待导入角色姓名或职阶...",
                        text: $searchQuery,
                        systemImage: "magnifyingglass"
                    )

                    if filteredCandidates.isEmpty {
                        ArcaneEmptyState(
                            title: "暂无可导入角色",
                            message: "所有现有角色均已在当前战役队列中，你也可以直接新建一张新角色卡。",
                            dieKind: .d8
                        )
                    } else {
                        ForEach(filteredCandidates) { char in
                            let selected = selectedIds.contains(char.id)
                            Button {
                                if selected {
                                    selectedIds.remove(char.id)
                                } else {
                                    selectedIds.insert(char.id)
                                }
                                container.sensoryDispatcher.dispatch(.brassLatch)
                            } label: {
                                ArcaneListRow(
                                    emblem: char.portraitSigil,
                                    accentColor: Color(hex: char.accentHex),
                                    title: char.name,
                                    subtitle: "\(char.archetypeOrClass) · Lv.\(char.levelOrTier) · \(char.campaignId == nil ? "通用角色库" : "当前归属他役")"
                                ) {
                                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 20))
                                        .foregroundStyle(selected ? theme.brassBrightHighlight : theme.mutedText)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("campaignRosterImport.row.\(char.name)")
                        }
                    }
                }
                .padding(ArcaneMetrics.spacingM)
            }

            if !candidateCharacters.isEmpty {
                VStack(spacing: 0) {
                    ArcaneDivider()
                    ArcaneButton(
                        selectedIds.isEmpty ? "请选择要导入的角色" : "确认导入 \(selectedIds.count) 名角色",
                        systemImage: "person.badge.plus",
                        variant: .brassPrimary,
                        fullWidth: true
                    ) {
                        performImport()
                    }
                    .disabled(selectedIds.isEmpty)
                    .accessibilityIdentifier("campaignRosterImport.confirmButton")
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.vertical, 10)
                }
                .background(theme.navigationBarBackground.opacity(0.95))
            }
        }
        .arcaneBackdrop(starSeed: 523, showStarMap: true)
        .onAppear {
            loadCandidates()
        }
    }

    private func loadCandidates() {
        campaign = try? container.campaignRepository.fetchCampaign(id: campaignId)
        let all = (try? container.characterRepository.fetchAllCharacters()) ?? []
        candidateCharacters = all.filter { $0.campaignId != campaignId }
    }

    private func performImport() {
        let targets = candidateCharacters.filter { selectedIds.contains($0.id) }
        guard !targets.isEmpty else { return }
        do {
            let cmd = AssignCharacterCampaignCommand(
                characters: targets,
                targetCampaignId: campaignId,
                campaignTitle: campaign?.title,
                repository: container.characterRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
            container.router.showToast("已导入 \(targets.count) 名冒险者至战役", tone: .emeraldSuccess)
            container.router.dismissSheet()
        } catch {
            container.router.showToast("导入角色失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
