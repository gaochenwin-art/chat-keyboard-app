import SwiftUI

@main
struct ChatKeyboardApp: App {
    @StateObject private var store = SharedStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
