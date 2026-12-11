import UIKit

enum RadarStyle {
    static let background = UIColor(red: 13/255, green: 21/255, blue: 34/255, alpha: 1)
    static let card = UIColor(red: 23/255, green: 35/255, blue: 51/255, alpha: 1)
    static let raised = UIColor(red: 29/255, green: 43/255, blue: 61/255, alpha: 1)
    static let accent = UIColor(red: 47/255, green: 145/255, blue: 240/255, alpha: 1)
    static let ice = UIColor(red: 131/255, green: 191/255, blue: 1, alpha: 1)
    static let text = UIColor(red: 241/255, green: 245/255, blue: 249/255, alpha: 1)
    static let muted = UIColor(red: 146/255, green: 164/255, blue: 186/255, alpha: 1)
    static let green = UIColor(red: 102/255, green: 211/255, blue: 172/255, alpha: 1)

    static func statusColor(_ status: AircraftStatus) -> UIColor {
        switch status {
        case .airborne: return green
        case .ground: return ice
        case .unknown: return muted
        }
    }

    static func timestamp(_ date: Date?) -> String {
        guard let date else { return "Unavailable" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "MMM d, HH:mm:ss 'UTC'"
        return formatter.string(from: date)
    }

    static func snapshotLabel(_ snapshot: AircraftSnapshot?) -> String {
        guard let snapshot else { return "Snapshot unavailable" }
        return "\(snapshot.source.rawValue) · \(timestamp(snapshot.reportTime))"
    }

    static func cell(in table: UITableView, indexPath: IndexPath) -> AircraftTableViewCell? {
        table.dequeueReusableCell(withIdentifier: "AircraftCell", for: indexPath) as? AircraftTableViewCell
    }
}
