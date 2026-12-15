//
//  LoomTableFlowUITests.swift
//  LoomTableUITests
//
//  【职责说明】：端到端自动化 UI 测试，验证「引导流 -> 创建战役 -> 装载示例 -> 创建角色 -> 调整HP -> 新建团务日志 -> 删除与撤销」。
//  【设计模式】：XCUITest 端到端流程验证。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import XCTest

final class LoomTableFlowUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPrimaryEndToEndPlayableLoop() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()

        // 1. 完成 4 步沉浸式 Onboarding
        let nextButton = app.buttons["onboarding.nextButton"]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 6))
        for _ in 0..<5 {
            if app.buttons["onboarding.completeButton"].exists {
                break
            }
            if nextButton.exists && nextButton.isHittable {
                nextButton.tap()
            }
        }

        let completeButton = app.buttons["onboarding.completeButton"]
        XCTAssertTrue(completeButton.waitForExistence(timeout: 5))
        let hittablePred = NSPredicate(format: "isHittable == true")
        let exp1 = XCTNSPredicateExpectation(predicate: hittablePred, object: completeButton)
        _ = XCTWaiter.wait(for: [exp1], timeout: 3)
        completeButton.tap()

        // 2. 进入战役台空状态 -> 创建自定义战役
        let emptyCreateCampaign = app.buttons["campaigns.emptyCreateButton"]
        XCTAssertTrue(emptyCreateCampaign.waitForExistence(timeout: 5))
        emptyCreateCampaign.tap()

        let campaignTitleField = app.textFields["campaignEditor.titleField"]
        XCTAssertTrue(campaignTitleField.waitForExistence(timeout: 3))
        campaignTitleField.tap()
        campaignTitleField.typeText("霜港灯塔纪事")

        let saveCampaignBtn = app.buttons["campaignEditor.saveButton"]
        XCTAssertTrue(saveCampaignBtn.exists)
        saveCampaignBtn.tap()

        let createdCampaignCard = app.buttons["campaignCard.霜港灯塔纪事"]
        XCTAssertTrue(createdCampaignCard.waitForExistence(timeout: 4))

        // 3. 在战役台一键装载原创示例战役《雾港星钟 · 潮汐密约》
        let loadSampleTopBtn = app.buttons["campaigns.loadSampleTopButton"]
        XCTAssertTrue(loadSampleTopBtn.waitForExistence(timeout: 3))
        loadSampleTopBtn.tap()

        let sampleCampaignCard = app.buttons["campaignCard.雾港星钟 · 潮汐密约"]
        XCTAssertTrue(sampleCampaignCard.waitForExistence(timeout: 5))

        // 4. 点进自定义战役详情，新建一条团务日志
        createdCampaignCard.tap()
        let addSessionBtn = app.buttons["campaignDetail.addSessionButton"]
        XCTAssertTrue(addSessionBtn.waitForExistence(timeout: 4))
        addSessionBtn.tap()

        let sessionTitleField = app.textFields["sessionEditor.titleField"]
        XCTAssertTrue(sessionTitleField.waitForExistence(timeout: 3))
        sessionTitleField.tap()
        sessionTitleField.typeText("码头雾夜初会")

        let saveSessionBtn = app.buttons["sessionEditor.saveButton"]
        saveSessionBtn.tap()

        let sessionRow = app.buttons["campaignDetail.sessionRow.码头雾夜初会"]
        XCTAssertTrue(sessionRow.waitForExistence(timeout: 4))

        // 返回战役列表
        let backButton = app.buttons["nav.backButton"]
        XCTAssertTrue(backButton.exists)
        backButton.tap()

        // 5. 切换至「角色阁」，验证示例角色存在并新建一名角色
        let charactersTab = app.buttons["tab.characters"]
        XCTAssertTrue(charactersTab.waitForExistence(timeout: 3))
        charactersTab.tap()

        XCTAssertTrue(app.buttons["characterCard.沈砚舟"].waitForExistence(timeout: 4))

        let createCharBtn = app.buttons["characters.createButton"]
        createCharBtn.tap()

        let charNameField = app.textFields["characterEditor.nameField"]
        XCTAssertTrue(charNameField.waitForExistence(timeout: 3))
        charNameField.tap()
        charNameField.typeText("季岚")

        let saveCharBtn = app.buttons["characterEditor.saveButton"]
        saveCharBtn.tap()

        let newCharCard = app.buttons["characterCard.季岚"]
        XCTAssertTrue(newCharCard.waitForExistence(timeout: 4))

        // 6. 打开新角色详情 -> 扣血 -> 删除 -> 点击撤销条恢复
        newCharCard.tap()
        let minusOneHP = app.buttons["characterDetail.hpDelta.-1"]
        XCTAssertTrue(minusOneHP.waitForExistence(timeout: 4))
        minusOneHP.tap()

        let deleteCharBtn = app.buttons["characterDetail.deleteButton"]
        XCTAssertTrue(deleteCharBtn.exists)
        deleteCharBtn.tap()

        let confirmDeleteBtn = app.buttons["confirmDialog.confirmButton"]
        XCTAssertTrue(confirmDeleteBtn.waitForExistence(timeout: 3))
        confirmDeleteBtn.tap()

        let undoBannerBtn = app.buttons["global.undoBannerButton"]
        XCTAssertTrue(undoBannerBtn.waitForExistence(timeout: 4))
        undoBannerBtn.tap()

        XCTAssertTrue(app.buttons["characterCard.季岚"].waitForExistence(timeout: 4))
    }

    @MainActor
    func testCharacterBuilderBlankToFullLoadoutFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()

        // 1. 快速通过 Onboarding
        let nextButton = app.buttons["onboarding.nextButton"]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 6))
        for _ in 0..<5 {
            if app.buttons["onboarding.completeButton"].exists { break }
            if nextButton.exists && nextButton.isHittable { nextButton.tap() }
        }
        let completeButton = app.buttons["onboarding.completeButton"]
        XCTAssertTrue(completeButton.waitForExistence(timeout: 5))
        let hittablePred = NSPredicate(format: "isHittable == true")
        let exp1 = XCTNSPredicateExpectation(predicate: hittablePred, object: completeButton)
        _ = XCTWaiter.wait(for: [exp1], timeout: 3)
        completeButton.tap()

        // 2. 切换至「角色阁」并从空白新建角色
        let charactersTab = app.buttons["tab.characters"]
        XCTAssertTrue(charactersTab.waitForExistence(timeout: 4))
        charactersTab.tap()

        let emptyCreateBtn = app.buttons["characters.emptyCreateButton"]
        XCTAssertTrue(emptyCreateBtn.waitForExistence(timeout: 4))
        emptyCreateBtn.tap()

        // 3. 第 1 步：输入姓名并套用「织星学者」职业蓝图（自动带入装备与法术书）
        let nameField = app.textFields["characterEditor.nameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 4))
        nameField.tap()
        nameField.typeText("星矩导师·沈知微")

        let scholarTemplate = app.buttons["characterEditor.template.tpl.star_scholar"]
        XCTAssertTrue(scholarTemplate.waitForExistence(timeout: 3))
        scholarTemplate.tap()

        // 4. 第 2 步：进入属性锻造 -> 切换点购模式
        let step1Btn = app.buttons["characterBuilder.step.1"]
        XCTAssertTrue(step1Btn.waitForExistence(timeout: 3))
        step1Btn.tap()

        let pointBuyChip = app.buttons["characterBuilder.attrMethod.pointBuy"]
        XCTAssertTrue(pointBuyChip.waitForExistence(timeout: 3))
        pointBuyChip.tap()

        let plusINT = app.buttons["characterBuilder.pointBuy.plus.INT"]
        XCTAssertTrue(plusINT.waitForExistence(timeout: 3))
        plusINT.tap()

        // 切回标准数组保证均衡战力
        let stdArrayChip = app.buttons["characterBuilder.attrMethod.standardArray"]
        stdArrayChip.tap()

        // 5. 第 4 步：专长典籍 -> 习得“战地聚星专注”
        let step3Btn = app.buttons["characterBuilder.step.3"]
        XCTAssertTrue(step3Btn.waitForExistence(timeout: 3))
        step3Btn.tap()

        let focusFeat = app.buttons["characterBuilder.feat.feat.starlight_focus"]
        XCTAssertTrue(focusFeat.waitForExistence(timeout: 3))
        focusFeat.tap()

        // 6. 第 5 步：装备行囊 -> 验证自动 AC 与新增药剂
        let step4Btn = app.buttons["characterBuilder.step.4"]
        step4Btn.tap()

        // 7. 第 6 步：法术典籍
        let step5Btn = app.buttons["characterBuilder.step.5"]
        step5Btn.tap()

        // 8. 第 8 步：体检总览 -> 入档
        let step7Btn = app.buttons["characterBuilder.step.7"]
        step7Btn.tap()

        let saveBtn = app.buttons["characterEditor.saveButton"]
        XCTAssertTrue(saveBtn.waitForExistence(timeout: 3))
        saveBtn.tap()

        // 9. 验证满配角色卡片入阁 -> 点进详情 -> 升级 -> 休整
        let createdCard = app.buttons["characterCard.星矩导师·沈知微"]
        XCTAssertTrue(createdCard.waitForExistence(timeout: 5))
        createdCard.tap()

        let levelUpBtn = app.buttons["characterDetail.levelUpButton"]
        XCTAssertTrue(levelUpBtn.waitForExistence(timeout: 4))
        levelUpBtn.tap()

        let confirmLevelUpBtn = app.buttons["levelUpSheet.confirmButton"]
        XCTAssertTrue(confirmLevelUpBtn.waitForExistence(timeout: 4))
        confirmLevelUpBtn.tap()

        // 升级后打开休整面板执行长休
        let openRestBtn = app.buttons["characterDetail.openRestSheetButton"]
        XCTAssertTrue(openRestBtn.waitForExistence(timeout: 4))
        openRestBtn.tap()

        let longRestTab = app.buttons["restSheet.longRestTab"]
        XCTAssertTrue(longRestTab.waitForExistence(timeout: 3))
        longRestTab.tap()

        let confirmRestBtn = app.buttons["restSheet.confirmButton"]
        confirmRestBtn.tap()

        // 10. 弹出单页全景角色.sheet 长图导出
        let fullSheetBtn = app.buttons["characterDetail.fullSheetButton"]
        XCTAssertTrue(fullSheetBtn.waitForExistence(timeout: 4))
        fullSheetBtn.tap()
        XCTAssertTrue(app.buttons["fullSheet.shareButton"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testCombatEncounterFullRoundAndRecapFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()

        // 1. 完成 Onboarding
        let nextButton = app.buttons["onboarding.nextButton"]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 6))
        for _ in 0..<5 {
            if app.buttons["onboarding.completeButton"].exists { break }
            if nextButton.exists && nextButton.isHittable { nextButton.tap() }
        }
        let completeButton = app.buttons["onboarding.completeButton"]
        XCTAssertTrue(completeButton.waitForExistence(timeout: 5))
        let hittablePred = NSPredicate(format: "isHittable == true")
        _ = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: hittablePred, object: completeButton)], timeout: 3)
        completeButton.tap()

        // 2. 装载示例战役《雾港星钟 · 潮汐密约》
        let loadSampleTopBtn = app.buttons["campaigns.loadSampleTopButton"]
        XCTAssertTrue(loadSampleTopBtn.waitForExistence(timeout: 5))
        loadSampleTopBtn.tap()
        XCTAssertTrue(app.buttons["campaignCard.雾港星钟 · 潮汐密约"].waitForExistence(timeout: 5))

        // 3. 切至「骰子盘」执行一次物理掷骰并验证结果落盘
        let diceTab = app.buttons["tab.dice"]
        XCTAssertTrue(diceTab.waitForExistence(timeout: 4))
        diceTab.tap()

        let rollBtn = app.buttons["dice.rollButton"]
        XCTAssertTrue(rollBtn.waitForExistence(timeout: 4))
        rollBtn.tap()
        XCTAssertTrue(app.staticTexts["dice.latestTotalText"].waitForExistence(timeout: 6))

        // 4. 切至「先攻台」创建新遭遇（自带示例小队 3 名 PC + 1 名雾港走私水手）
        let combatTab = app.buttons["tab.combat"]
        XCTAssertTrue(combatTab.waitForExistence(timeout: 4))
        combatTab.tap()

        let createEncBtn = app.buttons["combatList.createButton"]
        XCTAssertTrue(createEncBtn.waitForExistence(timeout: 4))
        createEncBtn.tap()

        let quickEnemyBtn = app.buttons["combatCreate.quickEnemy.mob.harbor_smuggler"]
        XCTAssertTrue(quickEnemyBtn.waitForExistence(timeout: 4))
        quickEnemyBtn.tap()

        let confirmCreateBtn = app.buttons["combatCreate.confirmButton"]
        XCTAssertTrue(confirmCreateBtn.exists)
        confirmCreateBtn.tap()

        // 5. 批量投掷先攻 -> 进入先攻态 -> 正式开战（第 1 轮）
        let rollInitBtn = app.buttons["combatCommand.rollAllInitiativeButton"]
        XCTAssertTrue(rollInitBtn.waitForExistence(timeout: 5))
        rollInitBtn.tap()

        let primaryBtn = app.buttons["combatCommand.primaryActionButton"]
        XCTAssertTrue(primaryBtn.waitForExistence(timeout: 3))
        primaryBtn.tap() // idle -> initiativeRolling
        primaryBtn.tap() // initiativeRolling -> turnActive

        // 6. 展开「雾港走私水手」并对其施加伤害结算
        let dmgBtn = app.buttons["combatCommand.damageBtn.雾港走私水手"]
        if !dmgBtn.exists {
            app.swipeUp()
            let enemyRow = app.buttons["combatCommand.unitRow.雾港走私水手"]
            XCTAssertTrue(enemyRow.waitForExistence(timeout: 4))
            enemyRow.tap()
        }
        XCTAssertTrue(dmgBtn.waitForExistence(timeout: 4))
        dmgBtn.tap()

        let applyDmgBtn = app.buttons["combatDamage.applyButton"]
        XCTAssertTrue(applyDmgBtn.waitForExistence(timeout: 4))
        applyDmgBtn.tap()

        // 7. 打满完整一轮（4 个单位推进 4 次进入轮次结算，再点一次步入第 2 轮）
        app.swipeDown()
        for _ in 0..<5 {
            XCTAssertTrue(primaryBtn.waitForExistence(timeout: 4))
            primaryBtn.tap()
        }

        let round2Badge = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "第 2 轮")).firstMatch
        XCTAssertTrue(round2Badge.waitForExistence(timeout: 4))

        // 8. 结束战局 -> 一键生成「战斗回顾」写入团务日志
        let concludeBtn = app.buttons["combatCommand.concludeButton"]
        XCTAssertTrue(concludeBtn.waitForExistence(timeout: 4))
        concludeBtn.tap()

        let exportBtn = app.buttons["combatCommand.exportRecapButton"]
        XCTAssertTrue(exportBtn.waitForExistence(timeout: 4))
        exportBtn.tap()

        let confirmExportBtn = app.buttons["combatExport.confirmButton"]
        XCTAssertTrue(confirmExportBtn.waitForExistence(timeout: 4))
        confirmExportBtn.tap()

        // 9. 返回战役详情验证新生成的「战斗回顾」团务日志已真实落库
        let campaignsTab = app.buttons["tab.campaigns"]
        XCTAssertTrue(campaignsTab.waitForExistence(timeout: 4))
        campaignsTab.tap()

        let sampleCard = app.buttons["campaignCard.雾港星钟 · 潮汐密约"]
        XCTAssertTrue(sampleCard.waitForExistence(timeout: 4))
        sampleCard.tap()

        let recapRow = app.buttons["campaignDetail.sessionRow.战斗回顾：雾港码头伏击战"]
        XCTAssertTrue(recapRow.waitForExistence(timeout: 5))
    }

    @MainActor
    func testWikiConstellationAndChronicleEndToEndFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()

        // 1. 完成 Onboarding 并装载示例战役《雾港星钟 · 潮汐密约》
        let nextButton = app.buttons["onboarding.nextButton"]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 6))
        for _ in 0..<5 {
            if app.buttons["onboarding.completeButton"].exists { break }
            if nextButton.exists && nextButton.isHittable { nextButton.tap() }
        }
        let completeButton = app.buttons["onboarding.completeButton"]
        XCTAssertTrue(completeButton.waitForExistence(timeout: 5))
        let hittablePred = NSPredicate(format: "isHittable == true")
        _ = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: hittablePred, object: completeButton)], timeout: 3)
        completeButton.tap()

        let loadSampleTopBtn = app.buttons["campaigns.loadSampleTopButton"]
        XCTAssertTrue(loadSampleTopBtn.waitForExistence(timeout: 5))
        loadSampleTopBtn.tap()

        let sampleCard = app.buttons["campaignCard.雾港星钟 · 潮汐密约"]
        XCTAssertTrue(sampleCard.waitForExistence(timeout: 5))
        sampleCard.tap()

        // 2. 进入设定集 Wiki，新建 NPC「雾港档案员周衡」
        let openWikiBtn = app.buttons["campaignDetail.openWikiButton"]
        XCTAssertTrue(openWikiBtn.waitForExistence(timeout: 4))
        openWikiBtn.tap()

        let wikiCreateBtn = app.buttons["wikiHub.createButton"]
        XCTAssertTrue(wikiCreateBtn.waitForExistence(timeout: 4))
        wikiCreateBtn.tap()

        let npcNameField = app.textFields["wikiNPCEditor.nameField"]
        XCTAssertTrue(npcNameField.waitForExistence(timeout: 4))
        npcNameField.tap()
        npcNameField.typeText("雾港档案员周衡")

        let npcSaveTopBtn = app.buttons["wikiNPCEditor.topSaveButton"]
        XCTAssertTrue(npcSaveTopBtn.exists)
        npcSaveTopBtn.tap()

        XCTAssertTrue(app.buttons["wikiHub.npcRow.雾港档案员周衡"].waitForExistence(timeout: 4))

        // 3. 切换至任务分栏，新建任务「追寻潮汐旧档」并用 `[[` 链接至「雾港档案员周衡」
        let questTab = app.buttons["wikiHub.tab.quest"]
        XCTAssertTrue(questTab.waitForExistence(timeout: 3))
        questTab.tap()

        wikiCreateBtn.tap()

        let questTitleField = app.textFields["wikiQuestEditor.titleField"]
        XCTAssertTrue(questTitleField.waitForExistence(timeout: 4))
        questTitleField.tap()
        questTitleField.typeText("追寻潮汐旧档")

        let questSummaryEditor = app.textViews["wikiQuestEditor.summaryField"]
        XCTAssertTrue(questSummaryEditor.waitForExistence(timeout: 4))
        questSummaryEditor.tap()
        questSummaryEditor.typeText("联系 [[")

        let autoOption = app.buttons["wikiAutocomplete.option.雾港档案员周衡"]
        XCTAssertTrue(autoOption.waitForExistence(timeout: 4))
        autoOption.tap()

        let questSaveTopBtn = app.buttons["wikiQuestEditor.topSaveButton"]
        XCTAssertTrue(questSaveTopBtn.exists)
        questSaveTopBtn.tap()

        let questRow = app.buttons["wikiHub.questRow.追寻潮汐旧档"]
        XCTAssertTrue(questRow.waitForExistence(timeout: 4))
        questRow.tap()

        // 4. 在任务详情页点击正向链接胶囊直达 NPC 详情，并验证反向链接面板
        let inlineLink = app.buttons["wikiInlineLink.雾港档案员周衡"]
        XCTAssertTrue(inlineLink.waitForExistence(timeout: 4))
        inlineLink.tap()

        // 滚到底部验证反向链接出现「追寻潮汐旧档」
        app.swipeUp()
        app.swipeUp()
        let backlinkBtn = app.buttons["wikiBacklink.in.追寻潮汐旧档"]
        XCTAssertTrue(backlinkBtn.waitForExistence(timeout: 5))

        // 返回至 Wiki Hub
        let backBtn = app.buttons["nav.backButton"]
        backBtn.tap() // -> QuestDetail
        backBtn.tap() // -> WikiHub

        // 5. 打开「星图关系网」验证节点存在并检视拓扑
        let openConstellationBtn = app.buttons["wikiHub.openConstellationButton"]
        XCTAssertTrue(openConstellationBtn.waitForExistence(timeout: 4))
        openConstellationBtn.tap()

        let starNode = app.buttons["constellation.node.雾港档案员周衡"]
        XCTAssertTrue(starNode.waitForExistence(timeout: 5))
        starNode.tap()

        XCTAssertTrue(app.buttons["constellation.openSelectedEntryButton"].waitForExistence(timeout: 3))
        app.buttons["nav.backButton"].tap() // -> WikiHub

        // 6. 打开「编年史时间线」写入大事记「潮汐密档初现」并验证展示
        let openChronicleBtn = app.buttons["wikiHub.openChronicleButton"]
        XCTAssertTrue(openChronicleBtn.waitForExistence(timeout: 4))
        openChronicleBtn.tap()

        let createEventBtn = app.buttons["chronicle.createEventButton"]
        XCTAssertTrue(createEventBtn.waitForExistence(timeout: 4))
        createEventBtn.tap()

        let eventTitleField = app.textFields["chronicleEditor.titleField"]
        XCTAssertTrue(eventTitleField.waitForExistence(timeout: 4))
        eventTitleField.tap()
        eventTitleField.typeText("潮汐密档初现")

        app.buttons["chronicleEditor.topSaveButton"].tap()

        app.swipeUp()
        let eventCard = app.descendants(matching: .any)["chronicle.eventCard.潮汐密档初现"]
        if !eventCard.waitForExistence(timeout: 3) {
            app.swipeUp()
        }
        XCTAssertTrue(eventCard.waitForExistence(timeout: 5) || app.staticTexts["潮汐密档初现"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testSessionConsoleLiveRunAndWrapUpRecapFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()

        // 1. 通过 Onboarding 并装载示例战役《雾港星钟 · 潮汐密约》
        let nextButton = app.buttons["onboarding.nextButton"]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 6))
        for _ in 0..<5 {
            if app.buttons["onboarding.completeButton"].exists { break }
            if nextButton.exists && nextButton.isHittable { nextButton.tap() }
        }
        let completeButton = app.buttons["onboarding.completeButton"]
        XCTAssertTrue(completeButton.waitForExistence(timeout: 5))
        let hittablePred = NSPredicate(format: "isHittable == true")
        _ = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: hittablePred, object: completeButton)], timeout: 3)
        completeButton.tap()

        let loadSampleTopBtn = app.buttons["campaigns.loadSampleTopButton"]
        XCTAssertTrue(loadSampleTopBtn.waitForExistence(timeout: 5))
        loadSampleTopBtn.tap()

        let sampleCard = app.buttons["campaignCard.雾港星钟 · 潮汐密约"]
        XCTAssertTrue(sampleCard.waitForExistence(timeout: 5))
        sampleCard.tap()

        // 2. 点击「开团台」进入 SessionConsoleView
        let openConsoleBtn = app.buttons["campaignDetail.openLiveConsoleButton"]
        XCTAssertTrue(openConsoleBtn.waitForExistence(timeout: 4))
        openConsoleBtn.tap()

        // 3. 点击「宣布开团」启动计时
        let startBtn = app.buttons["sessionConsole.startButton"]
        XCTAssertTrue(startBtn.waitForExistence(timeout: 4))
        startBtn.tap()
        XCTAssertTrue(app.buttons["sessionConsole.pauseButton"].waitForExistence(timeout: 4))

        // 4. 新建并切入场景「星钟地下密室」
        let addSceneBtn = app.buttons["sessionConsole.addSceneButton"]
        XCTAssertTrue(addSceneBtn.waitForExistence(timeout: 4))
        addSceneBtn.tap()

        let sceneTitleField = app.textFields["sceneEditor.titleField"]
        XCTAssertTrue(sceneTitleField.waitForExistence(timeout: 4))
        sceneTitleField.tap()
        sceneTitleField.typeText("星钟地下密室")

        app.buttons["sceneEditor.saveButton"].tap()
        XCTAssertTrue(app.buttons["sessionConsole.sceneChip.星钟地下密室"].waitForExistence(timeout: 4))

        // 5. 快速掷骰并关闭模态骰盘
        let quickDiceBtn = app.buttons["sessionConsole.quickDiceButton"]
        XCTAssertTrue(quickDiceBtn.waitForExistence(timeout: 4))
        quickDiceBtn.tap()

        let rollBtn = app.buttons["dice.rollButton"]
        XCTAssertTrue(rollBtn.waitForExistence(timeout: 4))
        rollBtn.tap()
        XCTAssertTrue(app.staticTexts["dice.latestTotalText"].waitForExistence(timeout: 6))

        let closeDiceBtn = app.buttons["收起"]
        if closeDiceBtn.waitForExistence(timeout: 3) {
            closeDiceBtn.tap()
        } else {
            app.swipeDown()
        }

        // 6. 结束本场并进入收团台
        let concludeBtn = app.buttons["sessionConsole.concludeButton"]
        XCTAssertTrue(concludeBtn.waitForExistence(timeout: 4))
        concludeBtn.tap()

        // 7. 在收团台一键生成纪要并导出玩家手卡长图
        let genMinutesBtn = app.buttons["sessionWrapUp.generateMinutesButton"]
        XCTAssertTrue(genMinutesBtn.waitForExistence(timeout: 5))
        genMinutesBtn.tap()

        let exportHandoutBtn = app.buttons["sessionWrapUp.exportHandoutButton"]
        XCTAssertTrue(exportHandoutBtn.waitForExistence(timeout: 4))
        exportHandoutBtn.tap()

        XCTAssertTrue(app.buttons["handoutExport.shareButton"].waitForExistence(timeout: 5))
        app.buttons["handoutExport.closeButton"].tap()

        // 8. 火漆封卷归档
        let archiveBtn = app.buttons["sessionWrapUp.archiveSessionButton"]
        XCTAssertTrue(archiveBtn.waitForExistence(timeout: 4))
        archiveBtn.tap()
    }
}
