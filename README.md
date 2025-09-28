# Lease Miles Tracker

A SwiftUI app for tracking lease mileage with local notifications and data export capabilities.

## Features

- **Dashboard**: View miles driven, remaining miles, months left, and running costs
- **Odometer Tracking**: Add and edit odometer readings with validation
- **History**: View all entries with CSV export functionality
- **Settings**: Configure lease details, reminders, and thresholds
- **Notifications**: Monthly reminders and threshold alerts
- **Data Persistence**: SwiftData for local storage

## Requirements

- iOS 17.0+
- Xcode 15.0+
- Swift 5.10

## Architecture

- **MVVM Pattern**: Clean separation of concerns
- **SwiftData**: Modern data persistence framework
- **SwiftUI**: Declarative UI framework
- **UserNotifications**: Local notification system

## Project Structure

```
LeaseMilesTracker/
├── Models/
│   ├── LeaseSettings.swift
│   └── MileageEntry.swift
├── Services/
│   ├── LeaseCalculator.swift
│   ├── NotificationManager.swift
│   └── CSVExporter.swift
├── Stores/
│   ├── LeaseSettingsStore.swift
│   └── MileageStore.swift
├── Views/
│   ├── Onboarding/
│   ├── Dashboard/
│   ├── Entries/
│   └── Settings/
├── Utils/
│   └── Formatters.swift
└── Tests/
    └── LeaseCalculatorTests.swift
```

## Getting Started

1. Open `LeaseMilesTracker.xcodeproj` in Xcode
2. Build and run the project
3. Complete the onboarding flow to set up your lease details
4. Start tracking your odometer readings

## Key Features

### Dashboard
- Real-time metrics calculation
- Warning banners for approaching limits
- Projected overage calculations

### Data Validation
- Odometer readings must be non-decreasing
- Validation against starting odometer
- Error handling with user-friendly messages

### Notifications
- Monthly reminders on configurable day
- Threshold alerts when approaching limits
- Permission handling

### Export
- CSV export of all mileage entries
- Share sheet integration
- Timestamped filenames

## Testing

Run the unit tests to verify calculation accuracy:

```bash
xcodebuild test -scheme LeaseMilesTracker -destination 'platform=iOS Simulator,name=iPhone 15'
```

## License

This project is available under the MIT License.