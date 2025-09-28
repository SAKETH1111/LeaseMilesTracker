import SwiftUI
import SwiftData

struct EditEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @StateObject private var settingsStore: LeaseSettingsStore
    @StateObject private var mileageStore: MileageStore
    
    let entry: MileageEntry
    
    @State private var date: Date
    @State private var odometer: String
    @State private var notes: String
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isSaving = false
    
    init(entry: MileageEntry) {
        self.entry = entry
        _date = State(initialValue: entry.date)
        _odometer = State(initialValue: "\(entry.odometer)")
        _notes = State(initialValue: entry.notes ?? "")
        
        // We'll initialize the stores properly in onAppear
        do {
            let container = try ModelContainer(for: LeaseSettings.self, MileageEntry.self)
            _settingsStore = StateObject(wrappedValue: LeaseSettingsStore(modelContext: ModelContext(container)))
            _mileageStore = StateObject(wrappedValue: MileageStore(modelContext: ModelContext(container)))
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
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
                
                if let settings = settingsStore.getSettings() {
                    Section("Previous Reading") {
                        if let previousEntry = mileageStore.getPreviousEntry(before: date) {
                            HStack {
                                Text("Previous Reading")
                                Spacer()
                                Text("\(previousEntry.odometer.formattedNumber) on \(previousEntry.date, formatter: Formatters.shortDate)")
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
            .navigationTitle("Edit Entry")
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
            // Stores are already initialized in init()
        }
    }
    
    private var isFormValid: Bool {
        !odometer.isEmpty && Int(odometer) != nil
    }
    
    private func saveEntry() {
        guard isFormValid,
              let odometerValue = Int(odometer),
              let settings = settingsStore.getSettings() else { return }
        
        isSaving = true
        
        // Validate odometer reading
        let previousOdometer = mileageStore.getPreviousEntry(before: date)?.odometer ?? settings.startingOdometer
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
        
        // Update entry
        entry.date = date
        entry.odometer = odometerValue
        entry.notes = notes.isEmpty ? nil : notes
        
        mileageStore.updateEntry(entry)
        
        isSaving = false
        dismiss()
    }
}

#Preview {
    let entry = MileageEntry(date: Date(), odometer: 25000, notes: "Test entry")
    return EditEntryView(entry: entry)
        .modelContainer(for: [LeaseSettings.self, MileageEntry.self], inMemory: true)
}
