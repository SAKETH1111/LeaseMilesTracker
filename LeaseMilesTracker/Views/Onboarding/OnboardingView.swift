import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var settingsStore: LeaseSettingsStore
    @StateObject private var notificationManager = NotificationManager.shared
    
    @State private var leaseStartDate = Date()
    @State private var leaseEndDate = Calendar.current.date(byAdding: .year, value: 3, to: Date()) ?? Date()
    @State private var endDateSelectionType: EndDateSelectionType = .preset
    @State private var presetYears = 3
    @State private var startingOdometer = ""
    @State private var allowedMilesTotal = ""
    @State private var costPerMile = ""
    @State private var reminderDayOfMonth = 1
    @State private var lowMilesThresholdPercent = 90
    @State private var hasReminder = false
    
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isSaving = false
    
    init() {
        // We'll initialize the store properly in onAppear
        do {
            let container = try ModelContainer(for: LeaseSettings.self, MileageEntry.self)
            _settingsStore = StateObject(wrappedValue: LeaseSettingsStore(modelContext: ModelContext(container)))
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Lease Details") {
                    DatePicker("Lease Start Date", selection: $leaseStartDate, displayedComponents: .date)
                    
                    EndDateSelectionView(
                        selectionType: $endDateSelectionType,
                        presetYears: $presetYears,
                        manualEndDate: $leaseEndDate,
                        leaseStartDate: leaseStartDate
                    )
                }
                
                Section("Odometer") {
                    HStack {
                        Text("Starting Odometer")
                        Spacer()
                        TextField("0", text: $startingOdometer)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    HStack {
                        Text("Allowed Miles Total")
                        Spacer()
                        TextField("36000", text: $allowedMilesTotal)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                Section("Costs") {
                    HStack {
                        Text("Cost Per Mile")
                        Spacer()
                        TextField("0.25", text: $costPerMile)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                Section("Reminders") {
                    Toggle("Monthly Reminder", isOn: $hasReminder)
                    
                    if hasReminder {
                        Picker("Day of Month", selection: $reminderDayOfMonth) {
                            ForEach(1...28, id: \.self) { day in
                                Text("\(day)").tag(day)
                            }
                        }
                    }
                }
                
                Section("Thresholds") {
                    HStack {
                        Text("Low Miles Alert")
                        Spacer()
                        TextField("90", value: $lowMilesThresholdPercent, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                        Text("%")
                    }
                }
            }
            .navigationTitle("Lease Setup")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveSettings()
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
            // Store is already initialized in init()
        }
    }
    
    private var isFormValid: Bool {
        !startingOdometer.isEmpty &&
        !allowedMilesTotal.isEmpty &&
        !costPerMile.isEmpty &&
        Int(startingOdometer) != nil &&
        Int(allowedMilesTotal) != nil &&
        Decimal(string: costPerMile) != nil &&
        leaseStartDate < leaseEndDate
    }
    
    private func saveSettings() {
        guard isFormValid else { return }
        
        isSaving = true
        
        Task {
            let settings = LeaseSettings(
                leaseStartDate: leaseStartDate,
                leaseEndDate: leaseEndDate,
                endDateSelectionType: endDateSelectionType,
                presetYears: presetYears,
                startingOdometer: Int(startingOdometer) ?? 0,
                allowedMilesTotal: Int(allowedMilesTotal) ?? 0,
                costPerMile: Decimal(string: costPerMile) ?? 0,
                reminderDayOfMonth: hasReminder ? reminderDayOfMonth : nil,
                lowMilesThresholdPercent: lowMilesThresholdPercent
            )
            
            await MainActor.run {
                settingsStore.saveSettings(settings)
                
                if hasReminder {
                    Task {
                        let granted = await notificationManager.requestPermission()
                        if granted {
                            await notificationManager.scheduleMonthlyReminder(dayOfMonth: reminderDayOfMonth)
                        }
                    }
                }
                
                isSaving = false
            }
        }
    }
}

#Preview {
    OnboardingView()
        .modelContainer(for: [LeaseSettings.self, MileageEntry.self], inMemory: true)
}
