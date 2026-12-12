import UserNotifications
import Foundation
import Combine

/// All local data, one JSON file.
@MainActor
final class Store: ObservableObject {
    static let shared = Store()

    @Published var profile = Profile() { didSet { save() } }
    @Published private(set) var shots: [Shot] = []
    @Published private(set) var days: [String: DayLog] = [:]

    private var url: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("glp1.json") }
    private struct Snap: Codable { var profile: Profile; var shots: [Shot]; var days: [String: DayLog] }
    private var loading = true

    private init() {
        if let d = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(Snap.self, from: d) { profile = s.profile; shots = s.shots; days = s.days }
        loading = false
    }
    /// Permanently erases everything stored on this device (profile, doses, logs, reminders, exports).
    func deleteAllData() {
        shots = []; days = [:]; profile = Profile()
        try? FileManager.default.removeItem(at: url)
        let tmp = FileManager.default.temporaryDirectory
        (try? FileManager.default.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil))?.forEach { try? FileManager.default.removeItem(at: $0) }
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        if let id = Bundle.main.bundleIdentifier { UserDefaults.standard.removePersistentDomain(forName: id) }
        UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding")
    }

    private func save() {
        guard !loading else { return }
        if let d = try? JSONEncoder().encode(Snap(profile: profile, shots: shots, days: days)) { try? d.write(to: url, options: .atomic) }
    }

    static let fmt: DateFormatter = { let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.dateFormat = "yyyy-MM-dd"; return f }()
    static func key(_ d: Date) -> String { fmt.string(from: d) }
    static func date(_ k: String) -> Date { fmt.date(from: k) ?? Date() }

    func log(_ d: Date = Date()) -> DayLog { days[Self.key(d)] ?? DayLog() }
    func set(_ l: DayLog, for d: Date = Date()) { days[Self.key(d)] = l.isEmpty ? nil : l; save() }
    func update(_ d: Date = Date(), _ f: (inout DayLog) -> Void) { var l = log(d); f(&l); set(l, for: d) }
    func toggle(_ e: SideEffect) { update { l in let v = ((l.effects[e] ?? 0) + 1) % 4; l.effects[e] = v == 0 ? nil : v } }

    // MARK: Shots
    func add(_ s: Shot) {
        shots.append(s); shots.sort { $0.date < $1.date }
        if s.dose != profile.dose { profile.dose = s.dose }
        save()
        ReminderManager.shared.reschedule()
    }
    func delete(_ s: Shot) { shots.removeAll { $0.id == s.id }; save() }
    var lastShot: Shot? { shots.last }
    /// Days between doses.
    var interval: Int { profile.medication.isDaily ? 1 : 7 }
    var nextShotDate: Date {
        let c = Calendar.current
        if let l = lastShot { return c.startOfDay(for: c.date(byAdding: .day, value: interval, to: l.date)!) }
        if profile.medication.isDaily { return c.startOfDay(for: Date()) }
        return c.nextDate(after: c.date(byAdding: .day, value: -1, to: Date())!, matching: DateComponents(weekday: profile.shotWeekday), matchingPolicy: .nextTime) ?? Date()
    }
    var daysUntilShot: Int { Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: nextShotDate).day ?? 0 }
    var daysSinceShot: Int? { lastShot.map { Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: $0.date), to: Calendar.current.startOfDay(for: Date())).day ?? 0 } }
    /// Next site in a simple rotation, avoiding the last 2 sites.
    var suggestedSite: Site {
        let recent = shots.suffix(2).compactMap(\.site)
        let order = Site.allCases
        guard let last = recent.last, let i = order.firstIndex(of: last) else { return .bellyLeft }
        for k in 1...order.count { let s = order[(i + k) % order.count]; if !recent.contains(s) { return s } }
        return .bellyLeft
    }

    // MARK: Weight
    var weights: [(Date, Double)] { days.compactMap { k, v in v.weight.map { (Self.date(k), $0) } }.sorted { $0.0 < $1.0 } }
    var currentWeight: Double { weights.last?.1 ?? profile.startWeight }
    var lost: Double { profile.startWeight - currentWeight }
    var progressToGoal: Double {
        let total = profile.startWeight - profile.goalWeight
        return total > 0 ? min(1, max(0, lost / total)) : 0
    }
    var bmi: Double { currentWeight / pow(profile.heightCm / 100, 2) }
    var percentLost: Double { profile.startWeight > 0 ? lost / profile.startWeight * 100 : 0 }
    var weeksOnMed: Int { max(0, Calendar.current.dateComponents([.weekOfYear], from: profile.startDate, to: Date()).weekOfYear ?? 0) }

    // MARK: Stats
    func range(_ n: Int) -> [(Date, DayLog?)] {
        let c = Calendar.current; let today = c.startOfDay(for: Date())
        return (0..<n).reversed().map { k in let d = c.date(byAdding: .day, value: -k, to: today)!; return (d, days[Self.key(d)]) }
    }
    var proteinStreak: Int {
        var n = 0; let c = Calendar.current; var d = c.startOfDay(for: Date())
        if log(d).protein < profile.proteinGoal { d = c.date(byAdding: .day, value: -1, to: d)! }
        while log(d).protein >= profile.proteinGoal { n += 1; d = c.date(byAdding: .day, value: -1, to: d)! }
        return n
    }
    /// Average side-effect intensity by day after the shot (0…6).
    func effectsByShotDay() -> [(Int, Double)] {
        var sum = [Int: Double](), cnt = [Int: Int]()
        for (k, l) in days {
            let d = Self.date(k)
            guard let s = shots.last(where: { $0.date <= d.addingTimeInterval(86_399) }) else { continue }
            let off = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: s.date), to: d).day ?? 0
            guard off >= 0 && off < 7 else { continue }
            sum[off, default: 0] += Double(l.effects.values.reduce(0, +)); cnt[off, default: 0] += 1
        }
        return (0..<7).map { i in (i, cnt[i].map { c in (sum[i] ?? 0) / Double(c) } ?? 0) }
    }
    /// Most frequent side effects over n days.
    func topEffects(_ n: Int = 30) -> [(SideEffect, Int)] {
        var c: [SideEffect: Int] = [:]
        for (_, l) in range(n) { for (e, _) in l?.effects ?? [:] { c[e, default: 0] += 1 } }
        return c.sorted { $0.value > $1.value }.map { ($0.key, $0.value) }
    }
    func avgProtein(_ n: Int) -> Double {
        let v = range(n).compactMap { $0.1?.protein }.filter { $0 > 0 }
        return v.isEmpty ? 0 : v.reduce(0, +) / Double(v.count)
    }

    // MARK: Demo (screenshots)
    func loadDemo() {
        loading = true
        let c = Calendar.current; let today = c.startOfDay(for: Date())
        let start = c.date(byAdding: .day, value: -84, to: today)!
        profile = Profile(name: "Jenna", medication: .tirzepatide, dose: 7.5, shotWeekday: c.component(.weekday, from: c.date(byAdding: .day, value: 2, to: today)!),
                          units: .lb, startWeight: 104.3, goalWeight: 77, startDate: start, heightCm: 165, proteinGoal: 100, waterGoal: 8)
        var ss: [Shot] = []; var dd: [String: DayLog] = [:]
        let doses: [Double] = [2.5, 2.5, 2.5, 2.5, 5, 5, 5, 5, 7.5, 7.5, 7.5, 7.5]
        for w in 0..<12 {
            let d = c.date(byAdding: .day, value: w * 7 + 2, to: start)!
            ss.append(Shot(date: c.date(bySettingHour: 19, minute: 30, second: 0, of: d)!, dose: doses[w], site: Site.allCases[w % 6]))
        }
        var wt = 104.3
        for k in 0...84 {
            let d = c.date(byAdding: .day, value: k, to: start)!
            var l = DayLog()
            wt -= 0.105 + Double((k * 37) % 11 - 5) * 0.018
            if k % 2 == 0 || k > 78 { l.weight = (wt * 10).rounded() / 10 }
            let sinceShot = (k - 2 + 70) % 7
            if sinceShot <= 2 && k % 3 != 1 { l.effects[.nausea] = sinceShot == 1 ? 2 : 1 }
            if k % 5 == 0 { l.effects[.constipation] = 1 }
            if sinceShot == 1 && k % 2 == 0 { l.effects[.fatigue] = 1 }
            l.protein = Double(70 + (k * 13) % 45); l.water = 5 + (k * 3) % 5
            l.foodNoise = max(0, 4 - k / 18); l.appetite = max(0, 3 - k / 25)
            dd[Self.key(d)] = l
        }
        dd[Self.key(today)] = DayLog(weight: (wt * 10).rounded() / 10, protein: 64, water: 5, effects: [.nausea: 1], foodNoise: 1, appetite: 1)
        shots = ss; days = dd
        loading = false
        save()
    }
}
