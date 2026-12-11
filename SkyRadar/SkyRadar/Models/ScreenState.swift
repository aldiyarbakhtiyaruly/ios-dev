import Foundation

enum DataSource: String, Codable {
    case live = "Live"
    case cached = "Cached"
    case demo = "Demo"
}

struct AircraftSnapshot: Codable {
    let aircraft: [Aircraft]
    let region: AircraftRegion
    let reportTime: Date
    let fetchedAt: Date
    let source: DataSource

    var asCached: Self {
        Self(aircraft: aircraft, region: region, reportTime: reportTime, fetchedAt: fetchedAt, source: .cached)
    }
}

enum ScreenState {
    case idle
    case loading
    case ready
    case failed(APIError)
}
