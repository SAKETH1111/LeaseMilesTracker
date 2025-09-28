import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settings: [LeaseSettings]
    
    @State private var settingsStore: LeaseSettingsStore?
    @ObservedObject private var notificationManager = NotificationManager.shared
    
    @State private var showingResetAlert = false
    @State private var showingOnboarding = false
    @State private var notificationPermissionStatus: UNAuthorizationStatus = .notDetermined
    @State private var isLoading = true
    
    init() {
        print("SettingsView init called")
        // Store will be initialized in onAppear with the environment context
        print("SettingsView init completed successfully")
    }
    
    private var currentSettings: LeaseSettings? {
        guard !isLoading else { return nil }
        return settings.first
    }
    
    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    // Debug logging
                    let _ = print("SettingsView body called - settings count: \(settings.count)")
                    
                    if let firstSettings = currentSettings {
                        Section("Lease Details") {
                            NavigationLink("Edit Lease Settings") {
                                EditLeaseSettingsView(settings: firstSettings)
                            }
                        }
                        
                        Section("Notifications") {
                            Toggle("Monthly Reminder", isOn: Binding(
                                get: { firstSettings.reminderDayOfMonth != nil },
                                set: { enabled in
                                    if enabled {
                                        firstSettings.reminderDayOfMonth = 1
                                    } else {
                                        firstSettings.reminderDayOfMonth = nil
                                        Task {
                                            await notificationManager.cancelAllNotifications()
                                        }
                                    }
                                    settingsStore?.saveSettings(firstSettings)
                                }
                            ))
                            
                            if firstSettings.reminderDayOfMonth != nil {
                                Picker("Day of Month", selection: Binding(
                                    get: { firstSettings.reminderDayOfMonth ?? 1 },
                                    set: { day in
                                        firstSettings.reminderDayOfMonth = day
                                        settingsStore?.saveSettings(firstSettings)
                                        Task {
                                            await notificationManager.scheduleMonthlyReminder(dayOfMonth: day)
                                        }
                                    }
                                )) {
                                    ForEach(1...28, id: \.self) { day in
                                        Text("\(day)").tag(day)
                                    }
                                }
                            }
                            
                            Button("Request Notification Permission") {
                                Task {
                                    let granted = await notificationManager.requestPermission()
                                    if granted && firstSettings.reminderDayOfMonth != nil {
                                        await notificationManager.scheduleMonthlyReminder(dayOfMonth: firstSettings.reminderDayOfMonth!)
                                    }
                                }
                            }
                            .disabled(notificationPermissionStatus == .authorized)
                        }
                        
                        Section("Data") {
                            Button("Export Data") {
                                // Export functionality would be implemented here
                                // For now, this is a placeholder
                            }
                            
                            Button("Reset All Data", role: .destructive) {
                                showingResetAlert = true
                            }
                        }
                    } else {
                        Section {
                            Button("Setup Lease") {
                                showingOnboarding = true
                            }
                        }
                    }
                }
                .navigationTitle("Settings")
            }
        }
        .alert("Reset All Data", isPresented: $showingResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                settingsStore?.deleteAllData()
            }
        } message: {
            Text("This will permanently delete all lease settings and mileage entries. This action cannot be undone.")
        }
        .sheet(isPresented: $showingOnboarding) {
            OnboardingView()
        }
        .onAppear {
            // Initialize store with the environment model context
            settingsStore = LeaseSettingsStore(modelContext: modelContext)
            
            // Add a small delay to ensure SwiftData is fully initialized
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                isLoading = false
            }
            
            Task {
                let notificationSettings = await notificationManager.getNotificationSettings()
                await MainActor.run {
                    notificationPermissionStatus = notificationSettings.authorizationStatus
                }
            }
        }
    }
}

struct EditLeaseSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var settingsStore: LeaseSettingsStore?
    @ObservedObject private var notificationManager = NotificationManager.shared
    
    let settings: LeaseSettings
    
    @State private var leaseStartDate: Date
    @State private var leaseEndDate: Date
    @State private var endDateSelectionType: EndDateSelectionType
    @State private var presetYears: Int
    @State private var startingOdometer: String
    @State private var allowedMilesTotal: String
    @State private var costPerMile: String
    @State private var reminderDayOfMonth: Int
    @State private var lowMilesThresholdPercent: Int
    @State private var hasReminder: Bool
    
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isSaving = false
    @State private var isLoading = true
    
    init(settings: LeaseSettings) {
        self.settings = settings
        _leaseStartDate = State(initialValue: settings.leaseStartDate)
        _leaseEndDate = State(initialValue: settings.leaseEndDate)
        _endDateSelectionType = State(initialValue: settings.endDateSelectionType)
        _presetYears = State(initialValue: settings.presetYears)
        _startingOdometer = State(initialValue: "\(settings.startingOdometer)")
        _allowedMilesTotal = State(initialValue: "\(settings.allowedMilesTotal)")
        _costPerMile = State(initialValue: "\(settings.costPerMile)")
        _reminderDayOfMonth = State(initialValue: settings.reminderDayOfMonth ?? 1)
        _lowMilesThresholdPercent = State(initialValue: settings.lowMilesThresholdPercent)
        _hasReminder = State(initialValue: settings.reminderDayOfMonth != nil)
        
        // Store will be initialized in onAppear with the environment context
    }
    
    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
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
                .navigationTitle("Edit Settings")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") {
                            dismiss()
                        }
                    }
                    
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
        }
        .onAppear {
            // Initialize store with the environment model context
            settingsStore = LeaseSettingsStore(modelContext: modelContext)
            
            // Add a small delay to ensure SwiftData is fully initialized
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                isLoading = false
            }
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
            settings.leaseStartDate = leaseStartDate
            settings.leaseEndDate = leaseEndDate
            settings.endDateSelectionType = endDateSelectionType
            settings.presetYears = presetYears
            settings.startingOdometer = Int(startingOdometer) ?? 0
            settings.allowedMilesTotal = Int(allowedMilesTotal) ?? 0
            settings.costPerMile = Decimal(string: costPerMile) ?? 0
            settings.reminderDayOfMonth = hasReminder ? reminderDayOfMonth : nil
            settings.lowMilesThresholdPercent = lowMilesThresholdPercent
            
            settingsStore?.saveSettings(settings)
            
            if hasReminder {
                let granted = await notificationManager.requestPermission()
                if granted {
                    await notificationManager.scheduleMonthlyReminder(dayOfMonth: reminderDayOfMonth)
                }
            } else {
                await notificationManager.cancelAllNotifications()
            }
            
            await MainActor.run {
                isSaving = false
                dismiss()
            }
        }
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [LeaseSettings.self, MileageEntry.self], inMemory: true)
}