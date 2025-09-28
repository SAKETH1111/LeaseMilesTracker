import Foundation
import SwiftUI

class CSVExporter {
    static func exportMileageEntries(_ entries: [MileageEntry], startingOdometer: Int) -> URL? {
        let sortedEntries = entries.sorted { $0.date < $1.date }
        
        var csvContent = "Date,Odometer,Delta,Notes\n"
        
        var previousOdometer = startingOdometer
        
        for entry in sortedEntries {
            let delta = entry.odometer - previousOdometer
            let dateString = DateFormatter.csvFormatter.string(from: entry.date)
            let notes = entry.notes?.replacingOccurrences(of: "\"", with: "\"\"") ?? ""
            
            csvContent += "\"\(dateString)\",\(entry.odometer),\(delta),\"\(notes)\"\n"
            
            previousOdometer = entry.odometer
        }
        
        // Save to Documents directory
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileName = "lease_mileage_\(DateFormatter.fileNameFormatter.string(from: Date())).csv"
        let fileURL = documentsPath.appendingPathComponent(fileName)
        
        do {
            try csvContent.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            print("Error writing CSV file: \(error)")
            return nil
        }
    }
}

extension DateFormatter {
    static let csvFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    
    static let fileNameFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter
    }()
}
