//
//  GMPrepStudioView.swift
//  LoomTable
//
//  【职责说明】：呈现「GM 备团工坊」视图，集合自动备团清单（一键插入团务议程）、原创剧情钩子随机器（挂钩真实 NPC/地点/派系）与目标团务议程绑定。
//  【设计模式】：MVVM View。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：GM 备团工坊视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct GMPrepStudioView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: GMPrepStudioViewModel
    private let container: AppContainer

    public init(campaignId: UUID, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: GMPrepStudioViewModel(campaignId: campaignId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: "GM 备团工坊",
                subtitle: viewModel.campaign?.title ?? "GM PREP STUDIO",
                onBack: { container.router.popCampaignPath() }
            ) {
                ArcaneButton("前情回顾", systemImage: "text.bubble", variant: .parchmentSecondary, compact: true) {
                    container.router.presentSheet(.lastTimeRecap(campaignId: viewModel.campaignId))
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    targetSessionPickerCard
                    checklistSectionCard
                    hookGeneratorSectionCard
                }
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.top, ArcaneMetrics.spacingM)
                .padding(.bottom, 120)
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 907, showStarMap: true)
    }

    private var targetSessionPickerCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                ArcaneSectionHeader("议程写入目标幕次", subtitle: "选择要追加备团要点的团务日志（无则自动新建筹划幕）")
                if viewModel.sessions.isEmpty {
                    Text("当前无团务日志，点击嵌入将自动为你创建「第 1 幕备团议程」。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(viewModel.sessions) { s in
                                ArcaneChipTag(s.formattedHeadline, isSelected: viewModel.selectedAgendaSessionId == s.id) {
                                    viewModel.selectedAgendaSessionId = s.id
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var checklistSectionCard: some View {
        ArcaneCard(showContourBackdrop: true, contourSeed: 419, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("智能备团清单", subtitle: "基于进行中任务、未收悬念与临近节庆实时推导") {
                    ArcaneButton("打包入议程", systemImage: "text.badge.plus", variant: .brassPrimary, compact: true) {
                        viewModel.insertChecklistToSession()
                    }
                    .accessibilityIdentifier("gmPrep.insertChecklistButton")
                }

                if viewModel.checklist.isEmpty {
                    Text("当前战役暂无高危待办项，世界局势平静。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(viewModel.checklist) { item in
                        Button {
                            viewModel.toggleChecklistItem(item.id)
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(item.isChecked ? theme.emeraldSuccess : Color(hex: item.priority.colorHex))
                                    .font(.system(size: 16))
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        ArcaneChipTag(item.priority.displayName, tintColor: Color(hex: item.priority.colorHex))
                                        Text(item.title)
                                            .font(ArcaneTypography.captionNote.weight(.semibold))
                                            .strikethrough(item.isChecked)
                                            .foregroundStyle(item.isChecked ? theme.mutedText : theme.primaryText)
                                    }
                                    Text(item.rationale)
                                        .font(.system(size: 11))
                                        .foregroundStyle(theme.secondaryText)
                                    Text("建议：\(item.suggestedAction)")
                                        .font(.system(size: 11))
                                        .foregroundStyle(theme.brassPrimary)
                                }
                                Spacer()
                            }
                            .padding(10)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var hookGeneratorSectionCard: some View {
        ArcaneCard(showCandleGlow: true, padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("原创剧情钩子随机器", subtitle: "自动挂钩本战役真实 NPC、地点与派系") {
                    ArcaneButton("摇出新钩子", systemImage: "die.face.5.fill", variant: .brassPrimary, compact: true) {
                        viewModel.rollNewHook()
                    }
                    .accessibilityIdentifier("gmPrep.rollHookButton")
                }

                if viewModel.generatedHooks.isEmpty {
                    Text("点击右上角「摇出新钩子」，即刻结合《\(viewModel.campaign?.title ?? "当前战役")》既有势力与地点生成即用剧本。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                } else {
                    ForEach(viewModel.generatedHooks) { hook in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(hook.title)
                                .font(ArcaneTypography.cardTitle)
                                .foregroundStyle(theme.brassBrightHighlight)
                            WikiRichLinkedTextView(
                                text: hook.formattedSummaryWithLinks,
                                refs: viewModel.allRefs,
                                onTapResolvedLink: { ref in
                                    container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                                }
                            )
                            HStack(spacing: 8) {
                                ArcaneButton("转为任务草案", systemImage: "scroll", variant: .parchmentSecondary, compact: true) {
                                    viewModel.convertHookToQuest(hook)
                                }
                                ArcaneButton("写入团务议程", systemImage: "text.badge.plus", variant: .ghostOutline, compact: true) {
                                    viewModel.insertHookToSession(hook)
                                }
                            }
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
    }
}
