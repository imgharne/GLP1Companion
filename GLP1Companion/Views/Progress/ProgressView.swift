import SwiftUI
import Charts

/// Tab 2: weight journey, side effects pattern, shot history, doctor report.
struct JourneyView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var ads: AdManager
    @State private var days = 30
    @State private var report: URL?
    @State private var card: Image?

    private var p: Profile { store.profile }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    statsCard
                    weightChart
                    reportCard
                    effectsCard
                    shotsCard
                    sourcesCard
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle("Progress")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    if let img = card { ShareLink(item: img, preview: SharePreview(L("My GLP-1 journey"), image: img)) { Image(systemName: "square.and.arrow.up") } }
                }
            }
            .onAppear {
                card = ShareCard.render(store)
                if ProcessInfo.processInfo.arguments.contains("-report") { report = ReportPDF.file(store) }
            }
            .sheet(item: $report, onDismiss: { ads.trigger(.sheetClosed) }) { ReportPreview(url: $0) }
        }
    }

    private var statsCard: some View {
        VStack(spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Lost so far").font(.caption.bold()).foregroundStyle(Theme.ink.opacity(0.85))
                    Text(verbatim: fmtWeight(max(0, store.lost), p.units)).font(.system(size: 40, weight: .bold, design: .serif)).foregroundStyle(Theme.ink)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(verbatim: String(format: "%.1f%%", store.percentLost)).font(.title2.bold()).foregroundStyle(Theme.ink)
                    Text("of body weight").font(.caption).foregroundStyle(Theme.ink.opacity(0.85))
                }
            }
            ProgressView(value: store.progressToGoal).tint(Theme.ink)
            HStack {
                mini(fmtWeight(p.startWeight, p.units, decimals: 0), L("Start"))
                mini(fmtWeight(store.currentWeight, p.units), L("Now"))
                mini(fmtWeight(p.goalWeight, p.units, decimals: 0), L("Goal"))
                mini(String(format: "%.1f", store.bmi), L("BMI"))
            }
        }
        .padding(18).background(Theme.hero).clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
    private func mini(_ v: String, _ t: String) -> some View {
        VStack(spacing: 2) { Text(verbatim: v).font(.subheadline.bold()).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7); Text(verbatim: t).font(.caption2).foregroundStyle(Theme.ink.opacity(0.8)) }
            .frame(maxWidth: .infinity)
    }

    private var weightChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Weight").font(.headline)
                Spacer()
                Picker("", selection: Binding(get: { days }, set: { v in if v > 30 { gate.require(.history) { days = v } } else { days = v } })) {
                    Text("30 d").tag(30); Text("90 d").tag(90); Text("All").tag(3650)
                }
                .pickerStyle(.segmented).frame(width: 170)
            }
            let from = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
            let pts = store.weights.filter { $0.0 >= from }
            let vals = pts.map { $0.1.w(p.units) } + [p.goalWeight.w(p.units)]
            let lo = ((vals.min() ?? 0) - 3).rounded(.down), hi = ((vals.max() ?? 100) + 3).rounded(.up)
            Chart {
                ForEach(pts, id: \.0) { d, w in
                    AreaMark(x: .value("Day", d, unit: .day), yStart: .value("Base", lo), yEnd: .value("Weight", w.w(p.units)))
                        .foregroundStyle(LinearGradient(colors: [Theme.primary.opacity(0.4), .clear], startPoint: .top, endPoint: .bottom)).interpolationMethod(.catmullRom)
                    LineMark(x: .value("Day", d, unit: .day), y: .value("Weight", w.w(p.units)))
                        .foregroundStyle(Theme.gradient).lineStyle(StrokeStyle(lineWidth: 3)).interpolationMethod(.catmullRom)
                }
                ForEach(store.shots.filter { $0.date >= from }) { s in
                    RuleMark(x: .value("Shot", s.date, unit: .day)).foregroundStyle(Theme.ink.opacity(0.12))
                }
                RuleMark(y: .value("Goal", p.goalWeight.w(p.units))).foregroundStyle(Theme.secondary.opacity(0.6)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
            }
            .chartYScale(domain: lo...max(hi, lo + 1))
            .frame(height: 190)
            if pts.count >= 2 {
                let wk = (pts.first!.1 - pts.last!.1) / max(1, pts.last!.0.timeIntervalSince(pts.first!.0) / 604_800)
                Text(verbatim: String(format: L("Average %@ per week"), fmtWeight(wk, p.units))).font(.caption.bold()).foregroundStyle(Theme.secondary)
            }
        }
        .card()
    }

    private var sourcesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Sources", systemImage: "book.closed").font(.headline)
            Text("Your progress is calculated from what you log. BMI, weight-loss, side-effect and protein information is based on:").font(.caption).foregroundStyle(Theme.ink.opacity(0.7))
            SourcesList(sources: Sources.insights)
            NavigationLink { SourcesView() } label: { Text("All sources & references").font(.footnote.weight(.semibold)).foregroundStyle(Theme.primary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading).card()
    }

    private var reportCard: some View {
        Button { gate.require(.report) { report = ReportPDF.file(store) } } label: {
            HStack(spacing: 14) {
                Image(systemName: "doc.text.fill").font(.title2).foregroundStyle(Theme.background).frame(width: 50, height: 50).background(Theme.gradient).clipShape(RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Report for your prescriber").font(.headline).foregroundStyle(Theme.ink)
                    Text("Doses, weight, side effects and protein on one page").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if !gate.isUnlocked(.report) { PremiumBadge() } else { Image(systemName: "chevron.right").foregroundStyle(.secondary) }
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    private var effectsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Side effects after each shot").font(.headline)
                Spacer()
                if !gate.isUnlocked(.patterns) { PremiumBadge() }
            }
            let data = store.effectsByShotDay()
            Chart(data, id: \.0) { d, v in
                BarMark(x: .value("Day", String(format: L("Day %d"), d + 1)), y: .value("Intensity", v)).foregroundStyle(Theme.level(v >= 2 ? 3 : (v >= 1 ? 2 : 1)).gradient).cornerRadius(6)
            }
            .frame(height: 140)
            .blur(radius: gate.isUnlocked(.patterns) ? 0 : 7)
            .overlay {
                if !gate.isUnlocked(.patterns) {
                    Button { gate.require(.patterns) {} } label: {
                        Label("See when side effects peak", systemImage: "lock.open.fill").font(.subheadline.bold()).padding(.horizontal, 16).padding(.vertical, 10)
                            .background(Theme.gradient).foregroundStyle(Theme.background).clipShape(Capsule())
                    }
                }
            }
            if gate.isUnlocked(.patterns), let peak = data.max(by: { $0.1 < $1.1 }), peak.1 > 0 {
                Text(verbatim: String(format: L("Your side effects peak on day %d after your shot."), peak.0 + 1)).font(.caption.bold()).foregroundStyle(Theme.secondary)
            }
            let top = store.topEffects(30).prefix(4)
            if !top.isEmpty {
                HStack { ForEach(Array(top), id: \.0) { e, n in Text(verbatim: "\(e.emoji) \(n)d").font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 6).background(Theme.ink.opacity(0.08)).clipShape(Capsule()) } }
            }
        }
        .card()
    }

    private var shotsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { Text("Dose history").font(.headline); Spacer(); Text(verbatim: String(format: L("Week %d"), store.weeksOnMed + 1)).font(.caption.bold()).foregroundStyle(.secondary) }
            ForEach(store.shots.reversed().prefix(gate.isUnlocked(.history) ? 52 : 6)) { s in
                HStack {
                    Image(systemName: "syringe.fill").foregroundStyle(Theme.primary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: fmtDose(s.dose)).font(.subheadline.bold())
                        Text(verbatim: s.date.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let site = s.site { Text(verbatim: site.title).font(.caption).foregroundStyle(.secondary) }
                }
                .contextMenu { Button(role: .destructive) { store.delete(s) } label: { Label("Delete", systemImage: "trash") } }
            }
            if store.shots.isEmpty { Text("Log your first dose on the Today tab.").font(.subheadline).foregroundStyle(.secondary) }
        }
        .card()
    }
}

