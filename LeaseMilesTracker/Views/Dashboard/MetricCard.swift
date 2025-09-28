import SwiftUI

struct MetricCard: View {
    let title: String
    let value: String
    let subtitle: String?
    let color: Color
    let systemImage: String
    
    init(title: String, value: String, subtitle: String? = nil, color: Color = .blue, systemImage: String) {
        self.title = title
        self.value = value
        self.subtitle = subtitle
        self.color = color
        self.systemImage = systemImage
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: systemImage)
                    .foregroundColor(color)
                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
}

#Preview {
    LazyVGrid(columns: [
        GridItem(.flexible()),
        GridItem(.flexible())
    ], spacing: 16) {
        MetricCard(
            title: "Miles Driven",
            value: "12,345",
            subtitle: "of 36,000",
            color: .blue,
            systemImage: "speedometer"
        )
        
        MetricCard(
            title: "Remaining",
            value: "23,655",
            subtitle: "miles left",
            color: .green,
            systemImage: "checkmark.circle"
        )
        
        MetricCard(
            title: "Months Left",
            value: "18",
            subtitle: "months",
            color: .orange,
            systemImage: "calendar"
        )
        
        MetricCard(
            title: "Running Cost",
            value: "$3,086.25",
            subtitle: "so far",
            color: .purple,
            systemImage: "dollarsign.circle"
        )
    }
    .padding()
}
