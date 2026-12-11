import Foundation

enum APIError: Error, Equatable {
    case connection
    case timeout
    case invalidResponse
    case invalidJSON
    case emptyResponse
    case unauthorized
    case rateLimited(retryAt: Date?, remaining: Int?)
    case server(Int)
    case demoUnavailable

    var title: String {
        switch self {
        case .connection: return "Connection lost"
        case .timeout: return "Request timed out"
        case .rateLimited: return "Update limit reached"
        case .unauthorized: return "OpenSky access unavailable"
        case .demoUnavailable: return "Demo data unavailable"
        default: return "Unable to load aircraft"
        }
    }

    var message: String {
        switch self {
        case .connection: return "Check your connection and try again."
        case .timeout: return "OpenSky took too long to respond."
        case .invalidResponse: return "OpenSky returned an invalid response."
        case .invalidJSON: return "OpenSky returned an unreadable snapshot."
        case .emptyResponse: return "OpenSky returned an empty response body."
        case .unauthorized: return "The public request was denied. You can enable Demo Mode in Settings."
        case .rateLimited: return "Live updates are paused. Cached aircraft are available if previously downloaded."
        case .server(let code): return "OpenSky returned HTTP \(code)."
        case .demoUnavailable: return "The bundled sample could not be loaded."
        }
    }

    var icon: String {
        switch self {
        case .connection: return "wifi.slash"
        case .timeout, .rateLimited: return "stopwatch"
        default: return "exclamationmark.circle"
        }
    }
}
