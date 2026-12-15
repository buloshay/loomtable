//
//  SharedAtlasGroupStorage.swift
//  LoomTableShared
//
//  【职责说明】：管理主 App、WidgetKit 扩展与 App Intents 共享的 App Group 磁盘目录、SwiftData 容器路径与小组件快照原子存储。
//  【设计模式】：仓储/存储适配器 (Storage Adapter)。
//  【设计原则】：遵循单一职责原则 (SRP) 与工程安全边界（在无签名模拟器与单测环境中自动优雅降级至本地沙盒目录，永不强制解包）。
//

import Foundation

/// 【职责说明】：App Group 标识符与跨进程共享路径解析器。
/// 【设计模式】：静态配置工厂。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SharedAtlasGroupConfig {
    public static let appGroupIdentifier = "group.com.loomtable.atlas.shared"

    /// 【业务意图】：优先返回 App Group 共享目录；若当前处于无签名测试环境或模拟器未授予组容器，自动回退至 Application Support 子目录。
    public static func sharedDirectoryURL(fileManager: FileManager = .default) -> URL {
        if let groupURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            let dir = groupURL.appendingPathComponent("LoomTableAtlas", isDirectory: true)
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
            return dir
        }
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let fallback = appSupport.appendingPathComponent("LoomTableSharedGroup", isDirectory: true)
        try? fileManager.createDirectory(at: fallback, withIntermediateDirectories: true)
        return fallback
    }

    /// 【业务意图】：返回供 `LoomTableSchema` 使用的共享 SwiftData 数据库文件 URL。
    public static func sharedSwiftDataStoreURL(fileManager: FileManager = .default) -> URL {
        sharedDirectoryURL(fileManager: fileManager).appendingPathComponent("LoomTableAtlas.store")
    }

    /// 【业务意图】：返回 App Group 共享 `UserDefaults`，不可用时安全回退 `.standard`。
    public static func sharedUserDefaults() -> UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }
}

/// 【职责说明】：跨进程共享小组件快照、偏好设置与离线掷骰队列的原子读写仓库。
/// 【设计模式】：本地 JSON 快照仓储。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，支持传入隔离目录做单元测试。
public final class SharedWidgetSnapshotStore: Sendable {
    private let baseDirectoryURL: URL

    private var snapshotFileURL: URL {
        baseDirectoryURL.appendingPathComponent("WidgetMatrixSnapshot.json")
    }

    private var pendingRollsFileURL: URL {
        baseDirectoryURL.appendingPathComponent("PendingWidgetDiceRolls.json")
    }

    private var preferencesFileURL: URL {
        baseDirectoryURL.appendingPathComponent("WidgetCompanionPreferences.json")
    }

    public init(baseDirectoryURL: URL? = nil) {
        let dir = baseDirectoryURL ?? SharedAtlasGroupConfig.sharedDirectoryURL()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.baseDirectoryURL = dir
    }

    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    /// 【业务意图】：原子写入完整小组件矩阵快照。
    public func saveSnapshot(_ snapshot: WidgetMatrixSnapshot) {
        guard let data = try? Self.makeEncoder().encode(snapshot) else { return }
        try? data.write(to: snapshotFileURL, options: [.atomic])
    }

    /// 【业务意图】：读取当前最新小组件快照；若尚未生成，安全返回空壳或预览结构。
    public func loadSnapshot() -> WidgetMatrixSnapshot? {
        guard let data = try? Data(contentsOf: snapshotFileURL) else { return nil }
        return try? Self.makeDecoder().decode(WidgetMatrixSnapshot.self, from: data)
    }

    /// 【业务意图】：读取用户对小组件追踪战役/角色的偏好配置。
    public func loadPreferences() -> WidgetCompanionPreferences {
        guard let data = try? Data(contentsOf: preferencesFileURL),
              let decoded = try? Self.makeDecoder().decode(WidgetCompanionPreferences.self, from: data) else {
            return WidgetCompanionPreferences()
        }
        return decoded
    }

    /// 【业务意图】：保存用户的小组件偏好配置。
    public func savePreferences(_ preferences: WidgetCompanionPreferences) {
        guard let data = try? Self.makeEncoder().encode(preferences) else { return }
        try? data.write(to: preferencesFileURL, options: [.atomic])
    }

    /// 【业务意图】：将 Widget 进程内即时掷出的骰子压入待落库队列。
    public func appendPendingDiceRoll(_ roll: PendingWidgetDiceRoll) {
        var current = loadPendingDiceRolls()
        current.append(roll)
        // 控制队列长度上限以防止无限膨胀
        if current.count > 40 {
            current = Array(current.suffix(40))
        }
        guard let data = try? Self.makeEncoder().encode(current) else { return }
        try? data.write(to: pendingRollsFileURL, options: [.atomic])
    }

    /// 【业务意图】：读取全部待落库的桌面骰子记录。
    public func loadPendingDiceRolls() -> [PendingWidgetDiceRoll] {
        guard let data = try? Data(contentsOf: pendingRollsFileURL),
              let decoded = try? Self.makeDecoder().decode([PendingWidgetDiceRoll].self, from: data) else {
            return []
        }
        return decoded
    }

    /// 【业务意图】：在主 App 批量入库后清空待处理队列，并返回之前的内容。
    @discardableResult
    public func drainPendingDiceRolls() -> [PendingWidgetDiceRoll] {
        let pending = loadPendingDiceRolls()
        guard !pending.isEmpty else { return [] }
        if let empty = try? Self.makeEncoder().encode([PendingWidgetDiceRoll]()) {
            try? empty.write(to: pendingRollsFileURL, options: [.atomic])
        }
        return pending
    }
}
