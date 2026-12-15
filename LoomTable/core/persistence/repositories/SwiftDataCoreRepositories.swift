//
//  SwiftDataCoreRepositories.swift
//  LoomTable
//
//  【职责说明】：实现战役、团务日志与角色三大核心实体的 SwiftData 真实仓储。
//  【设计模式】：仓储模式 (Repository) + 适配器。
//  【设计原则】：遵循里氏替换原则 (LSP) 与依赖倒置原则 (DIP)，可与内存仓储无缝互换。
//

import Foundation
import SwiftData

/// 【职责说明】：提供 SwiftData ModelContext 查找 CampaignRecord 辅助工具，确保关联建立一致。
/// 【设计模式】：文件私有辅助。
/// 【设计原则】：遵循单一职责原则 (SRP)，消除重复查找逻辑。
@MainActor
private enum SwiftDataLookupHelper {
    static func fetchCampaignRecord(id: UUID, in context: ModelContext) throws -> CampaignRecord? {
        let descriptor = FetchDescriptor<CampaignRecord>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }
}

/// 【职责说明】：Campaign 实体的 SwiftData 持久化仓储实现。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与里氏替换原则 (LSP)。
@MainActor
public final class SwiftDataCampaignRepository: ICampaignRepository {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func fetchAllCampaigns() throws -> [Campaign] {
        let descriptor = FetchDescriptor<CampaignRecord>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchCampaign(id: UUID) throws -> Campaign? {
        try SwiftDataLookupHelper.fetchCampaignRecord(id: id, in: context)
            .map(AtlasRecordMappers.toDomain)
    }

    public func saveCampaign(_ campaign: Campaign) throws {
        if let existing = try SwiftDataLookupHelper.fetchCampaignRecord(id: campaign.id, in: context) {
            AtlasRecordMappers.apply(campaign, to: existing)
        } else {
            let record = CampaignRecord(id: campaign.id)
            AtlasRecordMappers.apply(campaign, to: record)
            context.insert(record)
        }
        try context.save()
    }

    public func deleteCampaign(id: UUID) throws {
        guard let record = try SwiftDataLookupHelper.fetchCampaignRecord(id: id, in: context) else {
            return
        }
        for charRecord in record.characters ?? [] {
            charRecord.campaignId = nil
            charRecord.campaign = nil
        }
        context.delete(record)
        try context.save()
    }

    public func hasSampleCampaign() throws -> Bool {
        let descriptor = FetchDescriptor<CampaignRecord>(
            predicate: #Predicate { $0.isSample == true }
        )
        return try !context.fetch(descriptor).isEmpty
    }
}

/// 【职责说明】：SessionLog 实体的 SwiftData 持久化仓储实现。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与里氏替换原则 (LSP)。
@MainActor
public final class SwiftDataSessionLogRepository: ISessionLogRepository {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func fetchAllSessions() throws -> [SessionLog] {
        let descriptor = FetchDescriptor<SessionLogRecord>(
            sortBy: [SortDescriptor(\.playedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchSessions(campaignId: UUID) throws -> [SessionLog] {
        let descriptor = FetchDescriptor<SessionLogRecord>(
            predicate: #Predicate { $0.campaignId == campaignId },
            sortBy: [SortDescriptor(\.sessionNumber, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchRecentSessions(limit: Int) throws -> [SessionLog] {
        var descriptor = FetchDescriptor<SessionLogRecord>(
            sortBy: [SortDescriptor(\.playedAt, order: .reverse)]
        )
        descriptor.fetchLimit = max(1, limit)
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchSession(id: UUID) throws -> SessionLog? {
        let descriptor = FetchDescriptor<SessionLogRecord>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first.map(AtlasRecordMappers.toDomain)
    }

    public func nextSessionNumber(campaignId: UUID) throws -> Int {
        let sessions = try fetchSessions(campaignId: campaignId)
        let maxNum = sessions.map(\.sessionNumber).max() ?? 0
        return maxNum + 1
    }

    public func saveSession(_ session: SessionLog) throws {
        let campaignRecord = try SwiftDataLookupHelper.fetchCampaignRecord(id: session.campaignId, in: context)
        let descriptor = FetchDescriptor<SessionLogRecord>(
            predicate: #Predicate { $0.id == session.id }
        )
        if let existing = try context.fetch(descriptor).first {
            AtlasRecordMappers.apply(session, to: existing, campaign: campaignRecord)
        } else {
            let record = SessionLogRecord(id: session.id, campaignId: session.campaignId)
            AtlasRecordMappers.apply(session, to: record, campaign: campaignRecord)
            context.insert(record)
        }
        // 更新战役最近开团时间戳
        if let campaignRecord {
            campaignRecord.lastPlayedAt = max(campaignRecord.lastPlayedAt ?? .distantPast, session.playedAt)
            campaignRecord.updatedAt = Date()
        }
        try context.save()
    }

    public func deleteSession(id: UUID) throws {
        let descriptor = FetchDescriptor<SessionLogRecord>(
            predicate: #Predicate { $0.id == id }
        )
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}

/// 【职责说明】：Character 实体的 SwiftData 持久化仓储实现。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与里氏替换原则 (LSP)。
@MainActor
public final class SwiftDataCharacterRepository: ICharacterRepository {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func fetchAllCharacters() throws -> [Character] {
        let descriptor = FetchDescriptor<CharacterRecord>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchCharacters(campaignId: UUID) throws -> [Character] {
        let descriptor = FetchDescriptor<CharacterRecord>(
            predicate: #Predicate { $0.campaignId == campaignId },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchCharacter(id: UUID) throws -> Character? {
        let descriptor = FetchDescriptor<CharacterRecord>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first.map(AtlasRecordMappers.toDomain)
    }

    public func saveCharacter(_ character: Character) throws {
        let campaignRecord: CampaignRecord?
        if let cid = character.campaignId {
            campaignRecord = try SwiftDataLookupHelper.fetchCampaignRecord(id: cid, in: context)
        } else {
            campaignRecord = nil
        }

        let descriptor = FetchDescriptor<CharacterRecord>(
            predicate: #Predicate { $0.id == character.id }
        )
        if let existing = try context.fetch(descriptor).first {
            AtlasRecordMappers.apply(character, to: existing, campaign: campaignRecord)
        } else {
            let record = CharacterRecord(id: character.id)
            AtlasRecordMappers.apply(character, to: record, campaign: campaignRecord)
            context.insert(record)
        }
        try context.save()
    }

    public func deleteCharacter(id: UUID) throws {
        let descriptor = FetchDescriptor<CharacterRecord>(
            predicate: #Predicate { $0.id == id }
        )
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}
