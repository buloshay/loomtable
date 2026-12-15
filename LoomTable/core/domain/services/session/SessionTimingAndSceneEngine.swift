//
//  SessionTimingAndSceneEngine.swift
//  LoomTable
//
//  【职责说明】：管理 Session 多段计时（开始/暂停/继续/结束累计）、轻量场景序列切换打点及 Step 6 地图挂钩映射。
//  【设计模式】：无状态领域服务 + 状态模式守卫。
//  【设计原则】：遵循单一职责原则 (SRP) 与纯函数确定性原则（所有时间依赖外部注入 `now`）。
//

import Foundation

/// 【职责说明】：处理 Session 计时、多段暂停累计与场景打点切幕的纯领域引擎。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionTimingAndSceneEngine {

    // MARK: - 1. 运行时状态跃迁与多段计时

    /// 【业务意图】：宣布开团（从筹备中或复盘重开进入进行中），开启首段计时并自动激活首个场景。
    public static func startSession(
        _ session: SessionLog,
        at now: Date = Date()
    ) -> SessionLog {
        let state = SessionRuntimeStateFactory.state(for: session.runtimeProfile.runtimeStatus)
        guard state.canTransition(to: .running) else { return session }

        var updated = session
        if updated.runtimeProfile.startedAt == nil {
            updated.runtimeProfile.startedAt = now
            updated.playedAt = now
        }
        updated.runtimeProfile.endedAt = nil
        updated.runtimeProfile.runtimeStatus = .running
        updated.phase = SessionRuntimeStatus.running.mappedSessionPhase

        // 关闭任何遗留的未闭合分段后再追加新段
        closeOpenTimingSegments(in: &updated.runtimeProfile.timingSegments, at: now)
        updated.runtimeProfile.timingSegments.append(SessionTimingSegment(startedAt: now))

        // 若已有待演场景且当前尚无激活场景，自动切入第一个场景打点
        if updated.runtimeProfile.activeScene == nil, let firstScene = updated.runtimeProfile.scenes.first {
            updated = activateScene(sceneId: firstScene.id, in: updated, at: now, recordTimelineMarker: false)
        } else if let activeId = updated.runtimeProfile.activeScene?.id,
                  let idx = updated.runtimeProfile.scenes.firstIndex(where: { $0.id == activeId }) {
            closeOpenTimingSegments(in: &updated.runtimeProfile.scenes[idx].timingSegments, at: now)
            updated.runtimeProfile.scenes[idx].timingSegments.append(SessionTimingSegment(startedAt: now))
        }

        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：中场暂停（关闭当前正在运行的 Session 分段与当前激活场景分段）。
    public static func pauseSession(
        _ session: SessionLog,
        reason: String = "",
        at now: Date = Date()
    ) -> SessionLog {
        guard session.runtimeProfile.runtimeStatus == .running else { return session }
        var updated = session
        closeOpenTimingSegments(in: &updated.runtimeProfile.timingSegments, at: now, pauseReason: reason)

        if let activeId = updated.runtimeProfile.activeScene?.id,
           let idx = updated.runtimeProfile.scenes.firstIndex(where: { $0.id == activeId }) {
            closeOpenTimingSegments(in: &updated.runtimeProfile.scenes[idx].timingSegments, at: now, pauseReason: reason)
        }

        updated.runtimeProfile.runtimeStatus = .paused
        updated.phase = SessionRuntimeStatus.paused.mappedSessionPhase
        updated.durationMinutes = max(0, elapsedSeconds(for: updated, at: now) / 60)
        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：从暂停恢复运行，开启全新计时分段并恢复当前活跃场景计时。
    public static func resumeSession(
        _ session: SessionLog,
        at now: Date = Date()
    ) -> SessionLog {
        guard session.runtimeProfile.runtimeStatus == .paused ||
              session.runtimeProfile.runtimeStatus == .concluded else {
            return session
        }
        var updated = session
        updated.runtimeProfile.endedAt = nil
        updated.runtimeProfile.runtimeStatus = .running
        updated.phase = SessionRuntimeStatus.running.mappedSessionPhase

        closeOpenTimingSegments(in: &updated.runtimeProfile.timingSegments, at: now)
        updated.runtimeProfile.timingSegments.append(SessionTimingSegment(startedAt: now))

        if let activeId = updated.runtimeProfile.activeScene?.id,
           let idx = updated.runtimeProfile.scenes.firstIndex(where: { $0.id == activeId }) {
            closeOpenTimingSegments(in: &updated.runtimeProfile.scenes[idx].timingSegments, at: now)
            updated.runtimeProfile.scenes[idx].timingSegments.append(SessionTimingSegment(startedAt: now))
        }

        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：结束本场开团（闭合全部进行中计时段并精确写回总分钟数），进入收团复盘状态。
    public static func concludeSession(
        _ session: SessionLog,
        at now: Date = Date()
    ) -> SessionLog {
        let state = SessionRuntimeStateFactory.state(for: session.runtimeProfile.runtimeStatus)
        guard state.canTransition(to: .concluded) else { return session }

        var updated = session
        closeOpenTimingSegments(in: &updated.runtimeProfile.timingSegments, at: now)
        for idx in updated.runtimeProfile.scenes.indices {
            closeOpenTimingSegments(in: &updated.runtimeProfile.scenes[idx].timingSegments, at: now)
            if updated.runtimeProfile.scenes[idx].status == .active {
                updated.runtimeProfile.scenes[idx].status = .completed
            }
        }
        if updated.runtimeProfile.startedAt == nil {
            updated.runtimeProfile.startedAt = updated.playedAt
        }
        updated.runtimeProfile.endedAt = now
        updated.runtimeProfile.runtimeStatus = .concluded
        updated.phase = SessionRuntimeStatus.concluded.mappedSessionPhase

        let totalSecs = elapsedSeconds(for: updated, at: now)
        if totalSecs > 0 {
            updated.durationMinutes = max(1, Int((Double(totalSecs) / 60.0).rounded()))
        }
        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：火漆封卷归档当前团务（进入只读典藏态，并同步 `SessionPhase.sealed`）。
    public static func archiveSession(
        _ session: SessionLog,
        at now: Date = Date()
    ) -> SessionLog {
        let state = SessionRuntimeStateFactory.state(for: session.runtimeProfile.runtimeStatus)
        guard state.canTransition(to: .archived) else { return session }
        var updated = session
        updated.runtimeProfile.runtimeStatus = .archived
        updated.phase = SessionRuntimeStatus.archived.mappedSessionPhase
        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：启封已归档团务回退至收团复盘态以便补录修订。
    public static func unsealToConcluded(
        _ session: SessionLog,
        at now: Date = Date()
    ) -> SessionLog {
        guard session.runtimeProfile.runtimeStatus == .archived else { return session }
        var updated = session
        updated.runtimeProfile.runtimeStatus = .concluded
        updated.phase = SessionRuntimeStatus.concluded.mappedSessionPhase
        updated.updatedAt = now
        return updated
    }

    // MARK: - 2. 精确计时计算

    /// 【业务意图】：精确累加所有已完成分段与当前未闭合分段的秒数总和。
    public static func elapsedSeconds(for session: SessionLog, at now: Date = Date()) -> Int {
        let segments = session.runtimeProfile.timingSegments
        guard !segments.isEmpty else {
            return session.runtimeProfile.runtimeStatus == .archived || session.runtimeProfile.runtimeStatus == .concluded
                ? session.durationMinutes * 60
                : 0
        }
        return segments.reduce(0) { $0 + $1.durationSeconds(asOf: now) }
    }

    /// 计算最近一段未闭合运行分段的起点与该起点之前已累积秒数，用于 SwiftUI `Text(timerInterval:)` 与灵动岛平滑渲染。
    public static func activeTimerAnchor(for session: SessionLog, at now: Date = Date()) -> (anchorDate: Date, accumulatedBeforeAnchor: Int, isPaused: Bool) {
        let segments = session.runtimeProfile.timingSegments
        if session.runtimeProfile.runtimeStatus == .running,
           let openSegment = segments.last(where: { $0.endedAt == nil }) {
            let priorSeconds = segments
                .filter { $0.id != openSegment.id }
                .reduce(0) { $0 + $1.durationSeconds(asOf: now) }
            return (openSegment.startedAt, priorSeconds, false)
        }
        let total = elapsedSeconds(for: session, at: now)
        return (now, total, true)
    }

    /// 格式化秒数为 `HH:MM:SS` 或 `MM:SS`。
    public static func formattedClock(seconds: Int, forceHours: Bool = true) -> String {
        let safe = max(0, seconds)
        let h = safe / 3600
        let m = (safe % 3600) / 60
        let s = safe % 60
        if forceHours || h > 0 {
            return String(format: "%02d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    // MARK: - 3. 轻量场景序列管理与切幕打点

    /// 【业务意图】：向 Session 添加新场景；若当前正处于开团进行中且尚未激活任何场景，可选择立即激活。
    public static func addScene(
        _ scene: SessionSceneEntry,
        to session: SessionLog,
        activateImmediately: Bool = false,
        at now: Date = Date()
    ) -> SessionLog {
        var updated = session
        var normalized = scene
        normalized.orderIndex = updated.runtimeProfile.scenes.count
        updated.runtimeProfile.scenes.append(normalized)
        if activateImmediately {
            updated = switchToScene(sceneId: normalized.id, in: updated, at: now)
        } else {
            updated.updatedAt = now
        }
        return updated
    }

    /// 【业务意图】：更新已有场景内容（保留其历史计时分段）。
    public static func updateScene(_ scene: SessionSceneEntry, in session: SessionLog, at now: Date = Date()) -> SessionLog {
        var updated = session
        guard let idx = updated.runtimeProfile.scenes.firstIndex(where: { $0.id == scene.id }) else {
            return session
        }
        var merged = scene
        merged.timingSegments = updated.runtimeProfile.scenes[idx].timingSegments
        merged.status = updated.runtimeProfile.scenes[idx].status
        merged.orderIndex = updated.runtimeProfile.scenes[idx].orderIndex
        updated.runtimeProfile.scenes[idx] = merged
        if let locId = merged.locationId, !updated.featuredLocationIds.contains(locId) {
            updated.featuredLocationIds.append(locId)
        }
        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：删除场景并重排索引。
    public static func deleteScene(sceneId: UUID, from session: SessionLog, at now: Date = Date()) -> SessionLog {
        var updated = session
        updated.runtimeProfile.scenes.removeAll { $0.id == sceneId }
        for idx in updated.runtimeProfile.scenes.indices {
            updated.runtimeProfile.scenes[idx].orderIndex = idx
        }
        if updated.runtimeProfile.activeSceneId == sceneId {
            updated.runtimeProfile.activeSceneId = updated.runtimeProfile.scenes.first(where: { $0.status == .active })?.id
        }
        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：切换到目标场景，自动闭合原场景计时分段、开启目标场景计时分段，并在时间线自动写入切幕标记。
    public static func switchToScene(
        sceneId: UUID,
        in session: SessionLog,
        at now: Date = Date()
    ) -> SessionLog {
        activateScene(sceneId: sceneId, in: session, at: now, recordTimelineMarker: true)
    }

    private static func activateScene(
        sceneId: UUID,
        in session: SessionLog,
        at now: Date,
        recordTimelineMarker: Bool
    ) -> SessionLog {
        guard session.runtimeProfile.scenes.contains(where: { $0.id == sceneId }) else {
            return session
        }
        var updated = session
        let isSessionRunning = updated.runtimeProfile.runtimeStatus == .running

        for idx in updated.runtimeProfile.scenes.indices {
            if updated.runtimeProfile.scenes[idx].id == sceneId {
                updated.runtimeProfile.scenes[idx].status = .active
                if isSessionRunning {
                    closeOpenTimingSegments(in: &updated.runtimeProfile.scenes[idx].timingSegments, at: now)
                    updated.runtimeProfile.scenes[idx].timingSegments.append(SessionTimingSegment(startedAt: now))
                }
            } else {
                closeOpenTimingSegments(in: &updated.runtimeProfile.scenes[idx].timingSegments, at: now)
                if updated.runtimeProfile.scenes[idx].status == .active {
                    updated.runtimeProfile.scenes[idx].status = .completed
                }
            }
        }

        updated.runtimeProfile.activeSceneId = sceneId

        if let activeScene = updated.runtimeProfile.scenes.first(where: { $0.id == sceneId }) {
            if let locId = activeScene.locationId, !updated.featuredLocationIds.contains(locId) {
                updated.featuredLocationIds.append(locId)
            }
            if recordTimelineMarker {
                let offset = elapsedSeconds(for: updated, at: now)
                let note = SessionTimelineNote(
                    createdAt: now,
                    elapsedOffsetSeconds: offset,
                    sceneId: activeScene.id,
                    sceneTitle: activeScene.title,
                    category: .storyBeat,
                    content: "切入场景「\(activeScene.title)」" + (activeScene.locationName.isEmpty ? "" : "（\(activeScene.locationName)）"),
                    isGMSecret: false
                )
                updated.runtimeProfile.timelineNotes.append(note)
            }
        }

        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：计算单个场景的累计运行秒数。
    public static func sceneElapsedSeconds(for scene: SessionSceneEntry, at now: Date = Date()) -> Int {
        scene.elapsedSeconds(asOf: now)
    }

    /// 【业务意图】：汇总全部场景耗时分布（用于收团台可视化条）。
    public static func sceneBreakdown(
        for session: SessionLog,
        at now: Date = Date()
    ) -> [(scene: SessionSceneEntry, seconds: Int, ratio: Double)] {
        let pairs = session.runtimeProfile.scenes.map { ($0, $0.elapsedSeconds(asOf: now)) }
        let sum = max(1, pairs.reduce(0) { $0 + $1.1 })
        return pairs.map { pair in
            (scene: pair.0, seconds: pair.1, ratio: Double(pair.1) / Double(sum))
        }
    }

    /// 【业务意图】：从 Step 4 `Location` 自动构造 Step 6 `SessionSceneMapHook` 嵌入地图契约。
    public static func makeMapHook(from location: Location) -> SessionSceneMapHook {
        let contract = location.wikiProfile.mapEmbedContract
        return SessionSceneMapHook(
            linkedLocationId: location.id,
            mapLayerKey: location.mapLayerKey,
            theaterBackdropStyle: contract.theaterBackdropStyle,
            gridTypeRaw: contract.preferredGridType,
            gridScaleMeters: contract.scaleMetersPerCell,
            isTheaterMapLinked: location.mapCoordinateX != nil && location.mapCoordinateY != nil
        )
    }

    private static func closeOpenTimingSegments(
        in segments: inout [SessionTimingSegment],
        at now: Date,
        pauseReason: String = ""
    ) {
        for idx in segments.indices where segments[idx].endedAt == nil {
            segments[idx].endedAt = max(segments[idx].startedAt, now)
            if !pauseReason.isEmpty {
                segments[idx].pauseReason = pauseReason
            }
        }
    }
}
