//
//  LoomTableApp.swift
//  LoomTable
//
//  【职责说明】：「织局 LoomTable」iOS 应用入口，负责解析启动环境参数、挂载组合根容器及注入主题工厂。
//  【设计模式】：组合根启动入口 (Application Entry Point)。
//  【设计原则】：遵循依赖倒置原则 (DIP) 与单一职责原则 (SRP)。
//

import SwiftData
import SwiftUI

/// 【职责说明】：SwiftUI `@main` 应用主体。
/// 【设计模式】：应用入口组装器。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@main
public struct LoomTableApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var container: AppContainer

    public init() {
        let args = ProcessInfo.processInfo.arguments
        let isUITesting = args.contains("--uitesting")
        let skipOnboarding = args.contains("--skip-onboarding")
        let mode: AppEnvironmentMode = isUITesting ? .inMemoryTesting : .production
        self._container = State(initialValue: AppContainer(
            environmentMode: mode,
            skipOnboardingOverride: skipOnboarding
        ))
    }

    public var body: some Scene {
        WindowGroup {
            LoomTableRootView(container: container)
                .onOpenURL { url in
                    container.handleIncomingURL(url)
                }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                container.syncCompanionEcosystem()
            }
        }
    }
}

/// 【职责说明】：应用根切换视图，直接监听 `AppContainer.hasCompletedOnboarding` 与主题变更并稳定重绘子树。
/// 【设计模式】：根视图协调器。
/// 【设计原则】：遵循单一职责原则 (SRP)。
private struct LoomTableRootView: View {
    @Bindable var container: AppContainer

    var body: some View {
        Group {
            if container.hasCompletedOnboarding {
                MainShellView(container: container)
            } else {
                OnboardingFlowView(container: container)
            }
        }
        .environment(\.arcaneTheme, container.themeManager.theme)
        .preferredColorScheme(container.themeManager.theme.colorScheme)
    }
}
