import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settings: [LeaseSettings]
    @Query private var entries: [MileageEntry]
    
    @StateObject private var settingsStore: LeaseSettingsStore
    @StateObject private var mileageStore: MileageStore
    @StateObject private var notificationManager = NotificationManager.shared
    
    @State private var showingAddEntry = false
    @State private var showingWarning = false
    
    init() {
        // We'll initialize the stores properly in onAppear
        do {
            let container = try ModelContainer(for: LeaseSettings.self, MileageEntry.self)
            _settingsStore = StateObject(wrappedValue: LeaseSettingsStore(modelContext: ModelContext(container)))
            _mileageStore = StateObject(wrappedValue: MileageStore(modelContext: ModelContext(container)))
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    if let settings = settings.first {
                        DashboardContent(settings: settings, entries: entries, showingAddEntry: $showingAddEntry)
                    } else {
                        Text("No lease settings found")
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
            }
            .navigationTitle("Dashboard")
        }
        .sheet(isPresented: $showingAddEntry) {
            AddEntryView()
        }
        .onAppear {
            // Stores are already initialized in init()
        }
    }
}

struct DashboardContent: View {
    let settings: LeaseSettings
    let entries: [MileageEntry]
    @Binding var showingAddEntry: Bool
    
    var body: some View {
        VStack(spacing: 16) {
            DashboardMetrics(settings: settings, entries: entries)
            AddEntryButton(showingAddEntry: $showingAddEntry)
        }
    }
}

struct DashboardMetrics: View {
    let settings: LeaseSettings
    let entries: [MileageEntry]
    
    var body: some View {
        let snapshot = LeaseCalculator.calculateSnapshot(settings: settings, entries: entries)
        let shouldShowWarning = LeaseCalculator.shouldShowWarning(settings: settings, snapshot: snapshot)
        
        VStack(spacing: 16) {
            // Warning banner
            if shouldShowWarning {
                WarningBanner(
                    settings: settings,
                    snapshot: snapshot,
                    isProjectedOverage: snapshot.projectedOverage > 0
                )
            }
            
            // Metric cards
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                MetricCard(
                    title: "Miles Driven",
                    value: "\(snapshot.milesDriven)",
                    subtitle: "of \(settings.allowedMilesTotal)",
                    color: .blue,
                    systemImage: "speedometer"
                )
                
                MetricCard(
                    title: "Remaining",
                    value: "\(snapshot.remainingMiles)",
                    subtitle: "miles left",
                    color: snapshot.remainingMiles > 0 ? .green : .red,
                    systemImage: "checkmark.circle"
                )
                
                MetricCard(
                    title: "Months Left",
                    value: "\(snapshot.monthsLeft)",
                    subtitle: "months",
                    color: .orange,
                    systemImage: "calendar"
                )
                
                MetricCard(
                    title: "Running Cost",
                    value: snapshot.runningCost.formatted(.currency(code: "USD")),
                    subtitle: "so far",
                    color: .purple,
                    systemImage: "dollarsign.circle"
                )
            }
            
            // Projected overage section
            if snapshot.projectedOverage > 0 {
                ProjectedOverageCard(snapshot: snapshot)
            }
        }
    }
}

struct AddEntryButton: View {
    @Binding var showingAddEntry: Bool
    
    var body: some View {
        Button(action: {
            showingAddEntry = true
        }) {
            HStack {
                Image(systemName: "plus.circle.fill")
                Text("Update Odometer")
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .cornerRadius(12)
        }
        .padding(.top, 8)
    }
}

struct WarningBanner: View {
    let settings: LeaseSettings
    let snapshot: LeaseSnapshot
    let isProjectedOverage: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            WarningHeader()
            WarningContent(settings: settings, snapshot: snapshot, isProjectedOverage: isProjectedOverage)
        }
        .padding()
        .background(Color.orange.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.orange.opacity(0.3), lineWidth: 1)
        )
    }
}

struct WarningHeader: View {
    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text("Warning")
                .font(.headline)
                .foregroundColor(.orange)
            Spacer()
        }
    }
}

struct WarningContent: View {
    let settings: LeaseSettings
    let snapshot: LeaseSnapshot
    let isProjectedOverage: Bool
    
    var body: some View {
        if isProjectedOverage {
            VStack(alignment: .leading, spacing: 4) {
                Text("You're projected to exceed your lease mileage by \(snapshot.projectedOverage) miles.")
                    .font(.subheadline)
                    .foregroundColor(.primary)
                
                Text("Projected overage cost: \(snapshot.projectedOverageCost.formatted(.currency(code: "USD")))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        } else {
            Text("You've used \(Int(Double(snapshot.milesDriven) / Double(settings.allowedMilesTotal) * 100))% of your allowed miles.")
                .font(.subheadline)
                .foregroundColor(.primary)
        }
    }
}

struct ProjectedOverageCard: View {
    let snapshot: LeaseSnapshot
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.red)
                Text("Projected Overage")
                    .font(.headline)
                    .foregroundColor(.red)
                Spacer()
            }
            
            Text("Projected miles at lease end: \(snapshot.projectedMilesAtEnd)")
                .font(.subheadline)
                .foregroundColor(.primary)
            
            Text("Overage: \(snapshot.projectedOverage) miles")
                .font(.subheadline)
                .foregroundColor(.primary)
            
            Text("Projected overage cost: \(snapshot.projectedOverageCost.formatted(.currency(code: "USD")))")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.red.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.red.opacity(0.3), lineWidth: 1)
        )
    }
}

#Preview {
    DashboardView()
        .modelContainer(for: [LeaseSettings.self, MileageEntry.self], inMemory: true)
}
