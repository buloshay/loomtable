//
//  CommandHistoryManager.swift
//  LoomTable
//
//  【职责说明】：定义可撤销命令接口（IUndoableCommand）及全局历史栈调度器（CommandHistoryManager）。
//  【设计模式】：命令模式 (Command) + 备忘录快照协作。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与依赖倒置原则 (DIP)。
//

import Foundation
import Observation

/// 【职责说明】：所有可撤销用户操作必须实现的命令契约。
/// 【设计模式】：命令模式 (Command) 抽象命令接口。
/// 【设计原则】：遵循开闭原则 (OCP) 与接口隔离原则 (ISP)。
@MainActor
public protocol IUndoableCommand: AnyObject {
    /// 用于历史记录面板与撤销横幅展示的中文操作摘要
    var actionTitle: String { get }
    /// 命令分类标签
    var categoryLabel: String { get }
    /// 执行操作（支持校验失败抛出异常）
    func execute() throws
    /// 撤销回滚到执行前状态
    func undo() throws
    /// 重做操作（默认再次调用 execute）
    func redo() throws
}

public extension IUndoableCommand {
    func redo() throws {
        try execute()
    }
}

/// 【职责说明】：面向视图展示的历史条目只读摘要。
/// 【设计模式】：不可变值对象 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CommandAuditEntry: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let actionTitle: String
    public let categoryLabel: String
    public let timestamp: Date
}

/// 【职责说明】：全局可撤销命令管理器，维护撤销栈、重做栈与浮动撤销提示条状态。
/// 【设计模式】：命令模式调度器 (Command Invoker) + 观察者事件发布。
/// 【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
@MainActor
@Observable
public final class CommandHistoryManager {
    private var undoStack: [(entry: CommandAuditEntry, command: any IUndoableCommand)] = []
    private var redoStack: [(entry: CommandAuditEntry, command: any IUndoableCommand)] = []
    private let maxDepth: Int
    private let eventBus: any IDomainEventBus

    /// 当前最近一条可撤销的操作提示（供底部 `ArcaneUndoBar` 展示）
    public private(set) var activeUndoBannerTitle: String?
    public private(set) var undoCount: Int = 0
    public private(set) var redoCount: Int = 0
    public private(set) var auditEntries: [CommandAuditEntry] = []

    public init(maxDepth: Int = 30, eventBus: any IDomainEventBus) {
        self.maxDepth = max(5, maxDepth)
        self.eventBus = eventBus
    }

    public var canUndo: Bool { !undoStack.isEmpty }
    public var canRedo: Bool { !redoStack.isEmpty }

    /// 【业务意图】：执行新命令并推入撤销栈，同时清空重做栈并显示可撤销提示。
    /// - Parameter command: 已封装完整参数与依赖的命令对象。
    /// - Throws: 若命令校验或持久化失败则原样向上抛出，不污染历史栈。
    public func perform(_ command: any IUndoableCommand) throws {
        try command.execute()
        let entry = CommandAuditEntry(
            id: UUID(),
            actionTitle: command.actionTitle,
            categoryLabel: command.categoryLabel,
            timestamp: Date()
        )
        undoStack.append((entry, command))
        if undoStack.count > maxDepth {
            undoStack.removeFirst(undoStack.count - maxDepth)
        }
        redoStack.removeAll()
        syncPublishedState(bannerTitle: command.actionTitle)
    }

    /// 【业务意图】：撤销最近一次已执行命令，并将其移入重做栈。
    public func undoLast() throws {
        guard let item = undoStack.popLast() else { return }
        try item.command.undo()
        redoStack.append(item)
        let nextBanner = undoStack.last?.entry.actionTitle
        syncPublishedState(bannerTitle: nil)
        if nextBanner != nil {
            // 仅主动保留撤销后的状态提示，横幅按需自动淡出
        }
        eventBus.publish(.commandUndone(summary: item.entry.actionTitle))
    }

    /// 【业务意图】：重做最近一次被撤销的命令。
    public func redoLast() throws {
        guard let item = redoStack.popLast() else { return }
        try item.command.redo()
        undoStack.append(item)
        syncPublishedState(bannerTitle: item.entry.actionTitle)
        eventBus.publish(.commandRedone(summary: item.entry.actionTitle))
    }

    /// 【业务意图】：手动关闭底部浮动撤销条而不撤销操作。
    public func dismissUndoBanner() {
        activeUndoBannerTitle = nil
    }

    /// 【业务意图】：清空全部历史记录（如测试重置场景）。
    public func clearHistory() {
        undoStack.removeAll()
        redoStack.removeAll()
        syncPublishedState(bannerTitle: nil)
    }

    private func syncPublishedState(bannerTitle: String?) {
        undoCount = undoStack.count
        redoCount = redoStack.count
        auditEntries = undoStack.reversed().map(\.entry)
        activeUndoBannerTitle = bannerTitle
    }
}
