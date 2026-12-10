import SwiftUI

/// "Pharmacy label" identity: warm paper, ink outlines, flat print colours, hard offset shadows. No gradients.
enum Theme {
    static let paper     = Color(red: 0.953, green: 0.929, blue: 0.886)   // #F3EDE2
    static let ink       = Color(red: 0.114, green: 0.141, blue: 0.188)   // #1D2430
    static let primary   = Color(red: 0.851, green: 0.325, blue: 0.169)   // tomato #D9532B
    static let secondary = Color(red: 0.431, green: 0.608, blue: 0.482)   // sage
    static let butter    = Color(red: 0.957, green: 0.788, blue: 0.365)   // #F4C95D
    static let violet    = Color(red: 0.62, green: 0.71, blue: 0.86)      // powder blue
    static let gradient  = LinearGradient(colors: [primary, primary], startPoint: .leading, endPoint: .trailing)
    static let hero      = LinearGradient(colors: [butter, butter], startPoint: .top, endPoint: .bottom)
    static let background = paper
    static let cardColor = Color(red: 1.0, green: 0.992, blue: 0.973)
    static let bgGradient = LinearGradient(colors: [paper, paper], startPoint: .top, endPoint: .bottom)
    static func level(_ v: Int) -> Color {
        switch v { case 1: return butter; case 2: return Color(red: 0.95, green: 0.60, blue: 0.40); case 3: return primary; default: return ink.opacity(0.06) }
    }
}

/// Flat card with an ink outline and a hard, un-blurred offset shadow (printed-sticker look).
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(16)
            .background(Theme.cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.ink, lineWidth: 1.5))
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.ink).offset(x: 3, y: 4))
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
                Text(title).font(.system(.headline, design: .serif))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Theme.paper).background(Theme.primary)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.ink, lineWidth: 1.5))
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.ink).offset(x: 3, y: 4))
        }
        .buttonStyle(.plain)
    }
}

struct PremiumBadge: View {
    var body: some View {
        Image(systemName: "crown.fill").font(.system(size: 9, weight: .bold))
            .padding(4).background(Theme.butter).foregroundStyle(Theme.ink).clipShape(Circle())
            .overlay(Circle().stroke(Theme.ink, lineWidth: 1))
    }
}

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
