import SwiftUI

enum Theme {
    static let primary   = Color.accentColor                                   // aqua
    static let secondary = Color(red: 0.55, green: 0.92, blue: 0.70)            // mint
    static let violet    = Color(red: 0.48, green: 0.45, blue: 1.0)
    static let gradient  = LinearGradient(colors: [primary, secondary], startPoint: .leading, endPoint: .trailing)
    static let hero      = LinearGradient(colors: [violet, primary, secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let background = Color(red: 0.04, green: 0.07, blue: 0.12)
    static let cardColor = Color(red: 0.09, green: 0.14, blue: 0.21)
    static let bgGradient = LinearGradient(colors: [Color(red: 0.07, green: 0.16, blue: 0.25), background], startPoint: .top, endPoint: .bottom)
    /// Severity colors 1–3.
    static func level(_ v: Int) -> Color {
        switch v { case 1: return Color(red: 1.0, green: 0.82, blue: 0.40); case 2: return Color(red: 1.0, green: 0.58, blue: 0.35); case 3: return Color(red: 0.98, green: 0.35, blue: 0.42); default: return .white.opacity(0.12) }
    }
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(16)
            .background(Theme.cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
extension View { func card() -> some View { modifier(CardStyle()) } }

struct PrimaryButton: View {
    let title: LocalizedStringKey
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title).fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Theme.background).background(Theme.gradient).clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct PremiumBadge: View {
    var body: some View {
        Image(systemName: "crown.fill").font(.system(size: 9, weight: .bold))
            .padding(4).background(Theme.gradient).foregroundStyle(Theme.background).clipShape(Circle())
    }
}

/// Animated hero symbol (spins for fans, pulses otherwise) used in the player and on the home screen.
struct SpinningFan: View {
    var spinning: Bool
    var speed: Double = 1
    var size: CGFloat = 120
    var icon: String = AppConfig.heroIcon
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !spinning)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Image(systemName: icon)
                .font(.system(size: size * 0.8))
                .foregroundStyle(Theme.gradient)
                .rotationEffect(.degrees(spinning && AppConfig.heroRotates ? (t * 360 * 1.6 * speed).truncatingRemainder(dividingBy: 360) : 0))
                .scaleEffect(spinning && !AppConfig.heroRotates ? 1 + 0.06 * sin(t * 2.4) : 1)
        }
        .frame(width: size * 1.25, height: size * 1.25)
        .background(Circle().fill(Theme.primary.opacity(0.08)))
        .overlay(Circle().stroke(Theme.primary.opacity(0.25), lineWidth: 2))
    }
}

/// Localize a runtime string through Localizable.strings.
func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
