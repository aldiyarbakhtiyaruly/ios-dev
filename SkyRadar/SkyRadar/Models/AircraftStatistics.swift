import Foundation

struct AircraftStatistics {
    let total: Int
    let airborne: Int
    let onGround: Int
    let unknownStatus: Int
    let averageSpeed: Double?
    let averageAltitude: Double?
    let altitudeBands: [Int]
    let countries: [(name: String, count: Int)]
    let activity: [VerticalActivity: Int]

    var airborneFraction: Double? {
        let known = airborne + onGround
        return known == 0 ? nil : Double(airborne) / Double(known)
    }

    init(_ aircraft: [Aircraft]) {
        total = aircraft.count
        airborne = aircraft.filter { $0.status == .airborne }.count
        onGround = aircraft.filter { $0.status == .ground }.count
        unknownStatus = total - airborne - onGround
        averageSpeed = Self.average(aircraft.compactMap(\.velocity))
        averageAltitude = Self.average(aircraft.compactMap(\.barometricAltitude))
        var bands = [0, 0, 0, 0, 0]
        for plane in aircraft {
            if plane.status == .ground {
                bands[0] += 1
            } else if let feet = plane.feet {
                let band = min(4, max(1, Int(max(0, min(30_000, feet)) / 10_000) + 1))
                bands[band] += 1
            }
        }
        altitudeBands = bands
        countries = Dictionary(grouping: aircraft, by: \.country)
            .map { ($0.key, $0.value.count) }
            .sorted { $0.1 == $1.1 ? $0.0 < $1.0 : $0.1 > $1.1 }
        activity = Dictionary(grouping: aircraft, by: \.activity).mapValues(\.count)
    }

    private static func average(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }
}
