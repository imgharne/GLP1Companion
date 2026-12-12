import SwiftUI

/// Medical sources behind the guides, insights and goals (Guideline 1.4.1 – citations).
struct MedSource: Identifiable, Hashable {
    let id: String; let title: String; let org: String; let url: URL
}

enum Sources {
    private static func s(_ id: String, _ t: String, _ o: String, _ u: String) -> MedSource { MedSource(id: id, title: t, org: o, url: URL(string: u)!) }
    static let ccSideEffects = s("cc1", "How to manage the digestive side effects of GLP-1 medications", "Cleveland Clinic", "https://health.clevelandclinic.org/how-to-manage-glp-1-side-effects")
    static let nhsSema = s("nhs", "Semaglutide: side effects, missed doses and how to use it", "NHS (UK)", "https://www.nhs.uk/medicines/semaglutide/")
    static let medline = s("ml", "Semaglutide injection", "MedlinePlus, U.S. National Library of Medicine", "https://medlineplus.gov/druginfo/meds/a618008.html")
    static let ccSema = s("cc2", "Semaglutide injection", "Cleveland Clinic", "https://my.clevelandclinic.org/health/drugs/19011-semaglutide-injection-diabetes")
    static let mayoUse = s("mayo", "Semaglutide (subcutaneous route): proper use", "Mayo Clinic", "https://www.mayoclinic.org/drugs-supplements/semaglutide-subcutaneous-route/proper-use/drg-20406730")
    static let tirzLabel = s("dm", "Tirzepatide injection – prescribing information", "DailyMed, U.S. National Library of Medicine", "https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=487cd7e7-434c-4925-99fa-aa80b1cc776b")
    static let niddk = s("niddk", "Prescription medications to treat overweight & obesity", "NIDDK, National Institutes of Health", "https://www.niddk.nih.gov/health-information/weight-management/prescription-medications-treat-overweight-obesity")
    static let advisory = s("adv", "Nutritional priorities to support GLP-1 therapy for obesity (Am J Clin Nutr, 2025)", "PubMed", "https://pubmed.ncbi.nlm.nih.gov/40450457/")
    static let leanMass = s("lean", "Optimizing GLP-1 therapies for obesity and diabetes management (Obes Pillars, 2025)", "PubMed Central", "https://pmc.ncbi.nlm.nih.gov/articles/PMC12661421/")
    static let review = s("rev", "Side effects of GLP-1 receptor agonists: liraglutide, semaglutide and tirzepatide (review)", "PubMed Central", "https://pmc.ncbi.nlm.nih.gov/articles/PMC11404059")

    static let all: [MedSource] = [niddk, nhsSema, medline, tirzLabel, mayoUse, ccSema, ccSideEffects, advisory, leanMass, review]
    /// Progress / insights: weight, % lost, BMI, side-effect pattern, protein goal.
    static let insights: [MedSource] = [niddk, review, advisory, leanMass]

    static func forArticle(_ id: String) -> [MedSource] {
        switch id {
        case "nausea", "constipation", "burps": return [ccSideEffects, nhsSema, review]
        case "protein", "eat", "fatigue", "water": return [advisory, leanMass, ccSideEffects]
        case "injection": return [medline, ccSema, nhsSema]
        case "missed": return [mayoUse, ccSema, nhsSema]
        case "plateau": return [niddk, advisory]
        case "alcohol": return [nhsSema, niddk]
        case "warning": return [tirzLabel, medline, nhsSema]
        default: return [nhsSema, niddk]
        }
    }
}

struct SourcesList: View {
    let sources: [MedSource]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(sources) { s in
                Link(destination: s.url) {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "link").font(.caption).padding(.top, 2)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(verbatim: s.title).font(.footnote.weight(.semibold)).multilineTextAlignment(.leading)
                            Text(verbatim: s.org).font(.caption2).opacity(0.7)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "arrow.up.right").font(.caption2)
                    }
                    .foregroundStyle(Theme.primary)
                }
            }
        }
    }
}

struct SourcesView: View {
    var body: some View {
        List {
            Section { Text("The guides, insights and suggested goals in GLP-1 Companion are based on these medical sources. Tap a source to read it. This app does not give dosing advice; always follow your prescriber's instructions and your medicine's leaflet.").font(.subheadline) }
            Section("Sources & references") {
                ForEach(Sources.all) { s in
                    Link(destination: s.url) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: s.title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                            Text(verbatim: s.org).font(.caption).foregroundStyle(.secondary)
                            Text(verbatim: s.url.host() ?? "").font(.caption2).foregroundStyle(Theme.primary)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden).background(Theme.paper)
        .navigationTitle("Sources")
    }
}
