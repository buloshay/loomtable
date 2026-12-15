//
//  SwiftDataWikiAndChronicleRepositories.swift
//  LoomTable
//
//  【职责说明】：实现编年史大事记（ChronicleEvent）与 Wiki 最近访问足迹（WikiVisitRecord）的 SwiftData 持久化仓储。
//  【设计模式】：仓储模式 (Repository)。
//  【设计原则】：遵循单一职责原则 (SRP)、接口隔离原则 (ISP) 与里氏替换原则 (LSP)。
//

import Foundation
import SwiftData

/// 【职责说明】：ChronicleEvent 实体的 SwiftData 仓储实现，按游戏内历法坐标正序返回事件轴。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SwiftDataChronicleEventRepository: IChronicleEventRepository {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func fetchAllEvents() throws -> [ChronicleEvent] {
        let descriptor = FetchDescriptor<ChronicleEventRecord>(
            sortBy: [
                SortDescriptor(\.inGameYear, order: .forward),
                SortDescriptor(\.inGameMonthIndex, order: .forward),
                SortDescriptor(\.inGameDay, order: .forward),
                SortDescriptor(\.createdAt, order: .forward)
            ]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchEvents(campaignId: UUID) throws -> [ChronicleEvent] {
        let descriptor = FetchDescriptor<ChronicleEventRecord>(
            predicate: #Predicate { $0.campaignId == campaignId },
            sortBy: [
                SortDescriptor(\.inGameYear, order: .forward),
                SortDescriptor(\.inGameMonthIndex, order: .forward),
                SortDescriptor(\.inGameDay, order: .forward),
                SortDescriptor(\.createdAt, order: .forward)
            ]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchEvent(id: UUID) throws -> ChronicleEvent? {
        let descriptor = FetchDescriptor<ChronicleEventRecord>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first.map(AtlasRecordMappers.toDomain)
    }

    public func saveEvent(_ event: ChronicleEvent) throws {
        let cid = event.campaignId
        let campaignDescriptor = FetchDescriptor<CampaignRecord>(predicate: #Predicate { $0.id == cid })
        let campaignRecord = try context.fetch(campaignDescriptor).first

        let eid = event.id
        let descriptor = FetchDescriptor<ChronicleEventRecord>(predicate: #Predicate { $0.id == eid })
        if let existing = try context.fetch(descriptor).first {
            AtlasRecordMappers.apply(event, to: existing, campaign: campaignRecord)
        } else {
            let record = ChronicleEventRecord(id: event.id, campaignId: event.campaignId)
            AtlasRecordMappers.apply(event, to: record, campaign: campaignRecord)
            context.insert(record)
        }
        try context.save()
    }

    public func deleteEvent(id: UUID) throws {
        let descriptor = FetchDescriptor<ChronicleEventRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}

/// 【职责说明】：Wiki 最近访问足迹的 SwiftData 仓储实现，按访问时间倒序保留最新 30 条不重复实体记录。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SwiftDataWikiVisitRepository: IWikiVisitRepository {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func fetchRecentVisits(limit: Int = 20) throws -> [WikiVisitRecord] {
        var descriptor = FetchDescriptor<WikiVisitRecordModel>(
            sortBy: [SortDescriptor(\.visitedAt, order: .reverse)]
        )
        descriptor.fetchLimit = max(1, limit)
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func recordVisit(_ visit: WikiVisitRecord) throws {
        let targetEntityId = visit.entityId
        let existingDescriptor = FetchDescriptor<WikiVisitRecordModel>(
            predicate: #Predicate { $0.entityId == targetEntityId }
        )
        if let existing = try context.fetch(existingDescriptor).first {
            existing.title = visit.title
            existing.subtitle = visit.subtitle
            existing.kindRaw = visit.kind.rawValue
            existing.campaignId = visit.campaignId
            existing.visitedAt = visit.visitedAt
        } else {
            let record = WikiVisitRecordModel(id: visit.id, campaignId: visit.campaignId, entityId: visit.entityId)
            AtlasRecordMappers.apply(visit, to: record)
            context.insert(record)
        }

        // 保持最近访问列表精简在 30 条以内
        let allDescriptor = FetchDescriptor<WikiVisitRecordModel>(
            sortBy: [SortDescriptor(\.visitedAt, order: .reverse)]
        )
        let all = try context.fetch(allDescriptor)
        if all.count > 30 {
            for overflow in all.dropFirst(30) {
                context.delete(overflow)
            }
        }
        try context.save()
    }

    public func clearVisits() throws {
        let all = try context.fetch(FetchDescriptor<WikiVisitRecordModel>())
        for item in all {
            context.delete(item)
        }
        try context.save()
    }
}
