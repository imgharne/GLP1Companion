import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var ads: AdManager
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var purchases: PurchaseManager
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            screen(TodayView()).tabItem { Label("Today", systemImage: "sun.max.fill") }.tag(0)
            screen(JourneyView()).tabItem { Label("Progress", systemImage: "chart.xyaxis.line") }.tag(1)
            screen(GuideView()).tabItem { Label("Guide", systemImage: "book.fill") }.tag(2)
            screen(SettingsView()).tabItem { Label("Settings", systemImage: "gearshape.fill") }.tag(3)
        }
        .onChange(of: tab) { _, _ in ads.trigger(.navigation) }
        .gateHost(.root)
        .onChange(of: ads.showUpsell) { _, show in
            if show { ads.showUpsell = false; if !purchases.isPremium { gate.showPaywall = true } }
        }
        .onAppear {
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-tab"), i + 1 < a.count, let t = Int(a[i + 1]) { tab = t }
            if a.contains("-showPaywall") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { gate.showPaywall = true } }
        }
    }

    private func screen<V: View>(_ v: V) -> some View {
        v.safeAreaInset(edge: .bottom, spacing: 0) { BannerAdView().padding(.bottom, 2) }
    }
}
