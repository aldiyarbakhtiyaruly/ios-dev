import Foundation

struct AircraftPhoto {
    let data: Data
    let photographer: String
    let link: URL
}

struct AircraftPhotoService {
    struct Entry: Decodable {
        struct Thumbnail: Decodable { let src: URL }
        let thumbnail: Thumbnail
        let thumbnailLarge: Thumbnail?
        let photographer: String
        let link: URL
        var imageURL: URL { thumbnailLarge?.src ?? thumbnail.src }
    }

    private struct Response: Decodable { let photos: [Entry] }
    private let userAgent = "SkyRadar/1.0 (+https://github.com/aldiyarbakhtiyaruly/ios-dev)"

    func fetch(icao24: String) async throws -> AircraftPhoto? {
        guard icao24.count == 6, icao24.allSatisfy({ $0.isHexDigit }),
              let url = URL(string: "https://api.planespotters.net/pub/photos/hex/" + icao24.lowercased())
        else { return nil }
        let metadata = try await download(url)
        guard let entry = try Self.firstPhoto(in: metadata) else { return nil }
        try Task.checkCancellation()
        let data = try await download(entry.imageURL)
        return AircraftPhoto(data: data, photographer: entry.photographer, link: entry.link)
    }

    static func firstPhoto(in data: Data) throws -> Entry? {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(Response.self, from: data).photos.first { entry in
            guard let host = entry.imageURL.host?.lowercased() else { return false }
            return !entry.photographer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && entry.imageURL.scheme == "https"
                && (host.hasSuffix(".plnspttrs.net") || host.hasSuffix(".planespotters.net"))
                && entry.link.scheme == "https"
                && ["planespotters.net", "www.planespotters.net"].contains(entry.link.host)
        }
    }

    private func download(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: 10)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              data.count <= 3_000_000 else { throw URLError(.badServerResponse) }
        return data
    }
}
