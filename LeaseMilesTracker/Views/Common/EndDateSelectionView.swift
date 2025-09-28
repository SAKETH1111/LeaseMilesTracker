import SwiftUI
import SwiftData

struct EndDateSelectionView: View {
    @Binding var selectionType: EndDateSelectionType
    @Binding var presetYears: Int
    @Binding var manualEndDate: Date
    let leaseStartDate: Date
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Lease End Date")
                .font(.headline)
            
            // Selection type picker
            Picker("End Date Type", selection: $selectionType) {
                Text("Preset Duration").tag(EndDateSelectionType.preset)
                Text("Manual Date").tag(EndDateSelectionType.manual)
            }
            .pickerStyle(SegmentedPickerStyle())
            
            // Content based on selection
            if selectionType == .preset {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Lease Duration")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Picker("Years", selection: $presetYears) {
                        ForEach(1...5, id: \.self) { year in
                            Text("\(year) \(year == 1 ? "Year" : "Years")")
                                .tag(year)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    
                    // Show calculated end date
                    HStack {
                        Text("End Date:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(calculatedEndDate, style: .date)
                            .font(.caption)
                            .foregroundColor(.primary)
                    }
                    .padding(.top, 4)
                }
                .padding(.vertical, 8)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Select End Date")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    DatePicker(
                        "Lease End Date",
                        selection: $manualEndDate,
                        in: leaseStartDate...,
                        displayedComponents: .date
                    )
                    .datePickerStyle(CompactDatePickerStyle())
                }
                .padding(.vertical, 8)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .onChange(of: selectionType) { _, newType in
            if newType == .preset {
                // Update manual date to calculated date when switching to preset
                manualEndDate = calculatedEndDate
            }
        }
        .onChange(of: presetYears) { _, _ in
            if selectionType == .preset {
                // Update manual date when preset years change
                manualEndDate = calculatedEndDate
            }
        }
        .onChange(of: leaseStartDate) { _, _ in
            if selectionType == .preset {
                // Update manual date when start date changes
                manualEndDate = calculatedEndDate
            }
        }
    }
    
    private var calculatedEndDate: Date {
        Calendar.current.date(byAdding: .year, value: presetYears, to: leaseStartDate) ?? leaseStartDate
    }
}

#Preview {
    @Previewable @State var selectionType: EndDateSelectionType = .preset
    @Previewable @State var presetYears: Int = 3
    @Previewable @State var manualEndDate: Date = Calendar.current.date(byAdding: .year, value: 3, to: Date()) ?? Date()
    
    return EndDateSelectionView(
        selectionType: $selectionType,
        presetYears: $presetYears,
        manualEndDate: $manualEndDate,
        leaseStartDate: Date()
    )
    .padding()
}
