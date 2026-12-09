import SwiftUI
import UIKit
import Combine
import GoogleMobileAds

enum AdMobConfiguration {
    static var hasApplicationIdentifier: Bool {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "GADApplicationIdentifier") as? String else { return false }
        return !id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

@MainActor
final class AdManager: NSObject, ObservableObject {
    static let shared = AdManager()

    @Published var isRewardedReady = false
    /// Set after an interstitial closes: the UI shows the paywall ("Remove ads").
    @Published var showUpsell = false

    private var interstitialAd: InterstitialAd?
    private var rewardedAd: RewardedAd?
    private var appOpenAd: AppOpenAd?
    private var started = false
    private var rewardDelegate: RewardDelegate?
    private var interstitialDelegate: InterstitialDelegate?

    // Frequency caps (keep within AdMob policy: natural breaks only, no back-to-back ads)
    private var lastFullScreenAd = Date.distantPast
    private let interstitialCooldown: TimeInterval = 90
    private let appOpenCooldown: TimeInterval = 4 * 60
    private let launchDate = Date()
    private var coldStartShown = false
    private var soundStarts = 0
    private var categoryCount = 0
    private var lastAppOpen = Date.distantPast
    private var interstitialsShown = 0
    private var navigationCount = 0

    /// Return true to block app-open ads (sound playing at night: the user is falling asleep).
    var isQuietTime: () -> Bool = { false }

    private override init() { super.init() }

    var adsEnabled: Bool { AdMobConfiguration.hasApplicationIdentifier && !PurchaseManager.shared.isPremium }

    func startLoadingAds() {
        guard AdMobConfiguration.hasApplicationIdentifier, !started else { return }
        started = true
        loadInterstitial()
        loadRewarded()
        loadAppOpen()
    }

    // MARK: Interstitial
    func loadInterstitial() {
        guard !AdUnitIDs.interstitial.isEmpty else { return }
        InterstitialAd.load(with: AdUnitIDs.interstitial, request: Request()) { [weak self] ad, error in
            Task { @MainActor in
                if let error { print("Interstitial failed: \(error.localizedDescription)"); return }
                self?.interstitialAd = ad
            }
        }
    }

    /// Natural break points. Every call is a chance to show an interstitial (subject to the cooldown).
    /// `then` runs after the ad closes (or right away when no ad is shown), so sound never starts under an ad.
    enum Placement { case soundStarted, mixLoaded, category, sheetClosed, paywallClosed, navigation }

    func trigger(_ placement: Placement, then: @escaping () -> Void = {}) {
        guard adsEnabled else { then(); return }
        switch placement {
        case .soundStarted:
            soundStarts += 1
            guard soundStarts >= 2, soundStarts % 2 == 0 else { then(); return }   // every 2nd sound started
        case .category:
            categoryCount += 1
            guard categoryCount % 3 == 0 else { then(); return }                    // every 3rd category switch
        case .navigation:
            navigationCount += 1
            guard navigationCount % 3 == 0 else { then(); return }                  // every 3rd tab change
        default: break
        }
        showInterstitial(then: then)
    }

    private func showInterstitial(then: @escaping () -> Void = {}) {
        guard Date().timeIntervalSince(lastFullScreenAd) > interstitialCooldown,
              let ad = interstitialAd, let vc = UIApplication.topViewController else {
            if interstitialAd == nil { loadInterstitial() }
            then()
            return
        }
        let d = InterstitialDelegate { [weak self] in
            Task { @MainActor in
                then()
                guard let self else { return }
                self.interstitialDelegate = nil
                self.interstitialsShown += 1
                // After every 2nd interstitial, offer the ad-free Premium.
                if self.interstitialsShown % 2 == 0 { self.showUpsell = true }
            }
        }
        interstitialDelegate = d
        ad.fullScreenContentDelegate = d
        ad.present(from: vc)
        lastFullScreenAd = Date()
        interstitialAd = nil
        loadInterstitial()
    }

