import XCTest
@testable import LeaseMilesTracker

final class LeaseCalculatorTests: XCTestCase {
    
    func testCalculateSnapshotWithNoEntries() {
        // Given
        let settings = LeaseSettings(
            leaseStartDate: Date(),
            leaseEndDate: Calendar.current.date(byAdding: .year, value: 3, to: Date()) ?? Date(),
            startingOdometer: 10000,
            allowedMilesTotal: 36000,
            costPerMile: 0.25
        )
        let entries: [MileageEntry] = []
        
        // When
        let snapshot = LeaseCalculator.calculateSnapshot(settings: settings, entries: entries)
        
        // Then
        XCTAssertEqual(snapshot.milesDriven, 0)
        XCTAssertEqual(snapshot.remainingMiles, 36000)
        XCTAssertEqual(snapshot.runningCost, 0)
        XCTAssertEqual(snapshot.projectedOverage, 0)
    }
    
    func testCalculateSnapshotWithSingleEntry() {
        // Given
        let startDate = Date()
        let settings = LeaseSettings(
            leaseStartDate: startDate,
            leaseEndDate: Calendar.current.date(byAdding: .year, value: 3, to: startDate) ?? startDate,
            startingOdometer: 10000,
            allowedMilesTotal: 36000,
            costPerMile: 0.25
        )
        let entry = MileageEntry(date: startDate, odometer: 15000)
        let entries = [entry]
        
        // When
        let snapshot = LeaseCalculator.calculateSnapshot(settings: settings, entries: entries)
        
        // Then
        XCTAssertEqual(snapshot.milesDriven, 5000)
        XCTAssertEqual(snapshot.remainingMiles, 31000)
        XCTAssertEqual(snapshot.runningCost, 1250) // 5000 * 0.25
    }
    
    func testCalculateSnapshotWithMultipleEntries() {
        // Given
        let startDate = Date()
        let settings = LeaseSettings(
            leaseStartDate: startDate,
            leaseEndDate: Calendar.current.date(byAdding: .year, value: 3, to: startDate) ?? startDate,
            startingOdometer: 10000,
            allowedMilesTotal: 36000,
            costPerMile: 0.25
        )
        let entry1 = MileageEntry(date: startDate, odometer: 15000)
        let entry2 = MileageEntry(date: Calendar.current.date(byAdding: .month, value: 1, to: startDate) ?? startDate, odometer: 20000)
        let entries = [entry1, entry2]
        
        // When
        let snapshot = LeaseCalculator.calculateSnapshot(settings: settings, entries: entries)
        
        // Then
        XCTAssertEqual(snapshot.milesDriven, 10000)
        XCTAssertEqual(snapshot.remainingMiles, 26000)
        XCTAssertEqual(snapshot.runningCost, 2500) // 10000 * 0.25
    }
    
    func testCalculateSnapshotWithLeasePastEndDate() {
        // Given
        let startDate = Calendar.current.date(byAdding: .year, value: -4, to: Date()) ?? Date()
        let endDate = Calendar.current.date(byAdding: .year, value: -1, to: Date()) ?? Date()
        let settings = LeaseSettings(
            leaseStartDate: startDate,
            leaseEndDate: endDate,
            startingOdometer: 10000,
            allowedMilesTotal: 36000,
            costPerMile: 0.25
        )
        let entry = MileageEntry(date: Date(), odometer: 50000)
        let entries = [entry]
        
        // When
        let snapshot = LeaseCalculator.calculateSnapshot(settings: settings, entries: entries)
        
        // Then
        XCTAssertEqual(snapshot.monthsLeft, 0) // Lease has ended
        XCTAssertEqual(snapshot.milesDriven, 40000)
        XCTAssertEqual(snapshot.remainingMiles, 0) // Over limit
    }
    
