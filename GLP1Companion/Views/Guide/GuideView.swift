import SwiftUI

struct Article: Identifiable, Hashable {
    let id: String
    let emoji: String
    let title: String
    var isPremium = false
    let intro: String
    let tips: [String]
    let doctor: String?
}

/// Educational tips. General information only, never dosing instructions.
enum Guide {
    static let all: [Article] = [
        Article(id: "nausea", emoji: "🤢", title: "Easing nausea",
                intro: "Nausea is the most common side effect, especially in the first weeks and after a dose increase. GLP-1 medicines slow down how fast your stomach empties, so food stays longer.",
                tips: ["Eat smaller meals and stop when you feel satisfied, not full", "Eat slowly and avoid lying down right after eating", "Go easy on fatty, fried and very sweet foods", "Sip water, ginger or peppermint tea through the day", "Notice which day after your shot it's worst, and plan lighter meals"],
                doctor: "Call your doctor if you can't keep fluids down, vomit repeatedly, or feel dizzy or very weak."),
        Article(id: "constipation", emoji: "🧱", title: "Beating constipation",
                intro: "Slower digestion and eating less can lead to constipation.",
                tips: ["Drink more water than you think you need", "Add fiber slowly: vegetables, berries, oats, beans, chia", "Move every day, even a short walk after meals", "Ask your pharmacist about gentle options if it lasts"],
                doctor: "See a doctor if you have severe belly pain, blood in your stool, or no bowel movement for several days with pain or vomiting."),
        Article(id: "protein", emoji: "🍳", title: "Protein protects your muscle",
                intro: "When you lose weight quickly, part of it can be muscle. Eating enough protein and doing strength exercises helps you keep it.",
                tips: ["Put protein first on your plate", "Spread it across the day: some at every meal", "Easy wins: eggs, Greek yogurt, cottage cheese, chicken, fish, tofu, shakes", "Strength training 2–3 times a week", "Your target is set in Settings, so ask your doctor or dietitian what's right for you"],
                doctor: nil),
        Article(id: "water", emoji: "💧", title: "Stay hydrated",
                intro: "With less appetite you often drink less too. Dehydration can make nausea, headaches, fatigue and constipation worse.",
                tips: ["Keep a bottle with you and sip all day", "Count soups, herbal tea and water-rich fruit", "Drink more on hot days, when exercising, or if you have diarrhea or vomiting", "Dark urine is a sign to drink more"],
                doctor: "Seek care if you have signs of dehydration: very little urine, dizziness, confusion or a racing heart."),
        Article(id: "eat", emoji: "🥗", title: "What to eat on shot days", isPremium: true,
                intro: "Many people feel side effects most in the 1–3 days after their dose. Plan simple, gentle meals for those days.",
                tips: ["Small portions of lean protein with cooked vegetables", "Bland, easy foods if you feel queasy: crackers, rice, toast, broth", "Avoid big, greasy or spicy meals and lots of alcohol", "Prepare snacks in advance so you don't skip protein"],
                doctor: nil),
        Article(id: "fatigue", emoji: "🪫", title: "Fighting fatigue", isPremium: true,
                intro: "Eating much less than before can leave you tired, especially in the first weeks.",
                tips: ["Don't skip meals, even if you're not hungry", "Get enough protein and water", "Short walks boost energy", "Sleep 7–9 hours"],
                doctor: "Persistent exhaustion is worth a check-up and blood test."),
        Article(id: "burps", emoji: "🥚", title: "Heartburn and sulfur burps", isPremium: true,
                intro: "Food staying longer in the stomach can cause reflux and eggy-smelling burps.",
                tips: ["Smaller meals and finish eating 3 hours before bed", "Limit fizzy drinks, alcohol, coffee and very fatty food", "Some people notice eggs, red meat or dairy make it worse", "Ask your pharmacist about antacids"],
                doctor: "See a doctor if heartburn is severe or doesn't go away."),
        Article(id: "injection", emoji: "💉", title: "Injection tips",
                intro: "A good routine makes shots easier and helps your skin.",
                tips: ["Rotate sites: belly, thighs and upper arms", "Stay at least 5 cm (2 in) away from the belly button", "Don't inject into bruised, scarred or irritated skin", "Follow your pen's leaflet for storage and how to inject", "Use a new needle every time if your pen needs one"],
                doctor: "Contact your doctor if the site becomes hot, very red, swollen or painful."),
        Article(id: "missed", emoji: "⏰", title: "If you miss a dose",
                intro: "What to do depends on your medicine and how late you are.",
                tips: ["Check the patient leaflet of your medicine: it explains missed doses", "Ask your pharmacist or prescriber if you're unsure", "Never take two doses to catch up unless told to", "Set the shot-day reminder in Settings"],
                doctor: nil),
        Article(id: "plateau", emoji: "📉", title: "Weight plateaus", isPremium: true,
                intro: "Almost everyone has weeks when the scale doesn't move. It's normal: water, hormones and muscle all play a role.",
                tips: ["Look at your 4-week trend, not one day", "Keep protein and strength training up", "Track how your clothes fit and how you feel", "Talk to your prescriber before changing anything"],
                doctor: nil),
        Article(id: "alcohol", emoji: "🍷", title: "Alcohol and GLP-1", isPremium: true,
                intro: "Many people find they want less alcohol. It can also make nausea, dehydration and low blood sugar more likely.",
                tips: ["Drink less and slowly, with food", "Alternate with water", "Notice if your side effects are worse after drinking", "Ask your doctor what's safe for you"],
                doctor: nil),
        Article(id: "warning", emoji: "🚨", title: "When to call your doctor",
                intro: "Most side effects are mild and get better with time. Some signs need medical attention right away.",
                tips: ["Severe stomach pain that doesn't go away, sometimes spreading to your back", "Pain in the upper right belly, fever or yellow skin or eyes", "Vomiting or diarrhea so you can't keep fluids down", "Swelling of the face or throat, trouble breathing, or a severe rash", "Shakiness, sweating or confusion if you also take insulin or a sulfonylurea", "Changes in vision, or a lump or swelling in your neck"],
                doctor: "If you think it's an emergency, call your local emergency number."),
    ]
}

