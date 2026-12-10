import SwiftUI
import RevenueCat

struct PaywallView: View {
    enum Context { case onboarding, feature }
    var context: Context = .feature

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var purchases: PurchaseManager
    @EnvironmentObject var ads: AdManager
    @State private var selected: Package?

    private var features: [(String, String)] { AppConfig.premiumFeatures }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Theme.bgGradient.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    Image(systemName: AppConfig.paywallIcon).font(.system(size: 64)).foregroundStyle(Theme.gradient).padding(.top, 36)
                    Text(LocalizedStringKey(AppConfig.paywallTitle)).font(.system(.largeTitle, design: .serif).bold())
                        .multilineTextAlignment(.center)
                    Text(LocalizedStringKey(AppConfig.paywallSubtitle))
                        .multilineTextAlignment(.center).foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(features, id: \.1) { f in
                            HStack(spacing: 12) {
                                Image(systemName: f.0).foregroundStyle(Theme.primary).frame(width: 26)
                                Text(LocalizedStringKey(f.1))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).card()

                    if (selected ?? purchases.packages.first)?.trialText != nil || demoPlans { TrialTimeline() }

                    if demoPlans {
                        DemoPlanRow(title: "Yearly", price: AppConfig.demoYearly.0, sub: "3-day free trial", perWeek: AppConfig.demoYearly.1, selected: true)
                        DemoPlanRow(title: LocalizedStringKey(AppConfig.demoShort.0), price: AppConfig.demoShort.1, sub: nil, perWeek: nil, selected: false)
                    } else if purchases.packages.isEmpty {
                        VStack(spacing: 8) {
                            if purchases.isLoading { ProgressView() }
                            Text(PurchaseManager.hasValidKey ? "Loading plans…" : "Plans unavailable – RevenueCat key not set.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }.padding()
                    } else {
                        ForEach(purchases.packages, id: \.identifier) { pkg in
                            PackageRow(package: pkg, isSelected: selected?.identifier == pkg.identifier) { selected = pkg }
                        }
                    }

                    PrimaryButton(title: demoPlans ? "Start my free trial" : selectedCTA) {
                        guard let p = selected ?? purchases.packages.first else { return }
                        Task { if await purchases.purchase(p) { dismiss() } }
                    }
                    .disabled(!demoPlans && (purchases.packages.isEmpty || purchases.isLoading))
                    .opacity(!demoPlans && purchases.packages.isEmpty ? 0.5 : 1)

                    Text("Cancel anytime in Settings. Subscription renews automatically unless cancelled at least 24 hours before the end of the period.")
                        .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    HStack(spacing: 18) {
                        Button("Restore") { Task { await purchases.restore(); if purchases.isPremium { dismiss() } } }
                        Link("Terms", destination: AppConfig.termsURL)
                        Link("Privacy", destination: AppConfig.privacyURL)
                    }
                    .font(.footnote)
                    #if DEBUG
                    Button("Debug: toggle premium") { purchases.debugTogglePremium(); dismiss() }.font(.caption)
                    #endif
                }
                .padding(24)
            }
            Button {
                dismiss()
                if context == .feature && !purchases.isPremium {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { ads.trigger(.paywallClosed) }
                }
            } label: {
                Image(systemName: "xmark").font(.headline).padding(10).background(.ultraThinMaterial).clipShape(Circle())
            }
            .padding()
        }
        .task {
            if purchases.packages.isEmpty { await purchases.loadOfferings() }
            selected = selected ?? purchases.packages.first
        }
        .alert(L("Notice"), isPresented: Binding(get: { purchases.errorMessage != nil && !demoPlans }, set: { if !$0 { purchases.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(purchases.errorMessage ?? "") }
    }

    /// Screenshot mode (-demoData) shows static plans when the store has no products yet.
    private var demoPlans: Bool { purchases.packages.isEmpty && ProcessInfo.processInfo.arguments.contains("-demoData") }

    private var selectedCTA: LocalizedStringKey {
        let p = selected ?? purchases.packages.first
        return p?.trialText != nil ? "Start my free trial" : "Continue"
    }
}

private struct DemoPlanRow: View {
    let title: LocalizedStringKey; let price: String; let sub: LocalizedStringKey?; let perWeek: String?; let selected: Bool
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title).font(.headline)
                    if perWeek != nil {
                        Text("BEST VALUE").font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Theme.primary).foregroundStyle(Theme.background).clipShape(Capsule())
                    }
                }
                if let sub { Text(sub).font(.caption).foregroundStyle(Theme.primary) }
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text(price).font(.headline)
                if let perWeek { Text(String(format: L("only %@ / week"), perWeek)).font(.caption).foregroundStyle(Theme.primary) }
            }
        }
        .padding(16).background(Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(selected ? Theme.primary : .clear, lineWidth: 2.5))
    }
}

private struct PackageRow: View {
    let package: Package
    let isSelected: Bool
    let tap: () -> Void
    var body: some View {
        Button(action: tap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(package.periodLabel).font(.headline)
                        if package.packageType == .annual {
                            Text("BEST VALUE").font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Theme.primary).foregroundStyle(Theme.background).clipShape(Capsule())
                        }
                    }
                    if let t = package.trialText { Text(t).font(.caption).foregroundStyle(Theme.primary) }
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text(package.localizedPriceString).font(.headline)
                    if package.packageType == .annual, let w = package.storeProduct.localizedPricePerWeek {
                        Text(String(format: L("only %@ / week"), w)).font(.caption).foregroundStyle(Theme.primary)
                    }
                }
            }
            .padding(16)
            .background(Theme.cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(isSelected ? Theme.primary : .clear, lineWidth: 2.5))
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
    }
}


/// "How your free trial works" – reduces trial anxiety and lifts conversion.
private struct TrialTimeline: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            step("lock.open.fill", "Today", "Get instant access to everything.", true)
            step("bell.fill", "Day 2", "We remind you before your trial ends.", true)
            step("star.fill", "Day 3", "Your subscription starts. Cancel anytime before.", false)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
    private func step(_ icon: String, _ title: LocalizedStringKey, _ text: LocalizedStringKey, _ line: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Image(systemName: icon).font(.caption).foregroundStyle(Theme.ink).frame(width: 28, height: 28).background(Theme.gradient).clipShape(Circle())
                if line { Rectangle().fill(Theme.primary.opacity(0.4)).frame(width: 2, height: 22) }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.bold())
                Text(text).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
