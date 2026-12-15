//
//  SessionRollAndTimelineDrawer.swift
//  LoomTable
//
//  【职责说明】：构建开团台「本场统一时间轴与骰录速查」领域聚合器与视图组件，将实录笔记、切幕打点、本场掷骰（含大成功/大失败高亮与快速重投）与战斗遭遇融合为单列信息流。
//  【设计模式】：聚合投影器 (Feed Builder) + 纯渲染子视图。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

// MARK: - 1. 统一时间轴聚合模型与构建器

/// 【职责说明】：标识统一时间轴单条事件来源。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum SessionUnifiedFeedKind: String, CaseIterable, Sendable, Identifiable {
    case all
    case note
    case diceRoll
    case encounter

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .all: return "全部动态"
        case .note: return "实录笔记"
        case .diceRoll: return "本场掷骰"
        case .encounter: return "战斗遭遇"
        }
    }
}

/// 【职责说明】：统一时间轴单条展示条目。
/// 【设计模式】：不可变 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionUnifiedFeedItem: Identifiable, Sendable, Equatable {
    public let id: String
    public let timestamp: Date
    public let kind: SessionUnifiedFeedKind
    public let clockLabel: String
    public let badgeTitle: String
    public let title: String
    public let bodyText: String
    public let accentHex: String
    public let isGMSecret: Bool
    public let rerollExpression: String?

    public init(
        id: String,
        timestamp: Date,
        kind: SessionUnifiedFeedKind,
        clockLabel: String,
        badgeTitle: String,
        title: String,
        bodyText: String,
        accentHex: String,
        isGMSecret: Bool = false,
        rerollExpression: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.kind = kind
        self.clockLabel = clockLabel
        self.badgeTitle = badgeTitle
        self.title = title
        self.bodyText = bodyText
        self.accentHex = accentHex
        self.isGMSecret = isGMSecret
        self.rerollExpression = rerollExpression
    }
}

/// 【职责说明】：将 Session 时间线笔记、本场掷骰记录与关联战斗遭遇归并排序的无状态构建器。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionUnifiedTimelineBuilder {

    /// 【业务意图】：构建按时间倒序排列的统一活动流，支持按来源类型及是否显示 GM 私记进行过滤。
    public static func buildFeed(
        session: SessionLog,
        diceRolls: [DiceRoll],
        encounters: [CombatEncounter],
        filter: SessionUnifiedFeedKind = .all,
        includeGMSecrets: Bool = true
    ) -> [SessionUnifiedFeedItem] {
        var items: [SessionUnifiedFeedItem] = []

        let anchorStart = session.runtimeProfile.startedAt ?? session.playedAt.addingTimeInterval(-3600)
        let anchorEnd = session.runtimeProfile.endedAt ?? Date.distantFuture

        if filter == .all || filter == .note {
            for note in session.runtimeProfile.timelineNotes {
                if !includeGMSecrets && note.isGMSecret { continue }
                let hex = note.isGMSecret ? "#B54434" : "#C89B54"
                items.append(SessionUnifiedFeedItem(
                    id: "note-\(note.id.uuidString)",
                    timestamp: note.createdAt,
                    kind: .note,
                    clockLabel: note.formattedOffsetClock,
                    badgeTitle: note.category.displayName,
                    title: note.sceneTitle.isEmpty ? note.category.displayName : "[\(note.sceneTitle)] \(note.category.displayName)",
                    bodyText: note.content,
                    accentHex: hex,
                    isGMSecret: note.isGMSecret
                ))
            }
        }

        if filter == .all || filter == .diceRoll {
            let matchingRolls = diceRolls.filter { roll in
                if roll.sessionId == session.id { return true }
                return roll.campaignId == session.campaignId &&
                    roll.rolledAt >= anchorStart &&
                    roll.rolledAt <= anchorEnd
            }
            for roll in matchingRolls {
                if !includeGMSecrets && roll.isPrivateToGM { continue }
                let offsetSecs = max(0, Int(roll.rolledAt.timeIntervalSince(anchorStart)))
                let clock = "+" + SessionTimingAndSceneEngine.formattedClock(seconds: offsetSecs)
                let badge: String
                let hex: String
                if roll.isCriticalSuccess {
                    badge = "大成功 · \(roll.totalResult)"
                    hex = "#56B497"
                } else if roll.isCriticalFailure {
                    badge = "大失败 · \(roll.totalResult)"
                    hex = "#D95F4D"
                } else {
                    badge = "总计 \(roll.totalResult)"
                    hex = "#E5C17B"
                }
                let faces = roll.outcomes.map { "\($0.faceValue)" }.joined(separator: ", ")
                let titleText = "\(roll.rollerName) · \(roll.label.isEmpty ? roll.expression : roll.label)"
                let detail = "骰式 \(roll.expression)  [\(faces)]" + (roll.modifier == 0 ? "" : " (修正 \(roll.modifier >= 0 ? "+\(roll.modifier)" : "\(roll.modifier)"))")
                items.append(SessionUnifiedFeedItem(
                    id: "roll-\(roll.id.uuidString)",
                    timestamp: roll.rolledAt,
                    kind: .diceRoll,
                    clockLabel: clock,
                    badgeTitle: badge,
                    title: titleText,
                    bodyText: detail,
                    accentHex: hex,
                    isGMSecret: roll.isPrivateToGM,
                    rerollExpression: roll.expression
                ))
            }
        }

        if filter == .all || filter == .encounter {
            let matchingEncounters = encounters.filter { enc in
                enc.sessionId == session.id ||
                    session.runtimeProfile.linkedEncounterIds.contains(enc.id) ||
                    (enc.campaignId == session.campaignId && enc.updatedAt >= anchorStart && enc.updatedAt <= anchorEnd)
            }
            for enc in matchingEncounters {
                let state = CombatStateFactory.state(for: enc.phase)
                let offsetSecs = max(0, Int(enc.updatedAt.timeIntervalSince(anchorStart)))
                let clock = "+" + SessionTimingAndSceneEngine.formattedClock(seconds: offsetSecs)
                items.append(SessionUnifiedFeedItem(
                    id: "enc-\(enc.id.uuidString)",
                    timestamp: enc.updatedAt,
                    kind: .encounter,
                    clockLabel: clock,
                    badgeTitle: "第 \(enc.currentRound) 轮 · \(state.badgeTitle)",
                    title: enc.title,
                    bodyText: "参战单位 \(enc.combatants.count) 名" + (enc.environmentNotes.isEmpty ? "" : " · \(enc.environmentNotes)"),
                    accentHex: enc.phase == .turnActive ? "#DF7435" : "#5B6EE1"
                ))
            }
        }

        return items.sorted { lhs, rhs in
            if lhs.timestamp != rhs.timestamp { return lhs.timestamp > rhs.timestamp }
            return lhs.id > rhs.id
        }
    }
}

