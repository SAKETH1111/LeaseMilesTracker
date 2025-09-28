import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settings: [LeaseSettings]
    @Query private var entries: [MileageEntry]
    
    @State private var settingsStore: LeaseSettingsStore?
    @State private var mileageStore: MileageStore?
    @StateObject private var notificationManager = NotificationManager.shared
    
    @State private var showingAddEntry = false
    @State private var showingWarning = false
    
    init() {
        // Stores will be initialized in onAppear with the environment context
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
            // Initialize stores with the environment model context
            settingsStore = LeaseSettingsStore(modelContext: modelContext)
            mileageStore = MileageStore(modelContext: modelContext)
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
            MonthlyAnalysisView(settings: settings, entries: entries)
            AddEntryButton(showingAddEntry: $showingAddEntry)
            DisclaimerView()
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
                    title: "Time Left",
                    value: "\(snapshot.monthsLeft)m \(snapshot.daysLeft % 30)d",
                    subtitle: "months and days",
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

struct MonthlyAnalysisView: View {
    let settings: LeaseSettings
    let entries: [MileageEntry]
    
    var body: some View {
        let snapshot = LeaseCalculator.calculateSnapshot(settings: settings, entries: entries)
        let analysis = calculateMonthlyAnalysis(settings: settings, snapshot: snapshot)
        
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .foregroundColor(.blue)
                Text("Monthly Analysis")
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            VStack(spacing: 8) {
                MonthlyPacingCard(analysis: analysis)
                MonthlyRecommendationCard(analysis: analysis)
                MonthlyTrendCard(analysis: analysis)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(.systemGray4), lineWidth: 0.5)
        )
    }
    
    private func calculateMonthlyAnalysis(settings: LeaseSettings, snapshot: LeaseSnapshot) -> MonthlyAnalysis {
        let totalMonths = Calendar.current.dateComponents([.month], from: settings.leaseStartDate, to: settings.leaseEndDate).month ?? 1
        let monthsElapsed = Calendar.current.dateComponents([.month], from: settings.leaseStartDate, to: Date()).month ?? 0
        // Use the same months calculation as the main calculator for consistency
        let monthsRemaining = snapshot.monthsLeft
        
        let monthlyAllowance = settings.allowedMilesTotal / totalMonths
        let currentMonthlyAverage = monthsElapsed > 0 ? snapshot.milesDriven / monthsElapsed : 0
        let recommendedMonthlyMiles = snapshot.remainingMiles / monthsRemaining
        
        let isOnTrack = currentMonthlyAverage <= monthlyAllowance
        // Use the same projected overage calculation as the main calculator for consistency
        let projectedOverage = snapshot.projectedOverage
        
        return MonthlyAnalysis(
            monthlyAllowance: monthlyAllowance,
            currentMonthlyAverage: currentMonthlyAverage,
            recommendedMonthlyMiles: recommendedMonthlyMiles,
            isOnTrack: isOnTrack,
            projectedOverage: projectedOverage,
            monthsRemaining: monthsRemaining,
            daysRemaining: snapshot.daysLeft,
            totalMonths: totalMonths
        )
    }
}

struct MonthlyAnalysis {
    let monthlyAllowance: Int
    let currentMonthlyAverage: Int
    let recommendedMonthlyMiles: Int
    let isOnTrack: Bool
    let projectedOverage: Int
    let monthsRemaining: Int
    let daysRemaining: Int
    let totalMonths: Int
}

struct MonthlyPacingCard: View {
    let analysis: MonthlyAnalysis
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Current Pacing")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            HStack {
                VStack(alignment: .leading) {
                    Text("Required Miles")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(analysis.monthlyAllowance) miles")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("Your Average")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(analysis.currentMonthlyAverage) miles")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(analysis.isOnTrack ? .green : .red)
                }
            }
            
            // Progress bar
            let progress = Double(analysis.currentMonthlyAverage) / Double(analysis.monthlyAllowance)
            ProgressView(value: min(progress, 1.0))
                .progressViewStyle(LinearProgressViewStyle(tint: analysis.isOnTrack ? .green : .red))
        }
    }
}

struct MonthlyRecommendationCard: View {
    let analysis: MonthlyAnalysis
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Recommendation")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            if analysis.isOnTrack {
                Text("✅ You're on track! Keep driving at your current pace of \(analysis.currentMonthlyAverage) miles per month.")
                    .font(.caption)
                    .foregroundColor(.green)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text("⚠️ You're driving too much. To stay within your lease limit:")
                        .font(.caption)
                        .foregroundColor(.orange)
                    
                    Text("• Drive no more than \(analysis.recommendedMonthlyMiles) miles per month")
                        .font(.caption)
                        .foregroundColor(.primary)
                        .padding(.leading, 8)
                    
                    if analysis.projectedOverage > 0 {
                        Text("• Or reduce by \(analysis.currentMonthlyAverage - analysis.recommendedMonthlyMiles) miles per month")
                            .font(.caption)
                            .foregroundColor(.primary)
                            .padding(.leading, 8)
                    }
                }
            }
        }
    }
}

struct MonthlyTrendCard: View {
    let analysis: MonthlyAnalysis
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Projection")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            HStack {
                VStack(alignment: .leading) {
                    Text("Time Remaining")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(analysis.monthsRemaining)m \(analysis.daysRemaining % 30)d")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("Projected Overage")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(analysis.projectedOverage > 0 ? "+\(analysis.projectedOverage) miles" : "On track")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(analysis.projectedOverage > 0 ? .red : .green)
                }
            }
        }
    }
}

struct DisclaimerView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "info.circle")
                    .foregroundColor(.secondary)
                Text("Legal Disclaimer")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
            }
            
            Text("This app provides estimates and calculations for informational purposes only. Mileage calculations, projections, and cost estimates are approximations and should not be considered as legal, financial, or professional advice. Always verify information with your lease agreement and consult with appropriate professionals for legal and financial decisions.")
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.leading)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(.systemGray4), lineWidth: 0.5)
        )
    }
}

#Preview {
    DashboardView()
        .modelContainer(for: [LeaseSettings.self, MileageEntry.self], inMemory: true)
}
