import Foundation

struct AppSettings: Codable {
    var useKnots = true
    var useFeet = true
    var autoRefresh = false
    var interval = 120
    var demoMode = false

    func speed(_ value: Double?) -> String {
        measurement(value, factor: useKnots ? 1.94384449 : 3.6, unit: useKnots ? "kn" : "km/h")
    }

    func altitude(_ value: Double?) -> String {
        measurement(value, factor: useFeet ? 3.2808399 : 1, unit: useFeet ? "ft" : "m")
    }

    func verticalRate(_ value: Double?) -> String {
        measurement(value, factor: useFeet ? 196.850394 : 60, unit: useFeet ? "ft/min" : "m/min")
    }

    private func measurement(_ value: Double?, factor: Double, unit: String) -> String {
        guard let value else { return "N/A" }
        return "\((value * factor).formatted(.number.precision(.fractionLength(0)))) \(unit)"
    }
}
