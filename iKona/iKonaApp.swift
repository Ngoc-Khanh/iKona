//
//  iKonaApp.swift
//  iKona
//
//  Created by Ngoc Khanh on 12/12/26.
//

import IKonaPresentation
import SwiftUI

/// Scenes only. The object graph is built by `AppDelegate` through `AppContainer`.
@main
struct iKonaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("iKona", image: "MenuBarLeaf") {
            MenuBarContentView(
                viewModel: appDelegate.menuBarViewModel,
                extraItems: appDelegate.menuBarItems,
                activateApp: appDelegate.activateApp,
                quit: appDelegate.quit
            )
        }
        Settings {
            SettingsRootView(panes: appDelegate.settingsPanes)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(SettingsRootView.defaultSize)
    }
}
