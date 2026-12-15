//
//  LoomTableAppShortcutsProvider.swift
//  LoomTable
//
//  【职责说明】：向 iOS 系统 Shortcuts App 与 Siri 注册「织局 LoomTable」四组开团快捷短语，确保零配置可发现性。
//  【设计模式】：系统捷径提供者 (AppShortcutsProvider)。
//  【设计原则】：遵循单一职责原则 (SRP)；全部短语均严格包含 `\(.applicationName)`。
//

import AppIntents
import Foundation

/// 【职责说明】：向系统暴露四组语音与快捷指令捷径的 `AppShortcutsProvider` 实现。
/// 【设计模式】：声明式捷径提供者。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LoomTableAppShortcutsProvider: AppShortcutsProvider {
    public static var shortcutTileColor: ShortcutTileColor { .navy }

    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: RollDiceAppIntent(),
            phrases: [
                "用\(.applicationName)掷骰",
                "在\(.applicationName)投一次命运骰子",
                "让\(.applicationName)帮我检定"
            ],
            shortTitle: "快速掷骰",
            systemImageName: "die.face.5.fill"
        )
        AppShortcut(
            intent: ToggleSessionLifecycleAppIntent(),
            phrases: [
                "用\(.applicationName)开始跑团",
                "用\(.applicationName)结束本场跑团",
                "切换\(.applicationName)开团状态"
            ],
            shortTitle: "开团与收团",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: RecordChronicleEventAppIntent(),
            phrases: [
                "用\(.applicationName)记入编年史",
                "在\(.applicationName)记录战役大事"
            ],
            shortTitle: "记入编年史",
            systemImageName: "hourglass"
        )
        AppShortcut(
            intent: InspectGMPrepChecklistAppIntent(),
            phrases: [
                "用\(.applicationName)查看备团清单",
                "在\(.applicationName)检查开团准备"
            ],
            shortTitle: "查看备团清单",
            systemImageName: "checklist"
        )
    }

    /// 【业务意图】：暴露捷径短语结构元信息以便 UI 配置面板展示与单元测试校验。
    public static let documentedShortcutSpecs: [(title: String, phraseExample: String, systemImage: String)] = [
        ("掷骰 <表达式>", "“嘿 Siri，用织局掷骰”", "die.face.5.fill"),
        ("开始 / 结束 Session", "“嘿 Siri，用织局开始跑团”", "timer"),
        ("记入编年史 <事件>", "“嘿 Siri，用织局记入编年史”", "hourglass"),
        ("查看备团清单", "“嘿 Siri，用织局查看备团清单”", "checklist")
    ]
}
