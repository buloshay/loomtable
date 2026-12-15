//
//  CampaignEditorSheet.swift
//  LoomTable
//
//  【职责说明】：提供创建与编辑战役的自定义羊皮纸表单弹窗。
//  【设计模式】：纯粹渲染视图 (Pure View) + 策略预览。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI

/// 【职责说明】：战役创建/编辑 Sheet 视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CampaignEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: CampaignEditorViewModel
    private let container: AppContainer

    public init(container: AppContainer, editing campaign: Campaign? = nil) {
        self.container = container
        self._viewModel = State(initialValue: CampaignEditorViewModel(container: container, editing: campaign))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.isEditing ? "修订战役星图" : "铸造新战役",
                subtitle: "CAMPAIGN CODEX"
            ) {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
                .accessibilityIdentifier("campaignEditor.cancelButton")
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 14) {
                            ArcaneSectionHeader("基础卷首")
                            ArcaneTextField(
                                label: "战役名称（必填）",
                                placeholder: "例如：北境碎星编年史",
                                text: $viewModel.title,
                                systemImage: "book.closed",
                                errorMessage: viewModel.titleError,
                                inputIdentifier: "campaignEditor.titleField"
                            )

                            ArcaneTextField(
                                label: "副标题 / 一句话钩子",
                                placeholder: "简述核心悬念或冒险基调",
                                text: $viewModel.subtitle,
                                systemImage: "sparkles",
                                inputIdentifier: "campaignEditor.subtitleField"
                            )

                            ArcaneTextEditor(
                                label: "世界观梗概",
                                placeholder: "写下地理局势、核心冲突与开团契约...",
                                text: $viewModel.synopsis,
                                minHeight: 96,
                                inputIdentifier: "campaignEditor.synopsisEditor"
                            )
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 14) {
                            ArcaneSectionHeader("规则流派与桌台席位")

                            Text("你在本战役中的身份")
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.secondaryText)
                            ArcaneSegmentedControl(options: TableRole.allCases, selection: $viewModel.userRole) {
                                $0.displayName
                            }

                            Text("规则流派策略")
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.secondaryText)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(RulesetKind.allCases) { kind in
                                    let selected = viewModel.rulesetKind == kind
                                    Button {
                                        viewModel.rulesetKind = kind
                                    } label: {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(kind.shortBadge)
                                                .font(ArcaneTypography.captionNote.weight(.bold))
                                                .foregroundStyle(selected ? theme.textOnBrassButton : theme.primaryText)
                                            Text(kind.displayName)
                                                .font(ArcaneTypography.microRune)
                                                .foregroundStyle(selected ? theme.textOnBrassButton.opacity(0.85) : theme.mutedText)
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(10)
                                        .background(selected ? theme.brassPrimary : theme.inputSlotBackground)
                                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                .stroke(selected ? theme.brassBrightHighlight : theme.brassBorderStroke.opacity(0.35), lineWidth: 1)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            if viewModel.rulesetKind == .custom {
                                ArcaneTextField(
                                    label: "自定义规则系统名称（必填）",
                                    placeholder: "例如：自研双骰蒸汽朋克规则 v2",
                                    text: $viewModel.customRulesetName,
                                    systemImage: "wrench.and.screwdriver",
                                    errorMessage: viewModel.customRulesetError,
                                    inputIdentifier: "campaignEditor.customRulesetField"
                                )
                            }

                            // 策略默认属性预览条
                            VStack(alignment: .leading, spacing: 6) {
                                Text("规则策略属性维度预览：\(viewModel.selectedStrategyPreview.defenseTerm) / \(viewModel.selectedStrategyPreview.willpowerTerm)")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.brassPrimary)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        ForEach(viewModel.selectedStrategyPreview.defaultAttributes()) { attr in
                                            ArcaneChipTag("\(attr.label) \(attr.key)")
                                        }
                                    }
                                }
                            }
                            .padding(10)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 14) {
                            ArcaneSectionHeader("纹章、点缀色与纪元")

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(ArcaneEmblem.allCases) { item in
                                        let selected = viewModel.emblem == item
                                        Button {
                                            viewModel.emblem = item
                                        } label: {
                                            VStack(spacing: 4) {
                                                ArcaneSigilCanvas(
                                                    emblem: item,
                                                    accentColor: selected ? Color(hex: viewModel.accentHex) : theme.secondaryText
                                                )
                                                .frame(width: 40, height: 40)
                                                Text(item.displayName)
                                                    .font(.system(size: 10, weight: .medium))
                                                    .foregroundStyle(selected ? theme.brassBrightHighlight : theme.mutedText)
                                            }
                                            .padding(6)
                                            .background(selected ? theme.brassPrimary.opacity(0.16) : .clear)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                            .overlay {
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .stroke(selected ? theme.brassBrightHighlight : .clear, lineWidth: 1.2)
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            HStack(spacing: 10) {
                                ForEach(ArcaneColorPalette.selectableAccentHexes, id: \.hex) { pair in
                                    let selected = viewModel.accentHex == pair.hex
                                    Button {
                                        viewModel.accentHex = pair.hex
                                    } label: {
                                        Circle()
                                            .fill(Color(hex: pair.hex))
                                            .frame(width: 28, height: 28)
                                            .overlay {
                                                if selected {
                                                    Circle().stroke(theme.primaryText, lineWidth: 2.2).padding(-3)
                                                }
                                            }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            ArcaneTextField(
                                label: "世界纪元",
                                placeholder: "如：星钟历 418 年",
                                text: $viewModel.worldEra,
                                systemImage: "calendar"
                            )
                            ArcaneTextField(
                                label: "当前游戏内日期",
                                placeholder: "如：霜降月 14 日 · 朔潮夜",
                                text: $viewModel.currentInGameDate,
                                systemImage: "moon.stars"
                            )
                            ArcaneTextField(
                                label: "开团节律",
                                placeholder: "如：每周五晚 20:00",
                                text: $viewModel.sessionCadence,
                                systemImage: "clock"
                            )
                            ArcaneTextField(
                                label: "风格标签（逗号分隔）",
                                placeholder: "如：海港悬疑，低魔，调查",
                                text: $viewModel.tagsInput,
                                systemImage: "tag"
                            )
                            ArcaneTextEditor(
                                label: "房规与桌台安全备注",
                                placeholder: "记录自订规则与边界约定...",
                                text: $viewModel.houseRulesNotes,
                                minHeight: 74
                            )
                        }
                    }
                }
                .padding(ArcaneMetrics.spacingM)
                .padding(.bottom, 16)
            }

            VStack(spacing: 0) {
                ArcaneDivider()
                ArcaneButton(
                    viewModel.isEditing ? "保存战役修订" : "落印立卷",
                    systemImage: "checkmark.seal.fill",
                    variant: .brassPrimary,
                    fullWidth: true
                ) {
                    viewModel.save()
                }
                .accessibilityIdentifier("campaignEditor.saveButton")
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.vertical, 10)
            }
            .background(theme.navigationBarBackground.opacity(0.95))
        }
        .arcaneBackdrop(starSeed: 55, showStarMap: true)
    }
}
