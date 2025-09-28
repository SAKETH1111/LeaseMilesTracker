import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settings: [LeaseSettings]
    @Query(sort: \MileageEntry.date, order: .reverse) private var entries: [MileageEntry]
    
    @State private var settingsStore: LeaseSettingsStore?
    @State private var mileageStore: MileageStore?
    
    @State private var showingDeleteAlert = false
    @State private var entryToDelete: MileageEntry?
    @State private var showingEditSheet = false
    @State private var entryToEdit: MileageEntry?
    @State private var showingExportSheet = false
    @State private var exportURL: URL?
    
    init() {
        // Stores will be initialized in onAppear with the environment context
    }
    
    var body: some View {
        NavigationView {
            Group {
                if entries.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "list.bullet")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)
                        Text("No entries yet")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text("Add your first odometer reading from the Dashboard")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(entries) { entry in
                            EntryRowView(
                                entry: entry,
                                previousEntry: getPreviousEntry(for: entry),
                                startingOdometer: settings.first?.startingOdometer ?? 0
                            )
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button("Delete", role: .destructive) {
                                    entryToDelete = entry
                                    showingDeleteAlert = true
                                }
                                
                                Button("Edit") {
                                    entryToEdit = entry
                                    showingEditSheet = true
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !entries.isEmpty {
                        Button("Export") {
                            exportToCSV()
                        }
                    }
                }
            }
            .alert("Delete Entry", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    if let entry = entryToDelete {
                        mileageStore?.deleteEntry(entry)
                    }
                }
            } message: {
                Text("Are you sure you want to delete this entry?")
            }
            .fullScreenCover(isPresented: $showingEditSheet) {
                if let entry = entryToEdit {
                    EditEntryView(entry: entry)
                        .environment(\.modelContext, modelContext)
                }
            }
            .sheet(isPresented: $showingExportSheet) {
                if let url = exportURL {
                    ShareSheet(activityItems: [url])
                }
            }
        }
        .onAppear {
            // Initialize stores with the environment model context
            settingsStore = LeaseSettingsStore(modelContext: modelContext)
            mileageStore = MileageStore(modelContext: modelContext)
        }
    }
    
    private func getPreviousEntry(for entry: MileageEntry) -> MileageEntry? {
        let sortedEntries = entries.sorted { $0.date < $1.date }
        guard let currentIndex = sortedEntries.firstIndex(where: { $0.id == entry.id }),
              currentIndex > 0 else { return nil }
        return sortedEntries[currentIndex - 1]
    }
    
    private func exportToCSV() {
        guard let settings = settings.first else { return }
        
        if let url = CSVExporter.exportMileageEntries(entries, startingOdometer: settings.startingOdometer) {
            exportURL = url
            showingExportSheet = true
        }
    }
}

struct EntryRowView: View {
    let entry: MileageEntry
    let previousEntry: MileageEntry?
    let startingOdometer: Int
    
    private var delta: Int {
        let previousOdometer = previousEntry?.odometer ?? startingOdometer
        return entry.odometer - previousOdometer
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(entry.date, formatter: Formatters.date)
                    .font(.headline)
                Spacer()
                Text(entry.odometer.formattedNumber)
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            
            HStack {
                Text("+\(delta.formattedNumber) miles")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                if let notes = entry.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    HistoryView()
        .modelContainer(for: [LeaseSettings.self, MileageEntry.self], inMemory: true)
}
