import Foundation

final class AircraftCache {
    private let directory: URL?

    init(directory: URL? = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first) {
        self.directory = directory?.appendingPathComponent("Airspace", isDirectory: true)
    }

    func save(_ snapshot: AircraftSnapshot) throws {
        guard let directory, let url = file(for: snapshot.region) else { return }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(snapshot).write(to: url, options: .atomic)
    }

    func load(region: AircraftRegion) -> AircraftSnapshot? {
        guard let url = file(for: region),
              let data = try? Data(contentsOf: url),
              let snapshot = try? JSONDecoder().decode(AircraftSnapshot.self, from: data),
              snapshot.region == region else { return nil }
        return snapshot.asCached
    }

    private func file(for region: AircraftRegion) -> URL? {
        directory?.appendingPathComponent(region.rawValue + ".json")
    }
}
