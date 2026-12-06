import SwiftUI

@main
struct XunJiPlusApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(store.appearanceMode.colorScheme)
        }
    }
}
