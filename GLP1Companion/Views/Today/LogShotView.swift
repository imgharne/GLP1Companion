import SwiftUI

/// Log a dose with dose, time and injection site (body map with rotation).
struct LogShotView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: Store
    @State private var dose: Double = 0
    @State private var date = Date()
    @State private var site: Site?
    @State private var note = ""
    @State private var done = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Dose").font(.headline)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(store.profile.medication.doses, id: \.self) { d in
                                    Button { dose = d } label: {
                                        Text(verbatim: fmtDose(d)).font(.subheadline.bold()).padding(.horizontal, 14).padding(.vertical, 9)
                                            .background(dose == d ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.ink.opacity(0.08)))
                                            .foregroundStyle(dose == d ? Theme.background : Theme.ink).clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        DatePicker("When", selection: $date, in: ...Date())
                    }
                    .card()
                    if store.profile.medication.isInjection {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Injection site").font(.headline)
                                Spacer()
                                Text(verbatim: String(format: L("Suggested: %@"), store.suggestedSite.title)).font(.caption.bold()).foregroundStyle(Theme.secondary)
                            }
                            BodyMap(selected: $site, recent: store.shots.suffix(3).compactMap(\.site))
                                .frame(height: 360)
                            Text(verbatim: site?.title ?? L("Tap a spot")).font(.subheadline.bold()).frame(maxWidth: .infinity)
                        }
                        .card()
                    }
                    TextField("Note (optional)", text: $note, axis: .vertical).padding(14).background(Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 16))
                    PrimaryButton(title: done ? "Saved ✓" : "Save", icon: "checkmark") {
                        store.add(Shot(date: date, dose: dose, site: store.profile.medication.isInjection ? site : nil, note: note))
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        done = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { dismiss() }
                    }
                }
                .padding(16)
            }
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle(store.profile.medication.isInjection ? "Log shot" : "Log dose").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear { dose = store.profile.dose; site = store.suggestedSite }
        }
    }
}

/// A simple, friendly silhouette with tappable sites.
struct BodyMap: View {
    @Binding var selected: Site?
    var recent: [Site] = []
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                Silhouette().fill(Theme.ink.opacity(0.08)).overlay(Silhouette().stroke(Theme.ink.opacity(0.25), lineWidth: 1.5))
                    .frame(width: h * 0.62, height: h).position(x: w / 2, y: h / 2)
                ForEach(Site.allCases) { s in
                    let x = w / 2 + (s.point.x - 0.5) * h * 0.62, y = s.point.y * h
                    let isSel = selected == s, used = recent.contains(s)
                    Button { selected = s; UIImpactFeedbackGenerator(style: .light).impactOccurred() } label: {
                        ZStack {
                            Circle().fill(isSel ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(used ? Color.orange.opacity(0.35) : Theme.ink.opacity(0.15)))
                            if isSel { Image(systemName: "syringe.fill").font(.caption.bold()).foregroundStyle(Theme.background) }
                            else if used { Image(systemName: "clock.arrow.circlepath").font(.caption2).foregroundStyle(.orange) }
                        }
                        .frame(width: 38, height: 38)
                        .overlay(Circle().stroke(Theme.ink.opacity(isSel ? 0.9 : 0.3), lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                    .position(x: x, y: y)
                }
            }
        }
    }
}

struct Silhouette: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(); let w = r.width, h = r.height
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * w, y: r.minY + y * h) }
        p.addEllipse(in: CGRect(x: r.minX + w * 0.38, y: r.minY, width: w * 0.24, height: h * 0.13))
        p.move(to: pt(0.30, 0.17))
        p.addQuadCurve(to: pt(0.70, 0.17), control: pt(0.5, 0.14))
        p.addLine(to: pt(0.92, 0.48)); p.addLine(to: pt(0.84, 0.50)); p.addLine(to: pt(0.68, 0.28))
        p.addLine(to: pt(0.68, 0.53)); p.addLine(to: pt(0.66, 0.98)); p.addLine(to: pt(0.53, 0.98)); p.addLine(to: pt(0.51, 0.58))
        p.addLine(to: pt(0.49, 0.58)); p.addLine(to: pt(0.47, 0.98)); p.addLine(to: pt(0.34, 0.98)); p.addLine(to: pt(0.32, 0.53))
        p.addLine(to: pt(0.32, 0.28)); p.addLine(to: pt(0.16, 0.50)); p.addLine(to: pt(0.08, 0.48))
        p.closeSubpath()
        return p
    }
}
