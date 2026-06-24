import SwiftUI

@main
struct AtelierApp: App {
    @StateObject private var store = AtelierStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .frame(minWidth: 1000, minHeight: 680)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unifiedCompact)
        .defaultSize(width: 1240, height: 820)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandGroup(after: .appInfo) {
                Button(Loc.t("Réglages…", "Settings…")) {
                    store.showSettings = true
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}
