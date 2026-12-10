import SwiftUI
import AppTrackingTransparency

@main
struct GLP1App: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var purchases = PurchaseManager.shared
    @StateObject private var ads = AdManager.shared
    @StateObject private var usage = UsageLimiter.shared
    @StateObject private var store = Store.shared
    @StateObject private var gate = Gate.shared
    @StateObject private var reminders = ReminderManager.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // CI / screenshots: -skipOnboarding -premium -demoData -tab N -showPaywall -onboarding -step N -logShot -report -article ID
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-skipOnboarding") { UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding") }
        if args.contains("-onboarding") { UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding") }
        #if DEBUG
        if args.contains("-premium") && !PurchaseManager.shared.isPremium { PurchaseManager.shared.debugTogglePremium() }
        #endif
        if args.contains("-demoData") { Store.shared.loadDemo() }
    }

    private func askTracking() {
        let a = ProcessInfo.processInfo.arguments; guard !a.contains("-demoData"), !a.contains("-skipOnboarding") else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { ATTrackingManager.requestTrackingAuthorization { _ in } }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hasCompletedOnboarding { MainTabView() } else { OnboardingView() }
            }
            .environmentObject(purchases)
            .environmentObject(ads)
            .environmentObject(usage)
            .environmentObject(store)
            .environmentObject(gate)
            .environmentObject(reminders)
            .preferredColorScheme(.light).fontDesign(.serif).tint(Theme.primary)
            .tint(Theme.primary)
            .onChange(of: scenePhase) { _, phase in if phase == .active { ads.appBecameActive() } }
            .onChange(of: hasCompletedOnboarding) { _, done in if done { askTracking() } }
            .task { if hasCompletedOnboarding { askTracking() } }
        }
    }
}
