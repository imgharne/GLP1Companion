import SwiftUI

/// Welcome → medication → dose & day → weight & goal → your plan → reminders → paywall.
struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var done = false
    @EnvironmentObject var store: Store
    @EnvironmentObject var reminders: ReminderManager
    @State private var step = 0
    @State private var paywall = false
    @State private var cur: Double = 0
    @State private var goal: Double = 0
    @State private var height: Double = 168

    private let last = 5
    private var p: Binding<Profile> { $store.profile }

    var body: some View {
        ZStack {
            Theme.bgGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                if step > 0 { ProgressView(value: Double(step), total: Double(last)).tint(Theme.primary).padding(.horizontal, 24).padding(.top, 10) }
                ScrollView {
                    Group {
                        switch step {
                        case 0: welcome
                        case 1: medication
                        case 2: doseDay
                        case 3: weight
                        case 4: plan
                        default: reminder
                        }
                    }
                    .padding(.horizontal, 24)
                }
                .scrollBounceBehavior(.basedOnSize)
                PrimaryButton(title: step == 0 ? "Get started" : (step == last ? "Start my journey" : "Continue"), icon: step == last ? "sparkles" : nil) { next() }
                    .padding(24)
            }
            .animation(.snappy, value: step)
        }
        .fullScreenCover(isPresented: $paywall, onDismiss: { done = true }) { PaywallView() }
        .onAppear {
            let u = store.profile.units
            cur = (store.profile.startWeight.w(u)).rounded(); goal = (store.profile.goalWeight.w(u)).rounded(); height = store.profile.heightCm
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-step"), i + 1 < a.count, let s = Int(a[i + 1]) { step = s }
        }
    }

    private func next() {
        if step == 3 {
            let u = store.profile.units
            store.profile.startWeight = cur.fromUnits(u); store.profile.goalWeight = goal.fromUnits(u); store.profile.heightCm = height
            store.profile.proteinGoal = max(60, (store.profile.goalWeight * 1.2 / 5).rounded() * 5)
            store.profile.startDate = Date()
            if store.weights.isEmpty { store.update { $0.weight = store.profile.startWeight } }
        }
        if step == last { paywall = true; return }
        step += 1
    }

    private var welcome: some View {
        VStack(spacing: 22) {
            ZStack {
                Circle().fill(Theme.hero).frame(width: 160, height: 160).blur(radius: 34).opacity(0.7)
                Image(systemName: "syringe.fill").font(.system(size: 76)).foregroundStyle(Theme.gradient).rotationEffect(.degrees(-35))
            }
            .padding(.top, 50)
            Text("Your GLP-1 companion").font(.largeTitle.bold()).multilineTextAlignment(.center)
            Text("Never miss a dose, ease side effects, protect your muscle and see your progress.")
                .foregroundStyle(Theme.ink.opacity(0.8)).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 14) {
                row("💉", "Shot reminders & site rotation")
                row("🍳", "Protein & water goals")
                row("🤢", "Side effects, decoded")
                row("📈", "Weight journey & prescriber report")
            }
            .padding(.top, 8)
        }
    }
    private func row(_ e: String, _ t: LocalizedStringKey) -> some View {
        HStack(spacing: 14) { Text(e).font(.title2).frame(width: 36); Text(t).font(.headline); Spacer() }
    }

    private var medication: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Which medication are you on?").font(.title.bold()).padding(.top, 30)
            ForEach(Medication.allCases) { m in
                Button { store.profile.medication = m; store.profile.dose = m.doses[0] } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(verbatim: m.title).font(.headline)
                            Text(verbatim: m.brands).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: store.profile.medication == m ? "checkmark.circle.fill" : "circle").foregroundStyle(store.profile.medication == m ? Theme.primary : Theme.ink.opacity(0.3))
                    }
                    .padding(16).background(store.profile.medication == m ? Theme.primary.opacity(0.2) : Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(.plain)
            }
            Text("Brand names are trademarks of their owners. This app is not affiliated with any drug maker.").font(.caption2).foregroundStyle(Theme.ink.opacity(0.45))
        }
    }

    private var doseDay: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Your current dose").font(.title.bold()).padding(.top, 30)
            FlowWrap(items: store.profile.medication.doses) { d in
                Button { store.profile.dose = d } label: {
                    Text(verbatim: fmtDose(d)).font(.headline).padding(.horizontal, 16).padding(.vertical, 11)
                        .background(store.profile.dose == d ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.cardColor))
                        .foregroundStyle(store.profile.dose == d ? Theme.background : Theme.ink).clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            if !store.profile.medication.isDaily {
                Text("Your shot day").font(.title2.bold()).padding(.top, 10)
                HStack(spacing: 6) {
                    ForEach(1...7, id: \.self) { d in
                        Button { store.profile.shotWeekday = d } label: {
                            Text(verbatim: Calendar.current.veryShortWeekdaySymbols[d - 1]).font(.headline).frame(maxWidth: .infinity).frame(height: 46)
                                .background(store.profile.shotWeekday == d ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.cardColor))
                                .foregroundStyle(store.profile.shotWeekday == d ? Theme.background : Theme.ink).clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text("Always follow the dose your prescriber gave you.").font(.caption).foregroundStyle(.secondary)
        }
    }

    private var weight: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Where are you starting?").font(.title.bold()).padding(.top, 30)
            Picker("", selection: Binding(get: { store.profile.units }, set: { u in
                let old = store.profile.units
                cur = cur.fromUnits(old).w(u).rounded(); goal = goal.fromUnits(old).w(u).rounded(); store.profile.units = u
            })) { Text("lb").tag(Units.lb); Text("kg").tag(Units.kg) }.pickerStyle(.segmented)
            stepper("Current weight", $cur)
            stepper("Goal weight", $goal)
            VStack(alignment: .leading, spacing: 6) {
                HStack { Text("Height").font(.headline); Spacer(); Text(verbatim: store.profile.units == .lb ? "\(Int(height / 2.54) / 12)′ \(Int(height / 2.54) % 12)″" : "\(Int(height)) cm").font(.headline).foregroundStyle(Theme.primary) }
                Slider(value: $height, in: 140...210, step: 1)
            }
            .card()
        }
    }
    private func stepper(_ t: LocalizedStringKey, _ v: Binding<Double>) -> some View {
        HStack {
            Text(t).font(.headline)
            Spacer()
            Button { v.wrappedValue -= 1 } label: { Image(systemName: "minus.circle.fill").font(.title2) }
            Text(verbatim: "\(Int(v.wrappedValue)) \(store.profile.units == .lb ? L("lb") : L("kg"))").font(.title3.bold()).frame(minWidth: 90)
            Button { v.wrappedValue += 1 } label: { Image(systemName: "plus.circle.fill").font(.title2) }
        }
        .buttonStyle(.plain).foregroundStyle(Theme.primary).card()
    }

    private var plan: some View {
        let p = store.profile, toLose = max(0, cur - goal)
        return VStack(spacing: 16) {
            Text("Your plan").font(.title.bold()).padding(.top, 30)
            VStack(spacing: 6) {
                Text(verbatim: "\(Int(toLose)) \(p.units == .lb ? L("lb") : L("kg"))").font(.system(size: 56, weight: .bold, design: .serif))
                Text("to your goal").font(.subheadline).opacity(0.85)
            }
            .foregroundStyle(Theme.ink).frame(maxWidth: .infinity).padding(.vertical, 24).background(Theme.hero).clipShape(RoundedRectangle(cornerRadius: 24))
            planRow("🍳", "Protein", String(format: L("%d g a day"), Int(max(60, ((goal.fromUnits(p.units)) * 1.2 / 5).rounded() * 5))))
            planRow("💧", "Water", String(format: L("%d glasses a day"), p.waterGoal))
            planRow("💉", "Dose", p.medication.isDaily ? fmtDose(p.dose) + " · " + L("every day") : fmtDose(p.dose) + " · " + Calendar.current.weekdaySymbols[p.shotWeekday - 1])
            planRow("🏋️", "Strength", L("2–3 times a week"))
            Text("Suggested starting targets to protect your muscle. Ask your doctor or dietitian what's right for you. You can change them in Settings.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Link(destination: Sources.leanMass.url) { Label("Source: protein >1.2 g/kg/day to protect lean mass (Obes Pillars, 2025)", systemImage: "link").font(.caption2) }.tint(Theme.primary)
        }
    }
    private func planRow(_ e: String, _ t: LocalizedStringKey, _ v: String) -> some View {
        HStack { Text(e).font(.title2); Text(t).font(.headline); Spacer(); Text(verbatim: v).font(.headline).foregroundStyle(Theme.secondary) }.card()
    }

    private var reminder: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Stay on track").font(.title.bold()).padding(.top, 30)
            TextField("Your first name (optional)", text: p.name).padding(16).background(Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 16))
            Toggle(isOn: Binding(get: { reminders.enabled }, set: { if $0 { reminders.requestAndEnable() } else { reminders.enabled = false } })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Shot-day & daily reminders").font(.headline)
                    Text("A reminder on shot day with your next injection site, and a daily protein & water nudge.").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(16).background(Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 16)).tint(Theme.primary)
        }
    }
}

/// Simple wrapping row for chips.
struct FlowWrap<T: Hashable, V: View>: View {
    let items: [T]
    let content: (T) -> V
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 8)], alignment: .leading, spacing: 8) { ForEach(items, id: \.self) { content($0) } }
    }
}
