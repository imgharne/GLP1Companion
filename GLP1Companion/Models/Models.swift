import Foundation

/// GLP-1 medication. Brand names appear only as the user's own selection.
enum Medication: String, Codable, CaseIterable, Identifiable {
    case semaglutideInjection, tirzepatide, semaglutideOral, liraglutide, other
    var id: String { rawValue }
    var title: String {
        switch self {
        case .semaglutideInjection: return L("Semaglutide injection")
        case .tirzepatide: return L("Tirzepatide injection")
        case .semaglutideOral: return L("Semaglutide tablet")
        case .liraglutide: return L("Liraglutide injection")
        case .other: return L("Other GLP-1")
        }
    }
    var brands: String {
        switch self {
        case .semaglutideInjection: return "Ozempic®, Wegovy®"
        case .tirzepatide: return "Mounjaro®, Zepbound®"
        case .semaglutideOral: return "Rybelsus®, Wegovy® pill"
        case .liraglutide: return "Saxenda®, Victoza®"
        case .other: return L("Compounded or other")
        }
    }
    var isDaily: Bool { self == .semaglutideOral || self == .liraglutide }
    var isInjection: Bool { self != .semaglutideOral }
    /// Common dose steps (mg), for quick picking only.
    var doses: [Double] {
        switch self {
        case .semaglutideInjection: return [0.25, 0.5, 1, 1.7, 2, 2.4]
        case .tirzepatide: return [2.5, 5, 7.5, 10, 12.5, 15]
        case .semaglutideOral: return [3, 7, 14, 25]
        case .liraglutide: return [0.6, 1.2, 1.8, 2.4, 3]
        case .other: return [0.25, 0.5, 1, 2, 2.5, 5]
        }
    }
}

enum Site: String, Codable, CaseIterable, Identifiable {
    case bellyLeft, bellyRight, thighLeft, thighRight, armLeft, armRight
    var id: String { rawValue }
    var title: String {
        switch self {
        case .bellyLeft: return L("Belly, left"); case .bellyRight: return L("Belly, right")
        case .thighLeft: return L("Thigh, left"); case .thighRight: return L("Thigh, right")
        case .armLeft: return L("Arm, left"); case .armRight: return L("Arm, right")
        }
    }
    /// Position on the body map (0…1).
    var point: CGPoint {
        switch self {
        case .bellyLeft: return CGPoint(x: 0.42, y: 0.43); case .bellyRight: return CGPoint(x: 0.58, y: 0.43)
        case .thighLeft: return CGPoint(x: 0.41, y: 0.66); case .thighRight: return CGPoint(x: 0.59, y: 0.66)
        case .armLeft: return CGPoint(x: 0.24, y: 0.33); case .armRight: return CGPoint(x: 0.76, y: 0.33)
        }
    }
}

struct Shot: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var dose: Double
    var site: Site?
    var note = ""
}

/// Common side effects (educational wording in the Guide).
enum SideEffect: String, Codable, CaseIterable, Identifiable {
    case nausea, constipation, diarrhea, fatigue, heartburn, headache, bloating, vomiting, sulfurBurps, dizziness, injectionSite, hairShedding
    var id: String { rawValue }
    var title: String {
        switch self {
        case .nausea: return L("Nausea"); case .constipation: return L("Constipation"); case .diarrhea: return L("Diarrhea")
        case .fatigue: return L("Fatigue"); case .heartburn: return L("Heartburn"); case .headache: return L("Headache")
        case .bloating: return L("Bloating"); case .vomiting: return L("Vomiting"); case .sulfurBurps: return L("Sulfur burps")
        case .dizziness: return L("Dizziness"); case .injectionSite: return L("Injection site"); case .hairShedding: return L("Hair shedding")
        }
    }
    var emoji: String {
        switch self {
        case .nausea: return "🤢"; case .constipation: return "🧱"; case .diarrhea: return "🚽"; case .fatigue: return "🪫"
        case .heartburn: return "🔥"; case .headache: return "🤕"; case .bloating: return "🎈"; case .vomiting: return "🤮"
        case .sulfurBurps: return "🥚"; case .dizziness: return "💫"; case .injectionSite: return "📍"; case .hairShedding: return "💇‍♀️"
        }
    }
    static let quick: [SideEffect] = [.nausea, .constipation, .fatigue, .heartburn, .diarrhea, .headache]
}

struct DayLog: Codable, Equatable {
    var weight: Double?            // stored in kg
    var protein: Double = 0        // grams
    var water: Int = 0             // glasses (250 ml / 8 oz)
    var effects: [SideEffect: Int] = [:]
    var foodNoise: Int?            // 0 quiet … 4 loud
    var appetite: Int?             // 0 none … 4 very hungry
    var note = ""
    var isEmpty: Bool { weight == nil && protein == 0 && water == 0 && effects.isEmpty && foodNoise == nil && appetite == nil && note.isEmpty }
}

enum Units: String, Codable { case lb, kg }

struct Profile: Codable, Equatable {
    var name = ""
    var medication: Medication = .semaglutideInjection
    var dose: Double = 0.25
    var shotWeekday = 2                // 1 = Sunday … 7 = Saturday
    var units: Units = Locale.current.measurementSystem == .us ? .lb : .kg
    var startWeight: Double = 100      // kg
    var goalWeight: Double = 80        // kg
    var startDate = Date()
    var heightCm: Double = 168
    var proteinGoal: Double = 100      // g
    var waterGoal = 8                  // glasses
}

extension Double {
    func w(_ u: Units) -> Double { u == .lb ? self * 2.20462 : self }
    func fromUnits(_ u: Units) -> Double { u == .lb ? self / 2.20462 : self }
}
func fmtWeight(_ kg: Double, _ u: Units, decimals: Int = 1) -> String {
    String(format: "%.\(decimals)f %@", kg.w(u), u == .lb ? L("lb") : L("kg"))
}
func fmtDose(_ d: Double) -> String {
    let s = d.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", d) : String(format: "%g", d)
    return s + " " + L("mg")
}
