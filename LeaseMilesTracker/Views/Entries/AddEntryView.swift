import SwiftUI
import SwiftData

struct AddEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var settingsStore: LeaseSettingsStore?
    @State private var mileageStore: MileageStore?
    @StateObject private var notificationManager = NotificationManager.shared
    
    @State private var date = Date()
    @State private var odometer = ""
    @State private var notes = ""
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isSaving = false
    
    init() {
        // Stores will be initialized in onAppear with the environment context
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Entry Details") {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    
                    HStack {
                        Text("Odometer")
                        Spacer()
                        TextField("0", text: $odometer)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Notes (Optional)")
                        TextField("Add any notes...", text: $notes, axis: .vertical)
                            .lineLimit(3...6)
                    }
                }
                
                if let settingsStore = settingsStore,
                   let settings = settingsStore.getSettings() {
                    Section("Previous Reading") {
                        if let mileageStore = mileageStore,
                           let latestEntry = mileageStore.getLatestEntry() {
                            HStack {
                                Text("Last Reading")
                                Spacer()
                                Text("\(latestEntry.odometer.formattedNumber) on \(latestEntry.date, formatter: Formatters.shortDate)")
                                    .foregroundColor(.secondary)
                            }
                        } else {
                            HStack {
                                Text("Starting Odometer")
                                Spacer()
                                Text(settings.startingOdometer.formattedNumber)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Add Odometer Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveEntry()
                    }
                    .disabled(isSaving || !isFormValid)
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
        }
        .onAppear {
            // Initialize stores with the environment model context
            settingsStore = LeaseSettingsStore(modelContext: modelContext)
            mileageStore = MileageStore(modelContext: modelContext)
        }
    }
    
    private var isFormValid: Bool {
        !odometer.isEmpty && Int(odometer) != nil
    }
    
    private func saveEntry() {
        guard isFormValid,
              let odometerValue = Int(odometer),
              let settingsStore = settingsStore,
              let mileageStore = mileageStore,
              let settings = settingsStore.getSettings() else { return }
        
        isSaving = true
        
        // Validate odometer reading
        let previousOdometer = mileageStore.getLatestEntry()?.odometer ?? settings.startingOdometer
        let validation = LeaseCalculator.validateOdometerEntry(
            newOdometer: odometerValue,
            previousOdometer: previousOdometer,
            startingOdometer: settings.startingOdometer
        )
        
        guard validation.isValid else {
            errorMessage = validation.errorMessage ?? "Invalid odometer reading"
            showingError = true
            isSaving = false
            return
        }
        
        // Create and save entry
        let entry = MileageEntry(
            date: date,
            odometer: odometerValue,
            notes: notes.isEmpty ? nil : notes
        )
        
        mileageStore.addEntry(entry)
        
        // Check if we should show a warning notification
        let snapshot = LeaseCalculator.calculateSnapshot(settings: settings, entries: mileageStore.getAllEntries())
        let shouldShowWarning = LeaseCalculator.shouldShowWarning(settings: settings, snapshot: snapshot)
        
        if shouldShowWarning {
            Task {
                await notificationManager.scheduleThresholdAlert()
            }
        }
        
        isSaving = false
        dismiss()
    }
}

#Preview {
    AddEntryView()
        .modelContainer(for: [LeaseSettings.self, MileageEntry.self], inMemory: true)
}
