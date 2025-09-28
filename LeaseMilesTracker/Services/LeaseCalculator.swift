import Foundation

struct LeaseSnapshot {
    let milesDriven: Int
    let remainingMiles: Int
    let monthsLeft: Int
    let daysLeft: Int
    let avgMilesPerDay: Double
    let projectedMilesAtEnd: Int
    let projectedOverage: Int
    let runningCost: Decimal
    let projectedOverageCost: Decimal
}

class LeaseCalculator {
    static func calculateSnapshot(
        settings: LeaseSettings,
        entries: [MileageEntry]
    ) -> LeaseSnapshot {
        let calendar = Calendar.current
        let today = Date()
        
        // Get latest odometer reading
        let latestOdometer = entries
            .sorted { $0.date > $1.date }
            .first?.odometer ?? settings.startingOdometer
        
        let milesDriven = max(0, latestOdometer - settings.startingOdometer)
        let remainingMiles = max(0, settings.allowedMilesTotal - milesDriven)
        
        // Calculate months left
        let monthsLeft = max(0, calendar.dateComponents([.month], from: today, to: settings.leaseEndDate).month ?? 0)
        
        // Calculate days left
        let daysLeft = max(0, calendar.dateComponents([.day], from: today, to: settings.leaseEndDate).day ?? 0)
        
        // Calculate days since lease start
        let daysSinceStart = max(1, calendar.dateComponents([.day], from: settings.leaseStartDate, to: today).day ?? 1)
        let avgMilesPerDay = Double(milesDriven) / Double(daysSinceStart)
        
        // Calculate projected miles at end
        let daysUntilEnd = max(0, calendar.dateComponents([.day], from: today, to: settings.leaseEndDate).day ?? 0)
        let projectedMilesAtEnd = milesDriven + Int(avgMilesPerDay * Double(daysUntilEnd))
        let projectedOverage = max(0, projectedMilesAtEnd - settings.allowedMilesTotal)
        
        // Calculate costs
        let runningCost = Decimal(milesDriven) * settings.costPerMile
        let projectedOverageCost = Decimal(projectedOverage) * settings.costPerMile
        
        return LeaseSnapshot(
            milesDriven: milesDriven,
            remainingMiles: remainingMiles,
            monthsLeft: monthsLeft,
            daysLeft: daysLeft,
            avgMilesPerDay: avgMilesPerDay,
            projectedMilesAtEnd: projectedMilesAtEnd,
            projectedOverage: projectedOverage,
            runningCost: runningCost,
            projectedOverageCost: projectedOverageCost
        )
    }
    
    static func shouldShowWarning(
        settings: LeaseSettings,
        snapshot: LeaseSnapshot
    ) -> Bool {
        let thresholdMiles = Int(Double(settings.allowedMilesTotal) * Double(settings.lowMilesThresholdPercent) / 100.0)
        return snapshot.milesDriven >= thresholdMiles || snapshot.projectedOverage > 0
    }
    
    static func validateOdometerEntry(
        newOdometer: Int,
        previousOdometer: Int,
        startingOdometer: Int
    ) -> ValidationResult {
        if newOdometer < startingOdometer {
            return .error("Odometer reading cannot be less than starting odometer (\(startingOdometer))")
        }
        
        if newOdometer < previousOdometer {
            return .error("Odometer reading cannot be less than previous reading (\(previousOdometer))")
        }
        
        return .valid
    }
}

enum ValidationResult {
    case valid
    case error(String)
    
    var isValid: Bool {
        if case .valid = self {
            return true
        }
        return false
    }
    
    var errorMessage: String? {
        if case .error(let message) = self {
            return message
        }
        return nil
    }
}
