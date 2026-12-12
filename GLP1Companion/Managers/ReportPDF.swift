import UIKit
import SwiftUI
import PDFKit

/// One-page summary for a prescriber appointment.
@MainActor
enum ReportPDF {
    static func file(_ s: Store) -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(L("GLP-1 treatment report") + ".pdf")
        try? make(s).write(to: url)
        return url
    }

    static func make(_ s: Store) -> Data {
        let W: CGFloat = 612, H: CGFloat = 792, M: CGFloat = 44
        let accent = UIColor(red: 0.10, green: 0.55, blue: 0.75, alpha: 1)
        let p = s.profile
        return UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: W, height: H)).pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = M
            func text(_ t: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, size: CGFloat = 10, bold: Bool = false, color: UIColor = .darkGray) -> CGFloat {
                let a: [NSAttributedString.Key: Any] = [.font: bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size), .foregroundColor: color]
                let h = (t as NSString).boundingRect(with: CGSize(width: w, height: 400), options: .usesLineFragmentOrigin, attributes: a, context: nil).height
                (t as NSString).draw(with: CGRect(x: x, y: y, width: w, height: h), options: .usesLineFragmentOrigin, attributes: a, context: nil)
                return ceil(h)
            }
            func header(_ t: String) {
                y += 12; _ = text(t.uppercased(), M, y, W - 2 * M, size: 9, bold: true, color: accent); y += 14
                accent.withAlphaComponent(0.3).setFill(); UIRectFill(CGRect(x: M, y: y, width: W - 2 * M, height: 1)); y += 8
            }
            let df = DateFormatter(); df.dateStyle = .medium
            y += text(L("GLP-1 treatment report"), M, y, W - 2 * M, size: 20, bold: true, color: .black) + 4
            y += text((p.name.isEmpty ? "" : p.name + " · ") + String(format: L("%@ · started %@ · week %d"), p.medication.title, df.string(from: p.startDate), s.weeksOnMed + 1), M, y, W - 2 * M) + 4

            header(L("Weight"))
            y += text(String(format: L("Start %@ → now %@ (%@, %.1f%%). Goal %@. BMI %.1f."), fmtWeight(p.startWeight, p.units), fmtWeight(s.currentWeight, p.units),
                             "−" + fmtWeight(max(0, s.lost), p.units), s.percentLost, fmtWeight(p.goalWeight, p.units), s.bmi), M, y, W - 2 * M, color: .black) + 6
            let pts = s.weights.suffix(90)
            if pts.count >= 2, let mn = pts.map(\.1).min(), let mx = pts.map(\.1).max() {
                let cw = W - 2 * M, ch: CGFloat = 80, t0 = pts.first!.0.timeIntervalSince1970, t1 = max(t0 + 1, pts.last!.0.timeIntervalSince1970)
                let path = UIBezierPath()
                for (i, (d, w)) in pts.enumerated() {
                    let x = M + CGFloat((d.timeIntervalSince1970 - t0) / (t1 - t0)) * cw
                    let yy = y + ch - CGFloat((w - mn) / max(0.1, mx - mn)) * ch
                    if i == 0 { path.move(to: CGPoint(x: x, y: yy)) } else { path.addLine(to: CGPoint(x: x, y: yy)) }
                }
                accent.setStroke(); path.lineWidth = 2; path.stroke()
                _ = text(fmtWeight(mx, p.units), W - M - 60, y - 2, 60, size: 7, color: .gray)
                _ = text(fmtWeight(mn, p.units), W - M - 60, y + ch - 8, 60, size: 7, color: .gray)
                y += ch + 8
            }

            header(L("Doses"))
            let last = s.shots.suffix(12)
            if last.isEmpty { y += text(L("No doses logged."), M, y, W - 2 * M) + 3 }
            var col: CGFloat = 0
            for sh in last {
                _ = text("\(DateFormatter.localizedString(from: sh.date, dateStyle: .short, timeStyle: .none))  \(fmtDose(sh.dose))\(sh.site.map { " · " + $0.title } ?? "")", M + col, y, 260, size: 9)
                col = col == 0 ? 270 : 0; if col == 0 { y += 13 }
            }
            if col != 0 { y += 13 }

            header(L("Side effects (last 30 days)"))
            let top = s.topEffects(30).prefix(8)
            if top.isEmpty { y += text(L("No side effects logged."), M, y, W - 2 * M) + 3 }
            for (e, n) in top {
                _ = text(e.title, M, y, 200, size: 10, color: .black); _ = text(String(format: L("%d of 30 days"), n), M + 210, y, 100, size: 10)
                accent.withAlphaComponent(0.7).setFill(); UIBezierPath(roundedRect: CGRect(x: M + 320, y: y + 3, width: CGFloat(n) / 30 * 200, height: 8), cornerRadius: 4).fill()
                y += 15
            }
            let byDay = s.effectsByShotDay()
            if let peak = byDay.max(by: { $0.1 < $1.1 }), peak.1 > 0 {
                y += text(String(format: L("Side effects are strongest on day %d after the dose."), peak.0 + 1), M, y + 2, W - 2 * M) + 5
            }

            header(L("Nutrition"))
            y += text(String(format: L("Average protein: %.0f g/day (goal %.0f g). Average water: %.1f glasses/day."), s.avgProtein(14), p.proteinGoal,
                             Double(s.range(14).compactMap { $0.1?.water }.reduce(0, +)) / 14), M, y, W - 2 * M) + 4

            header(L("Questions for my prescriber"))
            for q in [L("Is my rate of weight loss healthy?"), L("Should my dose change, or stay the same for now?"),
                      L("What can I do about my most frequent side effects?"), L("Am I eating enough protein to protect my muscle?")] {
                y += text("•  " + q, M, y, W - 2 * M) + 3
            }
            let refs = Sources.insights.map { "\($0.org): \($0.url.absoluteString)" }.joined(separator: "  ·  ")
            _ = text(L("Sources") + ": " + refs, M, H - 60, W - 2 * M, size: 6.5, color: .gray)
            _ = text(L("Self-reported data from the GLP-1 Companion app. Not medical advice."), M, H - 34, W - 2 * M, size: 8, color: .lightGray)
        }
    }
}

struct PDFPreview: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView(); v.autoScales = true; v.backgroundColor = UIColor(white: 0.2, alpha: 1); v.document = PDFDocument(url: url); return v
    }
    func updateUIView(_ v: PDFView, context: Context) {}
}