/// 9:16 card to share progress (free on purpose: it markets the app).
enum ShareCard {
    @MainActor static func render(_ s: Store) -> Image? {
        let p = s.profile
        let v = VStack(spacing: 34) {
            Spacer()
            Text(verbatim: L("My GLP-1 journey")).font(.system(size: 54, weight: .bold, design: .serif))
            Text(verbatim: "−" + fmtWeight(max(0, s.lost), p.units)).font(.system(size: 150, weight: .heavy, design: .serif))
            Text(verbatim: String(format: L("in %d weeks · %.1f%% of body weight"), s.weeksOnMed, s.percentLost)).font(.system(size: 36, weight: .semibold))
            HStack(spacing: 40) {
                VStack { Text(verbatim: "\(s.shots.count)").font(.system(size: 56, weight: .bold)); Text(verbatim: L("doses logged")).font(.system(size: 26)) }
                VStack { Text(verbatim: "\(Int(s.progressToGoal * 100))%").font(.system(size: 56, weight: .bold)); Text(verbatim: L("to my goal")).font(.system(size: 26)) }
            }
            .padding(.top, 20)
            Spacer()
            Text(verbatim: "GLP-1 Companion").font(.system(size: 34, weight: .bold))
            Text(verbatim: L("Track your shots, protein and side effects · free on the App Store")).font(.system(size: 24)).opacity(0.85)
        }
        .foregroundStyle(Theme.ink).multilineTextAlignment(.center).padding(80).frame(width: 1080, height: 1920).background(Theme.hero)
        let r = ImageRenderer(content: v); r.scale = 1
        return r.uiImage.map { Image(uiImage: $0) }
    }
}

extension URL: @retroactive Identifiable { public var id: String { absoluteString } }

struct ReportPreview: View {
    @Environment(\.dismiss) private var dismiss
    let url: URL
    var body: some View {
        NavigationStack {
            PDFPreview(url: url).ignoresSafeArea(edges: .bottom)
                .navigationTitle("Report").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                    ToolbarItem(placement: .primaryAction) { ShareLink(item: url) { Image(systemName: "square.and.arrow.up") } }
                }
        }
    }
}
