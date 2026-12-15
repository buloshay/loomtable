//
//  WikiCrossModuleBridgeService.swift
//  LoomTable
//
//  【职责说明】：打通设定集 Wiki 与既有角色卡（Step 2）、生物模板/先攻战斗（Step 3）之间的双向闭环：
//  1. 生物模板 → NPC 结构化字段迁移；2. 遭遇参战 NPC 自动建档与战后生死状态同步；3. 物品台账 ↔ 角色卡装备流转。
//  【设计模式】：防腐层/桥接服务 (Bridge Service)。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
//

import Foundation

/// 【职责说明】：跨模块数据同步与桥接结果摘要。
/// 【设计模式】：结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct EncounterNPCSyncReport: Sendable, Equatable {
    public let createdNPCs: [NPC]
    public let updatedNPCs: [NPC]
    public let updatedEncounter: CombatEncounter

    public var summaryText: String {
        "新建 \(createdNPCs.count) 名 NPC 档案，同步更新 \(updatedNPCs.count) 名 NPC 战后状态"
    }
}

/// 【职责说明】：设定集 Wiki 与角色卡/先攻战斗之间的跨模块闭环桥接引擎。
/// 【设计模式】：无状态桥接服务 (Bridge)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum WikiCrossModuleBridgeService {

    // MARK: - 1. Step 3 生物模板 → NPC 字段迁移

    /// 【业务意图】：将 Step 3 通过 `OriginalCreatureTemplate.makeCampaignNPC` 生成的 NPC 迁移补全至 Step 4 结构化字段（幂等无损）。
    public static func migrateTemplateFieldsIfNeeded(for npc: NPC) -> NPC {
        guard let templateId = npc.resolvedTemplateId else { return npc }
        var migrated = npc
        var changed = false

        if migrated.wikiProfile.creatureTemplateId != templateId {
            migrated.wikiProfile.creatureTemplateId = templateId
            changed = true
        }
        if let tpl = BestiaryCatalog.find(id: templateId) {
            if migrated.wikiProfile.playerVisibleDescription.isEmpty {
                migrated.wikiProfile.playerVisibleDescription = tpl.loreSummary
                changed = true
            }
            if migrated.wikiProfile.motivations.isEmpty {
                migrated.wikiProfile.motivations = tpl.tacticsNote
                changed = true
            }
            if migrated.wikiProfile.gmPrivateNotes.isEmpty {
                let actionNames = tpl.actions.map(\.name).joined(separator: "、")
                migrated.wikiProfile.gmPrivateNotes = "生物模板：\(tpl.name)（\(tpl.formattedCR)）\n可用动作：\(actionNames)\n感官与语言：\(tpl.senses) · \(tpl.languages)"
                changed = true
            }
        }
        if changed {
            migrated.updatedAt = Date()
        }
        return migrated
    }

    // MARK: - 2. 遭遇参战 NPC 自动建档与战后状态同步

    /// 【业务意图】：扫描指定战斗遭遇中所有非 PC 参战单位：
    /// - 若未关联 `linkedNPCId` 且非玩家角色，自动创建并挂接对应的战役 `NPC` 档案；
    /// - 若已关联 NPC，按战后生命与专注/条件同步 `vitalStatus`（`0 HP` -> `.deceased` 或 `.incapacitated`）及出战履历。
    public static func syncEncounterCombatantsToNPCs(
        encounter: CombatEncounter,
        existingNPCs: [NPC],
        treatZeroHPAsDeceased: Bool = true
    ) -> EncounterNPCSyncReport {
        var mutableEncounter = encounter
        var npcMap = Dictionary(uniqueKeysWithValues: existingNPCs.map { ($0.id, $0) })
        var created: [NPC] = []
        var updated: [NPC] = []

        for idx in mutableEncounter.combatants.indices {
            var unit = mutableEncounter.combatants[idx]
            // 跳过玩家角色（linkedCharacterId != nil 且无 linkedNPCId）
            if unit.linkedCharacterId != nil && unit.linkedNPCId == nil {
                continue
            }

            let targetVitalStatus: EntityVitalStatus = if unit.currentHP <= 0 {
                treatZeroHPAsDeceased ? .deceased : .incapacitated
            } else if Double(unit.currentHP) / Double(max(1, unit.maxHP)) <= 0.3 {
                .incapacitated
            } else {
                .alive
            }

            if let npcId = unit.linkedNPCId, var existing = npcMap[npcId] {
                existing = migrateTemplateFieldsIfNeeded(for: existing)
                var modified = false
                if existing.vitalStatus != targetVitalStatus {
                    existing.vitalStatus = targetVitalStatus
                    modified = true
                }
                if !existing.wikiProfile.encounterAppearances.contains(encounter.id) {
                    existing.wikiProfile.encounterAppearances.append(encounter.id)
                    modified = true
                }
                if let locId = encounter.locationId,
                   existing.homeLocationId != locId,
                   !existing.wikiProfile.linkedLocationIds.contains(locId) {
                    existing.wikiProfile.linkedLocationIds.append(locId)
                    modified = true
                }
                if modified {
                    existing.updatedAt = Date()
                    npcMap[npcId] = existing
                    updated.append(existing)
                }
            } else {
                // 按名称尝试匹配已有 NPC（避免重复建档），否则创建新 NPC
                let baseName = unit.displayName.replacingOccurrences(of: #"\s*#\d+$"#, with: "", options: .regularExpression)
                if let matched = existingNPCs.first(where: { $0.name == baseName || $0.name == unit.displayName }) {
                    unit.linkedNPCId = matched.id
                    mutableEncounter.combatants[idx] = unit
                    var refreshed = matched
                    if !refreshed.wikiProfile.encounterAppearances.contains(encounter.id) {
                        refreshed.wikiProfile.encounterAppearances.append(encounter.id)
                    }
                    refreshed.vitalStatus = targetVitalStatus
                    refreshed.updatedAt = Date()
                    npcMap[matched.id] = refreshed
                    updated.append(refreshed)
                } else {
                    let disposition: NPCDisposition = switch unit.side {
                    case .enemy, .hazard: .hostile
                    case .ally, .party: .friendly
                    case .neutral: .neutral
                    }
                    var newNPC: NPC
                    if let tid = unit.templateId, let tpl = BestiaryCatalog.find(id: tid) {
                        newNPC = tpl.makeCampaignNPC(
                            campaignId: encounter.campaignId,
                            disposition: disposition,
                            isRevealedToPlayers: !unit.isHiddenFromPlayers
                        )
                        newNPC.name = unit.displayName
                        newNPC = migrateTemplateFieldsIfNeeded(for: newNPC)
                    } else {
                        newNPC = NPC(
                            campaignId: encounter.campaignId,
                            name: unit.displayName,
                            titleOrRole: "遭遇参战单位（\(unit.side.displayName)）",
                            speciesOrOrigin: "战场建档",
                            homeLocationId: encounter.locationId,
                            disposition: disposition,
                            vitalStatus: targetVitalStatus,
                            appearanceSummary: unit.notes,
                            combatArmorClass: unit.armorClass,
                            combatMaxHP: unit.maxHP,
                            tags: ["遭遇建档", unit.side.displayName],
                            emblem: unit.side == .enemy ? .crossedBlades : .anchorShield,
                            isRevealedToPlayers: !unit.isHiddenFromPlayers
                        )
                    }
                    newNPC.vitalStatus = targetVitalStatus
                    newNPC.homeLocationId = newNPC.homeLocationId ?? encounter.locationId
                    newNPC.wikiProfile.encounterAppearances.append(encounter.id)
                    unit.linkedNPCId = newNPC.id
                    mutableEncounter.combatants[idx] = unit
                    npcMap[newNPC.id] = newNPC
                    created.append(newNPC)
                }
            }
        }

        return EncounterNPCSyncReport(
            createdNPCs: created,
            updatedNPCs: updated,
            updatedEncounter: mutableEncounter
        )
    }

    /// 【业务意图】：将 Wiki NPC 转化为先攻遭遇参战单位，优先读取绑定的 `BestiaryCatalog` 生物模板数值与动作。
    public static func makeCombatant(from npc: NPC, encounterId: UUID) -> CombatantEntry {
        let side: CombatantSide = switch npc.disposition {
        case .devoted, .friendly: .ally
        case .neutral, .unknown: .neutral
        case .wary, .hostile: .enemy
        }
        if let tid = npc.resolvedTemplateId, let tpl = BestiaryCatalog.find(id: tid) {
            var unit = tpl.makeCombatant(
                encounterId: encounterId,
                side: side,
                linkedNPCId: npc.id,
                isHidden: !npc.isRevealedToPlayers
            )
            unit.displayName = npc.name
            unit.armorClass = npc.combatArmorClass
            unit.maxHP = npc.combatMaxHP
            unit.currentHP = npc.combatMaxHP
            return unit
        }
        return CombatantEntry(
            encounterId: encounterId,
            linkedNPCId: npc.id,
            displayName: npc.name,
            side: side,
            initiativeScore: 10,
            tieBreakerBonus: 1,
            currentHP: npc.combatMaxHP,
            maxHP: npc.combatMaxHP,
            armorClass: npc.combatArmorClass,
            isHiddenFromPlayers: !npc.isRevealedToPlayers,
            notes: npc.quickStatNotes.isEmpty ? npc.titleOrRole : npc.quickStatNotes
        )
    }

    // MARK: - 3. 物品 ↔ 角色卡装备双向流转

    /// 【业务意图】：将战役 Wiki `Item` 转化为可放入角色卡 `Character.equipmentItems` 的结构化装备条目。
    public static func makeCharacterEquipment(from item: Item) -> CharacterEquipmentEntry {
        let slotKind: EquipmentSlotKind = switch item.category {
        case .weapon: .weapon
        case .armor: .armor
        case .toolKit: .tool
        case .consumable: .consumable
        case .arcaneRelic: .arcaneFocus
        case .clueDocument, .treasure: .adventuringGear
        }
        return CharacterEquipmentEntry(
            catalogId: item.wikiProfile.sourceEquipmentCatalogId,
            name: item.name,
            slotKind: slotKind,
            rarity: item.rarity,
            unitWeight: item.weightUnit,
            quantity: max(1, item.quantity),
            isEquipped: false,
            valueText: item.valueDescription,
            properties: item.tags,
            notes: item.mechanicsSummary.isEmpty ? item.loreDescription : item.mechanicsSummary
        )
    }

    /// 【业务意图】：执行物品流转交接，自动更新当前持有者与存放地并追加 `ItemCustodyRecord` 履历。
    public static func transferItem(
        _ item: Item,
        toKind: ItemCustodyHolderKind,
        toEntityId: UUID?,
        toHolderName: String,
        sessionNumber: Int? = nil,
        inGameDateLabel: String = "",
        reason: String = "",
        at timestamp: Date = Date()
    ) -> Item {
        var updated = item
        let previousHolder = item.wikiProfile.holderLabel.isEmpty ? "原出处未知" : item.wikiProfile.holderLabel

        updated.ownerCharacterId = toKind == .playerCharacter ? toEntityId : nil
        updated.ownerNPCId = toKind == .npc ? toEntityId : nil
        updated.storedLocationId = toKind == .locationStash ? toEntityId : nil
        updated.wikiProfile.ownerFactionId = toKind == .factionVault ? toEntityId : nil
        updated.wikiProfile.holderKind = toKind
        updated.wikiProfile.holderLabel = toHolderName
        if toKind != .playerCharacter {
            updated.isAttuned = false
        }

        updated.wikiProfile.custodyHistory.append(
            ItemCustodyRecord(
                fromHolderName: previousHolder,
                toHolderName: toHolderName,
                toHolderKind: toKind,
                toEntityId: toEntityId,
                sessionNumber: sessionNumber,
                inGameDateLabel: inGameDateLabel,
                reason: reason.isEmpty ? "交接转移至「\(toHolderName)」" : reason,
                timestamp: timestamp
            )
        )
        updated.updatedAt = timestamp
        return updated
    }
}
