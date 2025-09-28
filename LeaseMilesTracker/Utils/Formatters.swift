import Foundation

struct Formatters {
    static let currency: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter
    }()
    
    static let number: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ","
        return formatter
    }()
    
    static let date: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter
    }()
    
    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return formatter
    }()
    
    static let decimal: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter
    }()
}

extension Decimal {
    var currencyString: String {
        return Formatters.currency.string(from: NSDecimalNumber(decimal: self)) ?? "$0.00"
    }
}

extension Int {
    var formattedNumber: String {
        return Formatters.number.string(from: NSNumber(value: self)) ?? "0"
    }
}

extension Double {
    var formattedDecimal: String {
        return Formatters.decimal.string(from: NSNumber(value: self)) ?? "0.00"
    }
}