// MARK: - 2. 统一时间轴子视图

/// 【职责说明】：在开团台「实录」分栏下方提供的统一动态流组件（可按笔记/掷骰/战斗筛选并支持一键重投）。
/// 【设计模式】：纯展示视图组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionUnifiedFeedSection: View {
    @Environment(\.arcaneTheme) private var theme
    public let session: SessionLog
    public let diceRolls: [DiceRoll]
    public let encounters: [CombatEncounter]
    public let includeSecrets: Bool
    public let onRerollExpression: (String, String) -> Void

    @State private var selectedFilter: SessionUnifiedFeedKind = .all

    public init(
        session: SessionLog,
        diceRolls: [DiceRoll],
        encounters: [CombatEncounter],
        includeSecrets: Bool,
        onRerollExpression: @escaping (String, String) -> Void
    ) {
        self.session = session
        self.diceRolls = diceRolls
        self.encounters = encounters
        self.includeSecrets = includeSecrets
        self.onRerollExpression = onRerollExpression
    }

    public var body: some View {
        let feed = SessionUnifiedTimelineBuilder.buildFeed(
            session: session,
            diceRolls: diceRolls,
            encounters: encounters,
            filter: selectedFilter,
            includeGMSecrets: includeSecrets
        )

        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("本场统一动态时间轴", subtitle: "汇聚笔记、掷骰与战斗遭遇")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(SessionUnifiedFeedKind.allCases) { kind in
                            Button {
                                selectedFilter = kind
                            } label: {
                                ArcaneChipTag(
                                    kind.displayName,
                                    tintColor: selectedFilter == kind ? theme.brassBrightHighlight : theme.mutedText
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if feed.isEmpty {
                    Text("当前筛选下暂无本场动态。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(feed.prefix(20)) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(item.clockLabel)
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.brassBrightHighlight)
                                ArcaneChipTag(item.badgeTitle, tintColor: Color(hex: item.accentHex))
                                Spacer()
                                if let expr = item.rerollExpression {
                                    Button {
                                        onRerollExpression(expr, item.title)
                                    } label: {
                                        Label("重投", systemImage: "arrow.clockwise")
                                            .font(ArcaneTypography.microRune)
                                            .foregroundStyle(theme.brassBrightHighlight)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            Text(item.title)
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.primaryText)
                            Text(item.bodyText)
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.secondaryText)
                        }
                        .padding(9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.inputSlotBackground.opacity(0.78))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
    }
}
