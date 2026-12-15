//
//  DeepLinkContract.swift
//  LoomTableShared
//
//  【职责说明】：定义「织局 LoomTable」主应用、WidgetKit 小组件、Live Activity 与 App Intents 共享的标准化深链路由契约。
//  【设计模式】：类型安全深链路由契约 (Deep Link Value Object)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，所有路由参数均有明确序列化与反向解析保证。
//

import Foundation

/// 【职责说明】：描述可由小组件、灵动岛或快捷指令直达的应用内具体工作台页面。
/// 【设计模式】：强类型路由枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum LoomTableDeepLink: Equatable, Hashable, Sendable {
    case sessionConsole(sessionId: UUID, campaignId: UUID?)
    case sessionDetail(sessionId: UUID, campaignId: UUID?)
    case sessionWrapUp(sessionId: UUID, campaignId: UUID?)
    case campaignDetail(campaignId: UUID)
    case gmPrepStudio(campaignId: UUID)
    case chronicleTimeline(campaignId: UUID)
    case diceWorkbench(expression: String?, label: String?, campaignId: UUID?)
    case combatEncounter(encounterId: UUID)
    case characterDetail(characterId: UUID)

    public static let urlScheme = "loomtable"

    /// 【业务意图】：将深链枚举序列化为标准 `loomtable://` URL，供 Widget `widgetURL` 与 `Link` 使用。
    public var url: URL {
        var components = URLComponents()
        components.scheme = Self.urlScheme

        switch self {
        case .sessionConsole(let sessionId, let campaignId):
            components.host = "session"
            components.path = "/console/\(sessionId.uuidString)"
            if let campaignId {
                components.queryItems = [URLQueryItem(name: "campaignId", value: campaignId.uuidString)]
            }
        case .sessionDetail(let sessionId, let campaignId):
            components.host = "session"
            components.path = "/detail/\(sessionId.uuidString)"
            if let campaignId {
                components.queryItems = [URLQueryItem(name: "campaignId", value: campaignId.uuidString)]
            }
        case .sessionWrapUp(let sessionId, let campaignId):
            components.host = "session"
            components.path = "/wrapup/\(sessionId.uuidString)"
            if let campaignId {
                components.queryItems = [URLQueryItem(name: "campaignId", value: campaignId.uuidString)]
            }
        case .campaignDetail(let campaignId):
            components.host = "campaign"
            components.path = "/\(campaignId.uuidString)"
        case .gmPrepStudio(let campaignId):
            components.host = "gmprep"
            components.path = "/\(campaignId.uuidString)"
        case .chronicleTimeline(let campaignId):
            components.host = "chronicle"
            components.path = "/\(campaignId.uuidString)"
        case .diceWorkbench(let expression, let label, let campaignId):
            components.host = "dice"
            components.path = "/roll"
            var items: [URLQueryItem] = []
            if let expression, !expression.isEmpty {
                items.append(URLQueryItem(name: "expr", value: expression))
            }
            if let label, !label.isEmpty {
                items.append(URLQueryItem(name: "label", value: label))
            }
            if let campaignId {
                items.append(URLQueryItem(name: "campaignId", value: campaignId.uuidString))
            }
            if !items.isEmpty {
                components.queryItems = items
            }
        case .combatEncounter(let encounterId):
            components.host = "combat"
            components.path = "/\(encounterId.uuidString)"
        case .characterDetail(let characterId):
            components.host = "character"
            components.path = "/\(characterId.uuidString)"
        }

        return components.url ?? URL(string: "loomtable://campaign")!
    }

    /// 【业务意图】：将外部传入的 `loomtable://` URL 解析为强类型深链目标；非法或未知路径安全返回 `nil`。
    public init?(url: URL) {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme?.lowercased() == Self.urlScheme,
              let host = components.host?.lowercased() else {
            return nil
        }

        let pathParts = components.path
            .split(separator: "/")
            .map(String.init)
        let queryMap = Dictionary(
            (components.queryItems ?? []).compactMap { item -> (String, String)? in
                guard let value = item.value else { return nil }
                return (item.name, value)
            },
            uniquingKeysWith: { _, latest in latest }
        )
        let campaignIdFromQuery = queryMap["campaignId"].flatMap(UUID.init(uuidString:))

        switch host {
        case "session":
            guard pathParts.count >= 2, let sessionId = UUID(uuidString: pathParts[1]) else {
                return nil
            }
            switch pathParts[0].lowercased() {
            case "console":
                self = .sessionConsole(sessionId: sessionId, campaignId: campaignIdFromQuery)
            case "detail":
                self = .sessionDetail(sessionId: sessionId, campaignId: campaignIdFromQuery)
            case "wrapup":
                self = .sessionWrapUp(sessionId: sessionId, campaignId: campaignIdFromQuery)
            default:
                return nil
            }
        case "campaign":
            guard let first = pathParts.first, let campaignId = UUID(uuidString: first) else {
                return nil
            }
            self = .campaignDetail(campaignId: campaignId)
        case "gmprep":
            guard let first = pathParts.first, let campaignId = UUID(uuidString: first) else {
                return nil
            }
            self = .gmPrepStudio(campaignId: campaignId)
        case "chronicle":
            guard let first = pathParts.first, let campaignId = UUID(uuidString: first) else {
                return nil
            }
            self = .chronicleTimeline(campaignId: campaignId)
        case "dice":
            self = .diceWorkbench(
                expression: queryMap["expr"],
                label: queryMap["label"],
                campaignId: campaignIdFromQuery
            )
        case "combat":
            guard let first = pathParts.first, let encounterId = UUID(uuidString: first) else {
                return nil
            }
            self = .combatEncounter(encounterId: encounterId)
        case "character":
            guard let first = pathParts.first, let characterId = UUID(uuidString: first) else {
                return nil
            }
            self = .characterDetail(characterId: characterId)
        default:
            return nil
        }
    }
}
