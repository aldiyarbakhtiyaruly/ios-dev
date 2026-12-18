import Foundation

struct AircraftModelService {
    struct Record: Decodable {
        let hex: String
        let manufacturer: String?
        let type: String?
        let icaoTypeCode: String?
        let registration: String?

        var model: String? {
            let parts = [manufacturer, type, icaoTypeCode].map {
                $0?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            }
            let maker = parts[0]
            let model = parts[1].isEmpty ? parts[2] : parts[1]
            guard !model.isEmpty else { return maker.isEmpty ? nil : maker }
            if maker.isEmpty || model.lowercased().hasPrefix(maker.lowercased()) { return model }
            return "\(maker) \(model)"
        }
    }

    func fetch(_ identifier: String) async throws -> Record? {
        guard identifier.count == 6, identifier.allSatisfy({ $0.isHexDigit }),
              let url = URL(string: "https://hexdb.io/api/v2/aircraft/" + identifier.lowercased()) else { return nil }
        let (data, response) = try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 9))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let record = try decoder.decode(Record.self, from: data)
        return record.hex.lowercased() == identifier.lowercased() ? record : nil
    }
}
