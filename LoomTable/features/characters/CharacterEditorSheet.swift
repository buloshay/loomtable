//
//  CharacterEditorSheet.swift
//  LoomTable
//
//  【职责说明】：作为角色创建/编辑模态页标准入口，托管完整的 8 步式 `CharacterBuilderWorkbenchView`。
//  【设计模式】：外观适配视图 (Facade View)。
//  【设计原则】：遵循单一职责原则 (SRP) 与向后兼容原则。
//

import SwiftUI

/// 【职责说明】：角色卡创建与编辑 Sheet 视图（托管角色构建工作台）。
/// 【设计模式】：MVVM View Facade。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterEditorSheet: View {
    private let container: AppContainer
    private let editingCharacter: Character?
    private let defaultCampaignId: UUID?
    private let defaultRuleset: RulesetKind?

    public init(
        container: AppContainer,
        editing character: Character? = nil,
        defaultCampaignId: UUID? = nil,
        defaultRuleset: RulesetKind? = nil
    ) {
        self.container = container
        self.editingCharacter = character
        self.defaultCampaignId = defaultCampaignId
        self.defaultRuleset = defaultRuleset
    }

    public var body: some View {
        CharacterBuilderWorkbenchView(
            container: container,
            editing: editingCharacter,
            defaultCampaignId: defaultCampaignId,
            defaultRuleset: defaultRuleset
        )
    }
}
