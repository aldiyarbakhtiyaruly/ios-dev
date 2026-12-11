import Foundation
import OrderedCollections

struct SavedAircraft: Codable {
    let aircraft: Aircraft
    let source: DataSource
}

final class SavedAircraftStore {
    private let defaults: UserDefaults
    private var identifiers: OrderedSet<String> = []
    private var records: [String: SavedAircraft] = [:]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        guard let data = defaults.data(forKey: "bookmarks"),
              let saved = try? JSONDecoder().decode([SavedAircraft].self, from: data) else { return }
        for record in saved {
            let identifier = record.aircraft.icao24
            identifiers.append(identifier)
            records[identifier] = record
        }
    }

    var all: [SavedAircraft] { identifiers.compactMap { records[$0] } }

    func contains(_ identifier: String) -> Bool { identifiers.contains(identifier) }

    func save(_ aircraft: Aircraft, source: DataSource) {
        identifiers.append(aircraft.icao24)
        records[aircraft.icao24] = SavedAircraft(aircraft: aircraft, source: source)
        persist()
    }

    func remove(_ identifier: String) {
        identifiers.remove(identifier)
        records.removeValue(forKey: identifier)
        persist()
    }

    func update(from snapshot: AircraftSnapshot) {
        let recordsToUpdate = snapshot.aircraft.filter { plane in
            guard let saved = records[plane.icao24] else { return false }
            return saved.source == snapshot.source && (plane.lastContact ?? 0) >= (saved.aircraft.lastContact ?? 0)
        }
        guard !recordsToUpdate.isEmpty else { return }
        for plane in recordsToUpdate {
            records[plane.icao24] = SavedAircraft(aircraft: plane, source: snapshot.source)
        }
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(all) { defaults.set(data, forKey: "bookmarks") }
    }
}
