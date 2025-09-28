import Foundation
import SwiftData

@Model
final class LeaseSettings {
    var leaseStartDate: Date
    var leaseEndDate: Date
    var startingOdometer: Int
    var allowedMilesTotal: Int
    var costPerMile: Decimal
    var reminderDayOfMonth: Int?
    var lowMilesThresholdPercent: Int
    
    init(
        leaseStartDate: Date,
        leaseEndDate: Date,
        startingOdometer: Int,
        allowedMilesTotal: Int,
        costPerMile: Decimal,
        reminderDayOfMonth: Int? = nil,
        lowMilesThresholdPercent: Int = 90
    ) {
        self.leaseStartDate = leaseStartDate
        self.leaseEndDate = leaseEndDate
        self.startingOdometer = startingOdometer
        self.allowedMilesTotal = allowedMilesTotal
        self.costPerMile = costPerMile
        self.reminderDayOfMonth = reminderDayOfMonth
        self.lowMilesThresholdPercent = lowMilesThresholdPercent
    }
}
