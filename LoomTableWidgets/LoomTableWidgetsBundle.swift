//
//  LoomTableWidgetsBundle.swift
//  LoomTableWidgets
//
//  【职责说明】：WidgetKit 小组件扩展与 ActivityKit 灵动岛的唯一入口包，注册四款小组件与实时开团灵动岛。
//  【设计模式】：扩展组合根 (WidgetBundle)。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI
import WidgetKit

/// 【职责说明】：注册「下次团聚」「战役脉搏」「命运骰子」「角色速览」与「开团灵动岛」的 WidgetBundle。
/// 【设计模式】：WidgetBundle 入口。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@main
public struct LoomTableWidgetsBundle: WidgetBundle {
    public init() {}

    public var body: some Widget {
        NextGatheringWidget()
        CampaignPulseWidget()
        FateDiceWidget()
        CharacterGlanceWidget()
        LoomTableSessionLiveActivity()
    }
}
