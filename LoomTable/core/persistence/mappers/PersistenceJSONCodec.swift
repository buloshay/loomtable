//
//  PersistenceJSONCodec.swift
//  LoomTable
//
//  【职责说明】：在 SwiftData `@Model` 与复杂嵌套领域值对象之间执行稳健的 JSON 二进制编解码。
//  【设计模式】：适配器 / 编解码器辅助工具。
//  【设计原则】：遵循单一职责原则 (SRP)，统一处理容错解码，保证未来模型演进零迁移崩溃。
//

import Foundation

/// 【职责说明】：为持久化模型提供确定性 JSON 编码与兜底解码。
/// 【设计模式】：静态编解码工具。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum PersistenceJSONCodec {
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

    /// 【业务意图】：将任意 `Encodable` 值对象集合序列化为 `Data`；若失败则返回空数组占位。
    public static func encode<T: Encodable>(_ value: T) -> Data {
        (try? makeEncoder().encode(value)) ?? Data()
    }

    /// 【业务意图】：从持久化的 `Data` 还原领域值对象；空数据或结构不兼容时返回安全默认值。
    public static func decode<T: Decodable>(_ type: T.Type, from data: Data, fallback: T) -> T {
        guard !data.isEmpty else { return fallback }
        return (try? makeDecoder().decode(type, from: data)) ?? fallback
    }
}
