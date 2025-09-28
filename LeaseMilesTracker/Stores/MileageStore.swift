import Foundation
import SwiftData

@MainActor
class MileageStore: ObservableObject {
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    func getAllEntries() -> [MileageEntry] {
        let descriptor = FetchDescriptor<MileageEntry>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }
    
    func getLatestEntry() -> MileageEntry? {
        var descriptor = FetchDescriptor<MileageEntry>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try? modelContext.fetch(descriptor).first
    }
    
    func addEntry(_ entry: MileageEntry) {
        modelContext.insert(entry)
        
        do {
            try modelContext.save()
        } catch {
            print("Error saving mileage entry: \(error)")
        }
    }
    
    func updateEntry(_ entry: MileageEntry) {
        do {
            try modelContext.save()
        } catch {
            print("Error updating mileage entry: \(error)")
        }
    }
    
    func deleteEntry(_ entry: MileageEntry) {
        modelContext.delete(entry)
        
        do {
            try modelContext.save()
        } catch {
            print("Error deleting mileage entry: \(error)")
        }
    }
    
    func getPreviousEntry(before date: Date) -> MileageEntry? {
        var descriptor = FetchDescriptor<MileageEntry>(
            predicate: #Predicate<MileageEntry> { $0.date < date },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try? modelContext.fetch(descriptor).first
    }
}
