import Foundation
import SwiftData

@Model
final class MileageEntry {
    var id: UUID
    var date: Date
    var odometer: Int
    var notes: String?
    
    init(id: UUID = UUID(), date: Date, odometer: Int, notes: String? = nil) {
        self.id = id
        self.date = date
        self.odometer = odometer
        self.notes = notes
    }
}
