import Foundation
import SwiftData

enum EndDateSelectionType: String, CaseIterable, Codable {
    case preset = "preset"
    case manual = "manual"
}

@Model
final class LeaseSettings {
    var leaseStartDate: Date
    var leaseEndDate: Date
    var endDateSelectionType: EndDateSelectionType
    var presetYears: Int // 1-5 years for preset selection
    var startingOdometer: Int
    var allowedMilesTotal: Int
    var costPerMile: Decimal
    var reminderDayOfMonth: Int?
    var lowMilesThresholdPercent: Int
    
    init(
        leaseStartDate: Date,
        leaseEndDate: Date,
        endDateSelectionType: EndDateSelectionType = .preset,
        presetYears: Int = 3,
        startingOdometer: Int,
        allowedMilesTotal: Int,
        costPerMile: Decimal,
        reminderDayOfMonth: Int? = nil,
        lowMilesThresholdPercent: Int = 90
    ) {
        self.leaseStartDate = leaseStartDate
        self.leaseEndDate = leaseEndDate
        self.endDateSelectionType = endDateSelectionType
        self.presetYears = presetYears
        self.startingOdometer = startingOdometer
        self.allowedMilesTotal = allowedMilesTotal
        self.costPerMile = costPerMile
        self.reminderDayOfMonth = reminderDayOfMonth
        self.lowMilesThresholdPercent = lowMilesThresholdPercent
    }
    
    // Computed property to get the calculated end date based on selection type
    var calculatedEndDate: Date {
        switch endDateSelectionType {
        case .preset:
            return Calendar.current.date(byAdding: .year, value: presetYears, to: leaseStartDate) ?? leaseEndDate
        case .manual:
            return leaseEndDate
        }
    }
}
