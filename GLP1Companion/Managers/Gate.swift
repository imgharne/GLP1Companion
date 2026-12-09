import SwiftUI
import Combine

/// Central place for "can the user do this?" + the unlock sheet / paywall.
@MainActor
final class Gate: ObservableObject {
    static let shared = Gate()

    enum Kind: String, Equatable { case history, report, patterns, guide }
    struct Request: Identifiable {
        let id = UUID()
        let kind: Kind
        let onUnlocked: () -> Void
    }
    enum Host { case root, sheet }

    @Published var request: Request?
    @Published var showPaywall = false
    @Published var host: Host = .root

    private var usage: UsageLimiter { .shared }
    var isPremium: Bool { PurchaseManager.shared.isPremium }
    func isUnlocked(_ k: Kind) -> Bool { isPremium || usage.isUnlocked(k.rawValue) }

    func require(_ k: Kind, _ action: @escaping () -> Void) {
        if isUnlocked(k) { action(); return }
        request = Request(kind: k) { [weak self] in self?.usage.unlock(k.rawValue); self?.objectWillChange.send(); action() }
    }
}

/// Presents the unlock sheet and paywall from the current host (root screen or the player).
struct GateHost: ViewModifier {
    @EnvironmentObject var gate: Gate
    let host: Gate.Host
    func body(content: Content) -> some View {
        content
            .sheet(item: Binding(get: { gate.host == host ? gate.request : nil }, set: { gate.request = $0 })) { req in
                UnlockSheet(kind: req.kind, onPremium: {
                    gate.request = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { gate.showPaywall = true }
                }, onUnlocked: {
                    gate.request = nil
                    req.onUnlocked()
                })
            }
            .fullScreenCover(isPresented: Binding(get: { gate.host == host && gate.showPaywall }, set: { gate.showPaywall = $0 })) {
                PaywallView()
            }
    }
}
extension View { func gateHost(_ host: Gate.Host) -> some View { modifier(GateHost(host: host)) } }