    func testCalculateSnapshotWithProjectedOverage() {
        // Given
        let startDate = Date()
        let endDate = Calendar.current.date(byAdding: .month, value: 1, to: startDate) ?? startDate
        let settings = LeaseSettings(
            leaseStartDate: startDate,
            leaseEndDate: endDate,
            startingOdometer: 10000,
            allowedMilesTotal: 1000, // Very low limit for testing
            costPerMile: 0.25
        )
        let entry = MileageEntry(date: startDate, odometer: 15000)
        let entries = [entry]
        
        // When
        let snapshot = LeaseCalculator.calculateSnapshot(settings: settings, entries: entries)
        
        // Then
        XCTAssertEqual(snapshot.milesDriven, 5000)
        XCTAssertTrue(snapshot.projectedOverage > 0) // Should project overage
        XCTAssertTrue(snapshot.projectedOverageCost > 0)
    }
    
    func testShouldShowWarningWhenOverThreshold() {
        // Given
        let settings = LeaseSettings(
            leaseStartDate: Date(),
            leaseEndDate: Calendar.current.date(byAdding: .year, value: 3, to: Date()) ?? Date(),
            startingOdometer: 10000,
            allowedMilesTotal: 36000,
            costPerMile: 0.25,
            lowMilesThresholdPercent: 90
        )
        let snapshot = LeaseSnapshot(
            milesDriven: 33000, // 91.7% of 36000
            remainingMiles: 3000,
            monthsLeft: 12,
            daysLeft: 365,
            avgMilesPerDay: 30.0,
            projectedMilesAtEnd: 36000,
            projectedOverage: 0,
            runningCost: 8250,
            projectedOverageCost: 0
        )
        
        // When
        let shouldShowWarning = LeaseCalculator.shouldShowWarning(settings: settings, snapshot: snapshot)
        
        // Then
        XCTAssertTrue(shouldShowWarning)
    }
    
    func testShouldShowWarningWithProjectedOverage() {
        // Given
        let settings = LeaseSettings(
            leaseStartDate: Date(),
            leaseEndDate: Calendar.current.date(byAdding: .year, value: 3, to: Date()) ?? Date(),
            startingOdometer: 10000,
            allowedMilesTotal: 36000,
            costPerMile: 0.25,
            lowMilesThresholdPercent: 90
        )
        let snapshot = LeaseSnapshot(
            milesDriven: 20000, // Below threshold
            remainingMiles: 16000,
            monthsLeft: 12,
            daysLeft: 365,
            avgMilesPerDay: 30.0,
            projectedMilesAtEnd: 40000, // Over limit
            projectedOverage: 4000,
            runningCost: 5000,
            projectedOverageCost: 1000
        )
        
        // When
        let shouldShowWarning = LeaseCalculator.shouldShowWarning(settings: settings, snapshot: snapshot)
        
        // Then
        XCTAssertTrue(shouldShowWarning)
    }
    
    func testValidateOdometerEntryValid() {
        // Given
        let newOdometer = 15000
        let previousOdometer = 10000
        let startingOdometer = 5000
        
        // When
        let result = LeaseCalculator.validateOdometerEntry(
            newOdometer: newOdometer,
            previousOdometer: previousOdometer,
            startingOdometer: startingOdometer
        )
        
        // Then
        XCTAssertTrue(result.isValid)
        XCTAssertNil(result.errorMessage)
    }
    
    func testValidateOdometerEntryBelowStarting() {
        // Given
        let newOdometer = 4000
        let previousOdometer = 10000
        let startingOdometer = 5000
        
        // When
        let result = LeaseCalculator.validateOdometerEntry(
            newOdometer: newOdometer,
            previousOdometer: previousOdometer,
            startingOdometer: startingOdometer
        )
        
        // Then
        XCTAssertFalse(result.isValid)
        XCTAssertNotNil(result.errorMessage)
        XCTAssertTrue(result.errorMessage?.contains("starting odometer") == true)
    }
    
    func testValidateOdometerEntryBelowPrevious() {
        // Given
        let newOdometer = 8000
        let previousOdometer = 10000
        let startingOdometer = 5000
        
        // When
        let result = LeaseCalculator.validateOdometerEntry(
            newOdometer: newOdometer,
            previousOdometer: previousOdometer,
            startingOdometer: startingOdometer
        )
        
        // Then
        XCTAssertFalse(result.isValid)
        XCTAssertNotNil(result.errorMessage)
        XCTAssertTrue(result.errorMessage?.contains("previous reading") == true)
    }
}