/// Tab 3: guide.
struct GuideView: View {
    @EnvironmentObject var gate: Gate
    @State private var open: Article?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Guide.all) { a in
                        Button { if a.isPremium { gate.require(.guide) { open = a } } else { open = a } } label: {
                            HStack(spacing: 14) {
                                Text(a.emoji).font(.system(size: 30)).frame(width: 52, height: 52).background(Theme.ink.opacity(0.07)).clipShape(RoundedRectangle(cornerRadius: 14))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(verbatim: L(a.title)).font(.headline).foregroundStyle(Theme.ink)
                                    Text(verbatim: L(a.intro)).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                }
                                Spacer()
                                if a.isPremium && !gate.isUnlocked(.guide) { PremiumBadge() } else { Image(systemName: "chevron.right").foregroundStyle(.secondary) }
                            }
                            .card()
                        }
                        .buttonStyle(.plain)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Sources", systemImage: "book.closed").font(.headline)
                        NavigationLink { SourcesView() } label: { Text("All sources & references").font(.footnote.weight(.semibold)).foregroundStyle(Theme.primary) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).card()
                    Text("General information only, not medical advice. Always follow your prescriber's instructions and your medicine's leaflet.")
                        .font(.caption2).foregroundStyle(Theme.ink.opacity(0.45)).multilineTextAlignment(.center).padding(.top, 6)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle("Guide")
            .sheet(item: $open) { ArticleView(article: $0) }
            .onAppear {
                let a = ProcessInfo.processInfo.arguments
                if let i = a.firstIndex(of: "-article"), i + 1 < a.count { open = Guide.all.first { $0.id == a[i + 1] } }
            }
        }
    }
}

struct ArticleView: View {
    @Environment(\.dismiss) private var dismiss
    let article: Article
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(spacing: 10) {
                        Text(article.emoji).font(.system(size: 64))
                        Text(verbatim: L(article.title)).font(.largeTitle.bold()).multilineTextAlignment(.center)
                    }
                    .foregroundStyle(Theme.ink).frame(maxWidth: .infinity).padding(.vertical, 26).background(Theme.hero).clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    Text(verbatim: L(article.intro)).font(.body).foregroundStyle(Theme.ink.opacity(0.92)).card()
                    VStack(alignment: .leading, spacing: 10) {
                        Label("What helps", systemImage: "checkmark.seal.fill").font(.headline).foregroundStyle(Theme.secondary)
                        ForEach(article.tips, id: \.self) { t in
                            HStack(alignment: .top, spacing: 8) { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.primary); Text(verbatim: L(t)) }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).card()
                    if let d = article.doctor {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("When to call your doctor", systemImage: "stethoscope").font(.headline).foregroundStyle(Theme.level(2))
                            Text(verbatim: L(d))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).card()
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Sources", systemImage: "book.closed").font(.headline)
                        SourcesList(sources: Sources.forArticle(article.id))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).card()
                    Text("General information only, not medical advice. Always follow your prescriber's instructions and your medicine's leaflet.")
                        .font(.caption2).foregroundStyle(Theme.ink.opacity(0.45))
                }
                .padding(16)
            }
            .background(Theme.bgGradient.ignoresSafeArea())
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}