    // MARK: App Open (on return to the app)
    func loadAppOpen() {
        guard !AdUnitIDs.appOpen.isEmpty else { return }
        AppOpenAd.load(with: AdUnitIDs.appOpen, request: Request()) { [weak self] ad, error in
            Task { @MainActor in
                if let error { print("AppOpen failed: \(error.localizedDescription)"); return }
                self?.appOpenAd = ad
                // Cold start: show it once if it loads within a few seconds of launch.
                if let self, !self.coldStartShown, Date().timeIntervalSince(self.launchDate) < 6 { self.coldStartShown = true; self.appBecameActive() }
            }
        }
    }

    func appBecameActive() {
        guard adsEnabled, !AdUnitIDs.appOpen.isEmpty, !isQuietTime(), UserDefaults.standard.bool(forKey: "hasCompletedOnboarding"),
              Date().timeIntervalSince(lastAppOpen) > appOpenCooldown,
              Date().timeIntervalSince(lastFullScreenAd) > interstitialCooldown else { return }
        guard let ad = appOpenAd, let vc = UIApplication.topViewController, vc.presentedViewController == nil else {
            if appOpenAd == nil { loadAppOpen() }
            return
        }
        lastAppOpen = Date(); lastFullScreenAd = Date()
        ad.present(from: vc)
        appOpenAd = nil
        loadAppOpen()
    }

    // MARK: Rewarded
    func loadRewarded() {
        guard !AdUnitIDs.rewarded.isEmpty else { return }
        RewardedAd.load(with: AdUnitIDs.rewarded, request: Request()) { [weak self] ad, error in
            Task { @MainActor in
                if let error { print("Rewarded failed: \(error.localizedDescription)"); self?.isRewardedReady = false; return }
                self?.rewardedAd = ad
                self?.isRewardedReady = ad != nil
            }
        }
    }

    /// Shows a rewarded ad; completion(true) only if the reward was earned.
    func showRewarded(completion: @escaping (Bool) -> Void) {
        guard let ad = rewardedAd, let vc = UIApplication.topViewController else {
            loadRewarded(); completion(false); return
        }
        let delegate = RewardDelegate { [weak self] earned in
            Task { @MainActor in
                self?.rewardDelegate = nil
                completion(earned)
            }
        }
        rewardDelegate = delegate
        ad.fullScreenContentDelegate = delegate
        ad.present(from: vc) { delegate.earned = true }
        lastFullScreenAd = Date()
        rewardedAd = nil
        isRewardedReady = false
        loadRewarded()
    }
}

private final class RewardDelegate: NSObject, FullScreenContentDelegate {
    var earned = false
    private let done: (Bool) -> Void
    private var finished = false
    init(done: @escaping (Bool) -> Void) { self.done = done }
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) { finish() }
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) { finish() }
    private func finish() { guard !finished else { return }; finished = true; done(earned) }
}

private final class InterstitialDelegate: NSObject, FullScreenContentDelegate {
    private let dismissed: () -> Void
    private var done = false
    init(dismissed: @escaping () -> Void) { self.dismissed = dismissed }
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) { finish() }
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) { finish() }
    private func finish() { guard !done else { return }; done = true; dismissed() }
}

extension UIApplication {
    static var topViewController: UIViewController? {
        var vc = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }.first
        while let presented = vc?.presentedViewController { vc = presented }
        return vc
    }
}

/// Banner shown to free users only.
struct BannerAdView: View {
    @EnvironmentObject var purchases: PurchaseManager
    /// Adaptive banner (higher fill and eCPM than the fixed 320x50), capped to keep it compact on iPad.
    static var width: CGFloat { min(UIScreen.main.bounds.width - 16, 420) }
    var body: some View {
        if !purchases.isPremium && AdMobConfiguration.hasApplicationIdentifier && !AdUnitIDs.banner.isEmpty {
            let size = currentOrientationAnchoredAdaptiveBanner(width: Self.width).size
            BannerRepresentable(width: Self.width).frame(width: size.width, height: size.height).frame(maxWidth: .infinity)
        }
    }
}

private struct BannerRepresentable: UIViewRepresentable {
    let width: CGFloat
    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: currentOrientationAnchoredAdaptiveBanner(width: width))
        banner.adUnitID = AdUnitIDs.banner
        banner.rootViewController = UIApplication.topViewController
        banner.load(Request())
        return banner
    }
    func updateUIView(_ uiView: BannerView, context: Context) {}
}
