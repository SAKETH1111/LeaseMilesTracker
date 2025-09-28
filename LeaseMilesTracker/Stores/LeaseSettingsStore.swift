import Foundation
import SwiftData

@MainActor
class LeaseSettingsStore: ObservableObject {
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    func getSettings() -> LeaseSettings? {
        let descriptor = FetchDescriptor<LeaseSettings>()
        return try? modelContext.fetch(descriptor).first
    }
    
    func saveSettings(_ settings: LeaseSettings) {
        // Delete existing settings first (singleton)
        let existingSettings = getSettings()
        if let existing = existingSettings {
            modelContext.delete(existing)
        }
        
        modelContext.insert(settings)
        
        do {
            try modelContext.save()
        } catch {
            print("Error saving lease settings: \(error)")
        }
    }
    
    func deleteAllData() {
        // Delete all settings
        let settingsDescriptor = FetchDescriptor<LeaseSettings>()
        if let settings = try? modelContext.fetch(settingsDescriptor) {
            for setting in settings {
                modelContext.delete(setting)
            }
        }
        
        // Delete all mileage entries
        let entriesDescriptor = FetchDescriptor<MileageEntry>()
        if let entries = try? modelContext.fetch(entriesDescriptor) {
            for entry in entries {
                modelContext.delete(entry)
            }
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error deleting all data: \(error)")
        }
    }
}
