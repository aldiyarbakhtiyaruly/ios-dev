import Foundation

struct AircraftFilter: Equatable {
    enum Status: String, CaseIterable {
        case all = "All"
        case airborne = "Airborne"
        case ground = "On Ground"
    }

    enum Sort: String, CaseIterable {
        case name = "Name"
        case altitude = "Altitude"
        case speed = "Speed"
        case lastUpdate = "Last update"
    }

    var region: AircraftRegion = .switzerland
    var status: Status = .all
    var maximumAltitude: Double?
    var maximumSpeed: Double?
    var sort: Sort = .altitude

    func apply(to aircraft: [Aircraft]) -> [Aircraft] {
        aircraft.filter { plane in
            let matchesStatus = status == .all || (status == .airborne && plane.status == .airborne)
                || (status == .ground && plane.status == .ground)
            return matchesStatus && allows(plane.barometricAltitude, maximum: maximumAltitude)
                && allows(plane.velocity, maximum: maximumSpeed)
        }.sorted { first, second in
            switch sort {
            case .name:
                let order = first.name.localizedCaseInsensitiveCompare(second.name)
                return order == .orderedSame ? first.icao24 < second.icao24 : order == .orderedAscending
            case .altitude: return higher(first.barometricAltitude, second.barometricAltitude, first, second)
            case .speed: return higher(first.velocity, second.velocity, first, second)
            case .lastUpdate: return higher(first.lastContact, second.lastContact, first, second)
            }
        }
    }

    private func allows(_ value: Double?, maximum: Double?) -> Bool {
        guard let maximum else { return true }
        guard let value else { return false }
        return value <= maximum
    }

    private func higher(_ lhs: Double?, _ rhs: Double?, _ first: Aircraft, _ second: Aircraft) -> Bool {
        if lhs == rhs { return first.icao24 < second.icao24 }
        return (lhs ?? -.infinity) > (rhs ?? -.infinity)
    }
}
