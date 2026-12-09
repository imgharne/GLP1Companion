import Foundation

enum AppConfig {
    static let displayName = "GLP-1 Companion"
    /// RevenueCat → project → API keys → public App Store key (appl_…)
    static let revenueCatAPIKey = "appl_uhTkXjToaKzUhqFumkQpqHOiVrs"
    static let entitlementID = "premium"

    static let privacyURL = URL(string: "https://www.bymgh.com/privacy")!   // ⚠️ replace with your privacy policy page
    static let termsURL   = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportURL = URL(string: "https://www.bymgh.com/")!
    static let appStoreID = "6845223578"   // ⚠️ App Store Connect Apple ID, for the "Rate" link

    static let heroIcon = "sparkles"
    static let heroRotates = false

    // UsageLimiter (only rewarded unlocks are used)
    static let freeActionsPerDay = 0
    static let maxAdBonusPerDay = 6
    /// Free history in charts (days).
    static let freeHistoryDays = 30

    // Paywall
    static let paywallIcon = "syringe.fill"
    static let paywallTitle = "Get the most from every dose"
    static let paywallSubtitle = "A report for your prescriber, your side-effect pattern, every guide and your whole journey. No ads."
    static let demoYearly = ("$39.99", "$0.77")
    static let demoShort = ("Weekly", "$4.99")

    static let premiumFeatures: [(String, String)] = [
        ("doc.text.fill", "Report for your prescriber"),
        ("waveform.path.ecg", "See when side effects peak"),
        ("chart.xyaxis.line", "Your whole weight journey"),
        ("book.fill", "All guides: shot days, plateaus, alcohol"),
        ("bell.badge.fill", "Shot-day & daily reminders"),
        ("nosign", "No ads"),
    ]
}

/// AdMob unit IDs: Google test IDs in DEBUG, your real IDs in release.
enum AdUnitIDs {
    #if DEBUG
    static let banner       = "ca-app-pub-3940256099942544/2934735716"
    static let interstitial = "ca-app-pub-3940256099942544/4411468910"
    static let rewarded     = "ca-app-pub-3940256099942544/1712485313"
    static let appOpen      = "ca-app-pub-3940256099942544/5575463023"
    #else
    // ⚠️ Create the AdMob app + 4 units, then paste them here (and the app ID in Info.plist → GADApplicationIdentifier).
    static let banner       = ""
    static let interstitial = ""
    static let rewarded     = ""
    static let appOpen      = ""
    #endif
}
