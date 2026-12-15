//
//  SessionAttendanceAndAgendaEngine.swift
//  LoomTable
//
//  【职责说明】：管理 Session PC/NPC 出席点名（缺席自动生成悬念钩子）及消费 GM 备团工坊清单与历史议程文本的幂等导入。
//  【设计模式】：无状态领域服务。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import Foundation

/// 【职责说明】：出席登记与开团议程处理引擎。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionAttendanceAndAgendaEngine {

    // MARK: - 1. 出席追踪与缺席悬念自动生成

    /// 【业务意图】：将战役下的全部在席 PC 与关键 NPC 同步至 `runtimeProfile.attendanceRecords`，保留已有打卡记录。
    public static func syncRoster(
        for session: SessionLog,
        characters: [Character],
        npcs: [NPC]
    ) -> SessionLog {
        var updated = session
        var existingByKey: [String: SessionAttendanceRecord] = [:]
        for record in updated.runtimeProfile.attendanceRecords {
            existingByKey["\(record.kind.rawValue)-\(record.entityId.uuidString)"] = record
        }

        var merged: [SessionAttendanceRecord] = []
        for char in characters {
            let key = "\(AttendanceParticipantKind.playerCharacter.rawValue)-\(char.id.uuidString)"
            if var prev = existingByKey[key] {
                prev.displayName = char.name
                prev.playerName = char.playerName
                merged.append(prev)
            } else {
                let isInParticipants = session.participatingCharacterIds.isEmpty ||
                    session.participatingCharacterIds.contains(char.id)
                let defaultStatus: AttendanceStatus = isInParticipants ? .present : .absent
                let hook = defaultStatus == .absent
                    ? SessionRuntimeTemplateCatalog.makeAbsenceSuspenseHook(
                        characterName: char.name,
                        sceneTitle: session.runtimeProfile.activeScene?.title
                    )
                    : ""
                merged.append(SessionAttendanceRecord(
                    entityId: char.id,
                    kind: .playerCharacter,
                    displayName: char.name,
                    playerName: char.playerName,
                    status: defaultStatus,
                    absenceSuspenseHook: hook
                ))
            }
        }

        // 保留已登记的 NPC，或从 NPC 名录补充（默认先保持既有或最多同步前 4 名重要 NPC 避免拥挤）
        let existingNPCIds = Set(updated.runtimeProfile.attendanceRecords.filter { $0.kind == .npc }.map(\.entityId))
        for npc in npcs where existingNPCIds.contains(npc.id) {
            let key = "\(AttendanceParticipantKind.npc.rawValue)-\(npc.id.uuidString)"
            if var prev = existingByKey[key] {
                prev.displayName = npc.name
                merged.append(prev)
            }
        }

        updated.runtimeProfile.attendanceRecords = merged
        updated.participatingCharacterIds = merged
            .filter { $0.kind == .playerCharacter && $0.status.countsAsActiveAtTable }
            .map(\.entityId)
        return updated
    }

    /// 【业务意图】：更新某位 PC 或 NPC 的出席状态；当 PC 切为 `.absent` 时自动生成缺席悬念钩子并记录；回正出席时清理对应悬念。
    public static func updateAttendance(
        in session: SessionLog,
        entityId: UUID,
        kind: AttendanceParticipantKind,
        displayName: String,
        playerName: String = "",
        status: AttendanceStatus,
        at now: Date = Date()
    ) -> SessionLog {
        var updated = session
        let sceneTitle = updated.runtimeProfile.activeScene?.title

        if let idx = updated.runtimeProfile.attendanceRecords.firstIndex(where: { $0.entityId == entityId && $0.kind == kind }) {
            let previousHook = updated.runtimeProfile.attendanceRecords[idx].absenceSuspenseHook
            updated.runtimeProfile.attendanceRecords[idx].status = status
            updated.runtimeProfile.attendanceRecords[idx].updatedAt = now

            if kind == .playerCharacter && status == .absent {
                let hook = previousHook.isEmpty
                    ? SessionRuntimeTemplateCatalog.makeAbsenceSuspenseHook(characterName: displayName, sceneTitle: sceneTitle)
                    : previousHook
                updated.runtimeProfile.attendanceRecords[idx].absenceSuspenseHook = hook
                if !updated.runtimeProfile.absenceSuspenseHooks.contains(hook) {
                    updated.runtimeProfile.absenceSuspenseHooks.append(hook)
                }
            } else if status.countsAsActiveAtTable && !previousHook.isEmpty {
                updated.runtimeProfile.attendanceRecords[idx].absenceSuspenseHook = ""
                updated.runtimeProfile.absenceSuspenseHooks.removeAll { $0 == previousHook }
            }
        } else {
            let hook = (kind == .playerCharacter && status == .absent)
                ? SessionRuntimeTemplateCatalog.makeAbsenceSuspenseHook(characterName: displayName, sceneTitle: sceneTitle)
                : ""
            let record = SessionAttendanceRecord(
                entityId: entityId,
                kind: kind,
                displayName: displayName,
                playerName: playerName,
                status: status,
                absenceSuspenseHook: hook,
                updatedAt: now
            )
            updated.runtimeProfile.attendanceRecords.append(record)
            if !hook.isEmpty && !updated.runtimeProfile.absenceSuspenseHooks.contains(hook) {
                updated.runtimeProfile.absenceSuspenseHooks.append(hook)
            }
        }

        updated.participatingCharacterIds = updated.runtimeProfile.attendanceRecords
            .filter { $0.kind == .playerCharacter && $0.status.countsAsActiveAtTable }
            .map(\.entityId)
        updated.updatedAt = now
        return updated
    }

    // MARK: - 2. 消费 GM 备团工坊与团务议程

    /// 【业务意图】：直接调用 Step 4 `GMPrepChecklistGenerator` 并解析 `session.chronicleNotes` 中的 `[议程 · ...]` 条目，幂等注入 `runtimeProfile.agendaItems`。
    public static func importGMPrepChecklist(
        into session: SessionLog,
        campaign: Campaign,
        quests: [Quest],
        npcs: [NPC],
        factions: [Faction],
        allSessions: [SessionLog],
        encounters: [CombatEncounter],
        at now: Date = Date()
    ) -> (updatedSession: SessionLog, importedCount: Int) {
        var updated = session
        var existingTitles = Set(updated.runtimeProfile.agendaItems.map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) })
        var addedCount = 0

        let checklist = GMPrepChecklistGenerator.generateChecklist(
            campaign: campaign,
            quests: quests,
            npcs: npcs,
            factions: factions,
            sessions: allSessions,
            encounters: encounters
        )

        for item in checklist {
            let cleanTitle = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanTitle.isEmpty, !existingTitles.contains(cleanTitle) else { continue }
            existingTitles.insert(cleanTitle)
            updated.runtimeProfile.agendaItems.append(
                SessionAgendaItem(
                    title: cleanTitle,
                    categoryLabel: item.category.displayName,
                    priorityScore: item.priority.rawValue,
                    detail: "\(item.rationale) \(item.suggestedAction)".trimmingCharacters(in: .whitespaces),
                    linkedEntityId: item.linkedEntityId,
                    linkedWikiKindRaw: item.linkedWikiKind?.rawValue
                )
            )
            addedCount += 1
        }

        // 同时消费经由 `SessionAgendaInsertionService` 插入到 chronicleNotes 的 `[议程 · ...]` 行
        let lines = updated.chronicleNotes.components(separatedBy: .newlines)
        for line in lines where line.contains("[议程 ·") {
            let cleaned = line
                .replacingOccurrences(of: "• ", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty, !existingTitles.contains(cleaned) else { continue }
            existingTitles.insert(cleaned)
            updated.runtimeProfile.agendaItems.append(
                SessionAgendaItem(
                    title: cleaned,
                    categoryLabel: "备团摘录",
                    priorityScore: 2,
                    detail: "由 GM 备团工坊或 Wiki 条目写入本幕议程"
                )
            )
            addedCount += 1
        }

        if addedCount > 0 {
            updated.updatedAt = now
        }
        return (updated, addedCount)
    }

    /// 【业务意图】：切换某项议程的完成态并记录完成时间戳。
    public static func toggleAgendaItem(id: UUID, in session: SessionLog, at now: Date = Date()) -> SessionLog {
        var updated = session
        guard let idx = updated.runtimeProfile.agendaItems.firstIndex(where: { $0.id == id }) else {
            return session
        }
        updated.runtimeProfile.agendaItems[idx].isCompleted.toggle()
        updated.runtimeProfile.agendaItems[idx].completedAt = updated.runtimeProfile.agendaItems[idx].isCompleted ? now : nil
        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：新增自定义议程项。
    public static func addAgendaItem(
        title: String,
        detail: String = "",
        categoryLabel: String = "桌台议程",
        priorityScore: Int = 2,
        to session: SessionLog,
        at now: Date = Date()
    ) -> SessionLog {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return session }
        var updated = session
        updated.runtimeProfile.agendaItems.append(
            SessionAgendaItem(
                title: trimmed,
                categoryLabel: categoryLabel,
                priorityScore: priorityScore,
                detail: detail.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        )
        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：移除议程项。
    public static func removeAgendaItem(id: UUID, from session: SessionLog, at now: Date = Date()) -> SessionLog {
        var updated = session
        updated.runtimeProfile.agendaItems.removeAll { $0.id == id }
        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：向 Session 实时时间线追加一条笔记（自动填充相对开团耗时和当前场景）。
    public static func appendTimelineNote(
        content: String,
        category: SessionNoteCategory,
        isGMSecret: Bool,
        to session: SessionLog,
        at now: Date = Date()
    ) -> SessionLog {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return session }
        var updated = session
        let offset = SessionTimingAndSceneEngine.elapsedSeconds(for: updated, at: now)
        let activeScene = updated.runtimeProfile.activeScene
        let note = SessionTimelineNote(
            createdAt: now,
            elapsedOffsetSeconds: offset,
            sceneId: activeScene?.id,
            sceneTitle: activeScene?.title ?? "",
            category: category,
            content: trimmed,
            isGMSecret: isGMSecret || category == .gmSecret
        )
        updated.runtimeProfile.timelineNotes.append(note)
        updated.updatedAt = now
        return updated
    }
}
