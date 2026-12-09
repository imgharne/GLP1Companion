import Foundation
import Combine

/// Rewarded unlocks for today (premium sounds, extra mix layers, long timers).
@MainActor
final class UsageLimiter: ObservableObject {
    static let shared = UsageLimiter()
    @Published private(set) var usedToday = 0
    @Published private(set) var bonusToday = 0
    @Published private(set) var unlockedToday: Set<String> = []

    private let d = UserDefaults.standard
    private var todayKey: String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: Date())
    }
    private init() { reload() }

    private func reload() {
        usedToday = d.integer(forKey: "usage.used.\(todayKey)")
        bonusToday = d.integer(forKey: "usage.bonus.\(todayKey)")
        unlockedToday = Set(d.stringArray(forKey: "usage.unlocked.\(todayKey)") ?? [])
    }

    var remaining: Int { max(0, AppConfig.freeActionsPerDay + bonusToday - usedToday) }
    var canEarnBonus: Bool { bonusToday < AppConfig.maxAdBonusPerDay }

    func canUse(isPremium: Bool) -> Bool { reload(); return isPremium || remaining > 0 }
    func recordUse() { reload(); usedToday += 1; d.set(usedToday, forKey: "usage.used.\(todayKey)") }
    /// After a rewarded ad.
    func grantBonus() { reload(); bonusToday += 1; d.set(bonusToday, forKey: "usage.bonus.\(todayKey)") }

    /// Premium tone / length unlocked for today with a rewarded ad.
    func isUnlocked(_ id: String) -> Bool { unlockedToday.contains(id) }
    func unlock(_ id: String) { reload(); unlockedToday.insert(id); d.set(Array(unlockedToday), forKey: "usage.unlocked.\(todayKey)") }
}
