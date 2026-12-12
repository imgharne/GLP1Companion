import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var purchases: PurchaseManager
    @EnvironmentObject var reminders: ReminderManager
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var store: Store

    private var reminderDate: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: reminders.hour, minute: reminders.minute, second: 0, of: Date()) ?? Date() },
                set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); reminders.hour = c.hour ?? 22; reminders.minute = c.minute ?? 0 })
    }

    @State private var confirmDelete = false
    @State private var confirmDelete2 = false
    var body: some View {
        NavigationStack {
            List {
                Section {
                    if purchases.isPremium {
                        Label("Premium active", systemImage: "crown.fill").foregroundStyle(Theme.primary)
                    } else {
                        Button { gate.showPaywall = true } label: {
                            HStack {
                                Image(systemName: "crown.fill").foregroundStyle(Theme.gradient)
                                VStack(alignment: .leading) {
                                    Text("Go Premium").font(.headline)
                                    Text("Prescriber report, side-effect pattern, no ads").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    Button("Restore purchases") { Task { await purchases.restore() } }
                }
                Section("Reminders") {
                    Toggle("Shot-day & daily reminders", isOn: Binding(get: { reminders.enabled }, set: { on in if on { reminders.requestAndEnable() } else { reminders.enabled = false } }))
                    if reminders.enabled {
                        DatePicker("Time", selection: reminderDate, displayedComponents: .hourAndMinute)
                    }
                }
                Section("My treatment") {
                    Picker("Medication", selection: $store.profile.medication) { ForEach(Medication.allCases) { Text(verbatim: $0.title).tag($0) } }
                    Picker("Current dose", selection: $store.profile.dose) { ForEach(store.profile.medication.doses, id: \.self) { Text(verbatim: fmtDose($0)).tag($0) } }
                    if !store.profile.medication.isDaily {
                        Picker("Shot day", selection: $store.profile.shotWeekday) { ForEach(1...7, id: \.self) { Text(verbatim: Calendar.current.weekdaySymbols[$0 - 1]).tag($0) } }
                    }
                    DatePicker("Started on", selection: $store.profile.startDate, displayedComponents: .date)
                }
                Section("My goals") {
                    TextField("First name", text: $store.profile.name)
                    Picker("Units", selection: $store.profile.units) { Text("lb").tag(Units.lb); Text("kg").tag(Units.kg) }
                    Stepper(value: Binding(get: { store.profile.startWeight.w(store.profile.units).rounded() }, set: { store.profile.startWeight = $0.fromUnits(store.profile.units) }), in: 30...700) {
                        HStack { Text("Starting weight"); Spacer(); Text(verbatim: fmtWeight(store.profile.startWeight, store.profile.units, decimals: 0)).foregroundStyle(.secondary) }
                    }
                    Stepper(value: Binding(get: { store.profile.goalWeight.w(store.profile.units).rounded() }, set: { store.profile.goalWeight = $0.fromUnits(store.profile.units) }), in: 30...700) {
                        HStack { Text("Goal weight"); Spacer(); Text(verbatim: fmtWeight(store.profile.goalWeight, store.profile.units, decimals: 0)).foregroundStyle(.secondary) }
                    }
                    Stepper(value: $store.profile.proteinGoal, in: 30...250, step: 5) {
                        HStack { Text("Protein goal"); Spacer(); Text(verbatim: "\(Int(store.profile.proteinGoal)) g").foregroundStyle(.secondary) }
                    }
                    Stepper(value: $store.profile.waterGoal, in: 2...16) {
                        HStack { Text("Water goal"); Spacer(); Text(verbatim: String(format: L("%d glasses"), store.profile.waterGoal)).foregroundStyle(.secondary) }
                    }
                }
                Section("Medical information") {
                    NavigationLink { SourcesView() } label: { Label("Sources & references", systemImage: "book.closed") }
                }
                Section {
                    Button(role: .destructive) { confirmDelete = true } label: { Label("Delete my data", systemImage: "trash") }
                } header: { Text("Your data") } footer: {
                    Text("GLP-1 Companion has no account and no server: your treatment, doses, weight and logs are stored only on this iPhone. Deleting erases all of it permanently. Subscriptions are managed by Apple in Settings › Apple ID › Subscriptions.")
                }
                Section {
                    Text("GLP-1 Companion is a tracking and educational tool, not a medical device. It does not give dosing advice or diagnose any condition. Always follow your prescriber's instructions and your medicine's leaflet. Brand names are trademarks of their owners; this app is not affiliated with any drug maker.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    Button("Language") { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
                    Link("Privacy Policy", destination: AppConfig.privacyURL)
                    Link("Terms of Use", destination: AppConfig.termsURL)
                    Link("Contact us", destination: AppConfig.supportURL)
                    if !AppConfig.appStoreID.isEmpty, let url = URL(string: "https://apps.apple.com/app/id\(AppConfig.appStoreID)?action=write-review") {
                        Link("Rate the app ⭐️", destination: url)
                    }
                } footer: {
                    Text(verbatim: String(format: L("Version %@"), Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""))
                }
            }
            .confirmationDialog("Delete my data?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete everything", role: .destructive) { confirmDelete2 = true }
            } message: { Text("Your treatment, doses, injection sites, weight, side effects and all logs will be erased from this iPhone.") }
            .alert("This can't be undone", isPresented: $confirmDelete2) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) { store.deleteAllData() }
            } message: { Text("All your data will be permanently deleted.") }
            .scrollContentBackground(.hidden)
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle("Settings")
        }
    }
}
