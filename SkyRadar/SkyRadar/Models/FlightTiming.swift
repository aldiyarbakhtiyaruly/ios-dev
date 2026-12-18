import CoreLocation

// A published timetable is not a live confirmation of a departure or a landing.
struct FlightSchedule: Equatable {
    let departure: Date
    let arrival: Date
    let zone: TimeZone

    // https://www.flight.info/FS7352 — winter timetable for the flight in the example.
    static func lookup(_ callsign: String, at date: Date) -> (FlightRoute, FlightSchedule)? {
        guard ["AYN7352", "FS7352"].contains(callsign),
              let zone = TimeZone(identifier: "Asia/Almaty") else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = day.year, let month = day.month, let number = day.day,
              (20261202...20270327).contains(year * 10000 + month * 100 + number),
              let departure = calendar.date(bySettingHour: 18, minute: 10, second: 0, of: date),
              let arrival = calendar.date(bySettingHour: 19, minute: 35, second: 0, of: date)
        else { return nil }
        let route = FlightRoute(callsign: callsign, callsignIcao: "AYN7352", callsignIata: "FS7352",
            airline: .init(name: "FlyArystan"),
            origin: .init(iataCode: "PLX", icaoCode: "UASS", municipality: "Semey", name: nil,
                          latitude: 50.352, longitude: 80.234),
            midpoint: nil,
            destination: .init(iataCode: "NQZ", icaoCode: "UACC", municipality: "Astana", name: nil,
                               latitude: 51.022, longitude: 71.467))
        return (route, FlightSchedule(departure: departure, arrival: arrival, zone: zone))
    }
}

struct FlightTiming {
    var departure: Date?
    var arrival: Date?
    var fraction: Float?
    var remaining: Int?
    var minutes: Int?
    var caption = "Flight times unavailable"
    var zone = TimeZone.current
    var reference: Date
    var scheduled = false
    private var simulated = false

    var departureText: String { time(departure) }
    var arrivalText: String { time(arrival) }
    var shortCaption: String {
        if simulated { return "Demo · Your time" }
        if scheduled { return "Scheduled · Kazakhstan time" }
        return departure == nil ? "Times unavailable" : "Estimated · Your time"
    }

    init(plane: Aircraft, route: FlightRoute, source: DataSource, now: Date = Date()) {
        reference = plane.timePosition.map(Date.init(timeIntervalSince1970:)) ?? plane.contactDate ?? now
        if source == .demo, let sample = DemoFlights.find(route.callsign) {
            simulated = true
            departure = reference.addingTimeInterval(Double(sample.departure * 60))
            arrival = reference.addingTimeInterval(Double(sample.arrival * 60))
            if plane.status == .airborne { minutes = sample.arrival }
            caption = "Demo · Simulated times · Your time"
        }
        let schedule = FlightSchedule.lookup(route.callsign, at: reference)
        if let (planned, times) = schedule, route.origin.code == planned.origin.code,
           route.destination.code == planned.destination.code, source == .live {
            scheduled = true
            departure = times.departure
            arrival = times.arrival
            zone = times.zone
            caption = "Scheduled · Kazakhstan time · Flight.info"
        }
        guard let point = plane.coordinate, route.midpoint == nil, route.fits(point) else { return }
        let here = CLLocation(latitude: point.latitude, longitude: point.longitude)
        let start = CLLocation(latitude: route.origin.latitude, longitude: route.origin.longitude)
        let end = CLLocation(latitude: route.destination.latitude, longitude: route.destination.longitude)
        let flown = here.distance(from: start)
        let left = here.distance(from: end)
        remaining = Int((left / 1000).rounded())
        fraction = Float(flown / (flown + left))
        if scheduled, let arrival, arrival > reference, plane.status == .airborne {
            minutes = Int((arrival.timeIntervalSince(reference) / 60).rounded(.up))
        }
        guard !simulated, !scheduled, source != .cached, plane.status == .airborne,
              plane.timePosition != nil, let speed = plane.velocity, (80...400).contains(speed),
              source == .demo || (-5...120).contains(now.timeIntervalSince(reference)),
              left / speed < 86_400, flown / speed < 86_400 else { return }
        // Both times use the same constant-speed approximation from the last position report.
        departure = reference.addingTimeInterval(-flown / speed)
        arrival = reference.addingTimeInterval(left / speed)
        minutes = Int((left / speed / 60).rounded(.up))
        caption = "Estimated at current speed · Your time"
    }

    func time(_ date: Date?) -> String {
        guard let date else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        formatter.dateFormat = calendar.isDate(date, inSameDayAs: reference) ? "HH:mm" : "HH:mm · MMM d"
        return formatter.string(from: date)
    }

    var distanceSummary: String? {
        guard let remaining else { return nil }
        let distance = "\(remaining.formatted()) km to destination"
        guard let minutes else { return distance }
        let duration = minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
        if scheduled { return "\(remaining.formatted()) km · \(duration) to scheduled arrival" }
        return "\(distance) · about \(duration)"
    }
}
