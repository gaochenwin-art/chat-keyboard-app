import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            GenerateView()
                .tabItem { Label("生成", systemImage: "text.bubble") }
            StylesView()
                .tabItem { Label("风格", systemImage: "wand.and.stars") }
            HistoryView()
                .tabItem { Label("历史", systemImage: "clock.arrow.circlepath") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape") }
            GuideView()
                .tabItem { Label("说明", systemImage: "questionmark.circle") }
        }
        .tint(.pink)
    }
}
