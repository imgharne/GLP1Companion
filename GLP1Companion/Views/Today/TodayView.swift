import SwiftUI

/// Tab 1: shot countdown, protein, water, weight, side effects, food noise.
struct TodayView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var purchases: PurchaseManager
    @EnvironmentObject var ads: AdManager
    @State private var logShot = false
    @State private var weightSheet = false
    @State private var proteinSheet = false

    private var p: Profile { store.profile }
    private var log: DayLog { store.log() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    shotCard
                    HStack(spacing: 12) { proteinCard; waterCard }
                    weightCard
                    effectsCard
                    noiseCard
                    Text("Not medical advice. Follow your prescriber's instructions for dosing.")
                        .font(.caption2).foregroundStyle(Theme.ink.opacity(0.45)).multilineTextAlignment(.center)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle(p.name.isEmpty ? L("Today") : String(format: L("Hi, %@"), p.name))
            .toolbar {
                if !purchases.isPremium {
                    ToolbarItem(placement: .topBarTrailing) { Button { gate.showPaywall = true } label: { Image(systemName: "crown.fill").foregroundStyle(Theme.gradient) } }
                }
            }
            .sheet(isPresented: $logShot, onDismiss: { ads.trigger(.sheetClosed) }) { LogShotView() }
            .sheet(isPresented: $weightSheet) { WeightSheet() }
            .sheet(isPresented: $proteinSheet) { ProteinSheet() }
            .onAppear { if ProcessInfo.processInfo.arguments.contains("-logShot") { logShot = true } }
        }
    }

    // MARK: Shot
    private var shotCard: some View {
        let days = store.daysUntilShot
        let frac = p.medication.isDaily ? 1 : 1 - Double(max(0, min(7, days))) / 7
        return HStack(spacing: 18) {
            ZStack {
                Circle().stroke(Theme.ink.opacity(0.22), lineWidth: 11)
                Circle().trim(from: 0, to: frac).stroke(Theme.ink, style: StrokeStyle(lineWidth: 11, lineCap: .round)).rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text(verbatim: days <= 0 ? "💉" : "\(days)").font(.system(size: days <= 0 ? 36 : 40, weight: .bold, design: .serif))
                    if days > 0 { Text(days == 1 ? L("day") : L("days")).font(.caption.bold()).opacity(0.85) }
                }
                .foregroundStyle(Theme.ink)
            }
            .frame(width: 108, height: 108)
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: days <= 0 ? L("Shot day") : (p.medication.isDaily ? L("Next dose") : L("Next shot"))).font(.caption.bold()).foregroundStyle(Theme.ink.opacity(0.85))
                Text(verbatim: days <= 0 ? L("It's time!") : store.nextShotDate.formatted(.dateTime.weekday(.wide).day().month())).font(.title3.bold()).foregroundStyle(Theme.ink)
                Text(verbatim: "\(fmtDose(p.dose)) · \(p.medication.isInjection ? store.suggestedSite.title : p.medication.title)").font(.caption).foregroundStyle(Theme.ink.opacity(0.9))
                Button { logShot = true } label: {
                    Label(p.medication.isInjection ? "Log shot" : "Log dose", systemImage: "plus.circle.fill").font(.subheadline.bold())
                        .padding(.horizontal, 14).padding(.vertical, 8).background(Theme.ink).foregroundStyle(Theme.background).clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(18).background(Theme.hero).clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    // MARK: Protein & water
    private var proteinCard: some View {
        let v = log.protein, goal = p.proteinGoal
        return Button { proteinSheet = true } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack { Text("🍳"); Text("Protein").font(.subheadline.bold()); Spacer(); if store.proteinStreak > 1 { Text(verbatim: "🔥\(store.proteinStreak)").font(.caption.bold()) } }
                Text(verbatim: "\(Int(v)) / \(Int(goal)) g").font(.title3.bold()).foregroundStyle(Theme.ink)
                ProgressView(value: min(v, goal), total: max(goal, 1)).tint(Theme.secondary)
                Text("Tap to add").font(.caption2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading).card()
        }
        .buttonStyle(.plain)
    }

    private var waterCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { Text("💧"); Text("Water").font(.subheadline.bold()); Spacer() }
            Text(verbatim: "\(log.water) / \(p.waterGoal)").font(.title3.bold())
            HStack(spacing: 3) {
                ForEach(0..<p.waterGoal, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 3).fill(i < log.water ? Theme.primary : Theme.ink.opacity(0.12)).frame(height: 8)
                }
            }
            HStack {
                Button { store.update { $0.water = max(0, $0.water - 1) } } label: { Image(systemName: "minus.circle.fill").font(.title3) }
                Spacer()
                Button { store.update { $0.water += 1 }; UIImpactFeedbackGenerator(style: .light).impactOccurred() } label: { Image(systemName: "plus.circle.fill").font(.title3) }
            }
            .buttonStyle(.plain).foregroundStyle(Theme.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading).card()
    }

    // MARK: Weight
    private var weightCard: some View {
        Button { weightSheet = true } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Weight").font(.caption.bold()).foregroundStyle(.secondary)
                    Text(verbatim: fmtWeight(store.currentWeight, p.units)).font(.title2.bold()).foregroundStyle(Theme.ink)
                    if store.lost > 0.05 {
                        Text(verbatim: String(format: L("%@ lost since you started"), fmtWeight(store.lost, p.units))).font(.caption.bold()).foregroundStyle(Theme.secondary)
                    }
                }
                Spacer()
                ZStack {
                    Circle().stroke(Theme.ink.opacity(0.1), lineWidth: 7)
                    Circle().trim(from: 0, to: store.progressToGoal).stroke(Theme.gradient, style: StrokeStyle(lineWidth: 7, lineCap: .round)).rotationEffect(.degrees(-90))
                    Text(verbatim: "\(Int(store.progressToGoal * 100))%").font(.caption.bold())
                }
                .frame(width: 58, height: 58)
                Image(systemName: log.weight == nil ? "plus.circle.fill" : "checkmark.circle.fill").font(.title2).foregroundStyle(Theme.primary)
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    // MARK: Side effects
    private var effectsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Side effects today").font(.headline)
                Spacer()
                if let d = store.daysSinceShot, !p.medication.isDaily { Text(verbatim: String(format: L("Day %d after shot"), d + 1)).font(.caption.bold()).foregroundStyle(.secondary) }
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(effectsShown) { e in
                    let v = log.effects[e] ?? 0
                    Button { store.toggle(e); UIImpactFeedbackGenerator(style: .light).impactOccurred() } label: {
                        VStack(spacing: 4) {
                            Text(e.emoji).font(.system(size: 24))
                            Text(verbatim: e.title).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
                            HStack(spacing: 3) { ForEach(1...3, id: \.self) { i in Circle().fill(i <= v ? Theme.ink : Theme.ink.opacity(0.25)).frame(width: 5, height: 5) } }
                        }
                        .frame(maxWidth: .infinity, minHeight: 78)
                        .background(v > 0 ? AnyShapeStyle(Theme.level(v).gradient) : AnyShapeStyle(Theme.ink.opacity(0.07)))
                        .foregroundStyle(Theme.ink).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            Menu {
                ForEach(SideEffect.allCases.filter { !effectsShown.contains($0) }) { e in Button("\(e.emoji) \(e.title)") { store.toggle(e) } }
            } label: {
                Label("More", systemImage: "plus.circle.fill").font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 9).background(Theme.ink.opacity(0.07)).clipShape(Capsule())
            }
        }
        .card()
    }
    private var effectsShown: [SideEffect] {
        SideEffect.quick + log.effects.keys.filter { !SideEffect.quick.contains($0) }.sorted { $0.rawValue < $1.rawValue }
    }

    // MARK: Food noise
    private var noiseCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Food noise").font(.headline)
            Text("How loud are thoughts about food today?").font(.caption).foregroundStyle(.secondary)
            HStack {
                ForEach(0..<5) { i in
                    Button { store.update { $0.foodNoise = i } } label: {
                        VStack(spacing: 4) {
                            Text(["🤫", "🙂", "😐", "😬", "📢"][i]).font(.system(size: 26))
                            Text(verbatim: [L("Quiet"), L("Low"), L("Some"), L("Loud"), L("Very loud")][i]).font(.system(size: 9, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(log.foodNoise == i ? Theme.primary.opacity(0.35) : .clear).clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }
}

struct WeightSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: Store
    @State private var value: Double = 0
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text(verbatim: String(format: "%.1f", value)).font(.system(size: 64, weight: .bold, design: .serif)).contentTransition(.numericText())
                Text(verbatim: store.profile.units == .lb ? L("lb") : L("kg")).foregroundStyle(.secondary)
                HStack(spacing: 14) {
                    ForEach([-1.0, -0.1, 0.1, 1.0], id: \.self) { d in
                        Button { withAnimation { value = max(20, value + d) } } label: {
                            Text(verbatim: d > 0 ? "+\(d == 1 ? "1" : "0.1")" : "\(d == -1 ? "−1" : "−0.1")").font(.headline).frame(width: 66, height: 50).background(Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
                PrimaryButton(title: "Save weight", icon: "checkmark") {
                    store.update { $0.weight = value.fromUnits(store.profile.units) }; dismiss()
                }
                .padding(.horizontal)
                Spacer()
            }
            .padding(.top, 30)
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle("Today's weight").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear { value = ((store.log().weight ?? store.currentWeight).w(store.profile.units) * 10).rounded() / 10 }
        }
        .presentationDetents([.medium])
    }
}

struct ProteinSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: Store
    static let foods: [(String, String, Double)] = [
        ("🥚", "2 eggs", 12), ("🍗", "Chicken breast", 30), ("🥛", "Greek yogurt", 17), ("🥤", "Protein shake", 25),
        ("🐟", "Salmon fillet", 25), ("🧀", "Cottage cheese", 14), ("🥩", "Steak", 35), ("🫘", "Lentils (1 cup)", 18),
        ("🍫", "Protein bar", 20), ("🦃", "Turkey slices", 12), ("🍤", "Shrimp", 20), ("🥜", "Peanut butter", 7),
    ]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    let v = store.log().protein
                    Text(verbatim: "\(Int(v)) / \(Int(store.profile.proteinGoal)) g").font(.system(size: 44, weight: .bold, design: .serif)).contentTransition(.numericText())
                    ProgressView(value: min(v, store.profile.proteinGoal), total: store.profile.proteinGoal).tint(Theme.secondary).padding(.horizontal)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(Self.foods, id: \.1) { f in
                            Button { withAnimation { store.update { $0.protein += f.2 } }; UIImpactFeedbackGenerator(style: .light).impactOccurred() } label: {
                                VStack(spacing: 4) {
                                    Text(f.0).font(.title)
                                    Text(verbatim: L(f.1)).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                                    Text(verbatim: "+\(Int(f.2)) g").font(.caption.bold()).foregroundStyle(Theme.secondary)
                                }
                                .frame(maxWidth: .infinity).padding(.vertical, 10).background(Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    HStack {
                        ForEach([5.0, 10, -10], id: \.self) { d in
                            Button(d > 0 ? "+\(Int(d)) g" : "−\(Int(-d)) g") { store.update { $0.protein = max(0, $0.protein + d) } }
                                .buttonStyle(.bordered).tint(Theme.primary)
                        }
                    }
                }
                .padding()
            }
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle("Add protein").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() } }
        }
    }
}
