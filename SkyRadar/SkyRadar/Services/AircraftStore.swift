import Foundation

// Shared model state for the four tabs. Controllers observe changes on the main thread.
final class AircraftStore {
    static let shared = AircraftStore()
    static let didChange = Notification.Name("AircraftStoreDidChange")
    private let live = AircraftService()
    private let demo = MockAircraftService()
    private let cache = AircraftCache()
    private let defaults = UserDefaults.standard
    let bookmarks = SavedAircraftStore()

    private(set) var filter = AircraftFilter()
    private(set) var settings = AppSettings()
    private(set) var state = ScreenState.idle
    private(set) var snapshot: AircraftSnapshot?
    private(set) var credits: Int?
    private(set) var retryAt: Date?
    private(set) var tracks: [String: FlightTrack] = [:]
    private var blockedUntil: Date?
    private var activeRequest: (id: UUID, region: AircraftRegion, isDemo: Bool)?
    private var timer: Timer?
    private var isActive = false
    private var lastRequestDate: Date?

    #if DEBUG
    private var previewState = ProcessInfo.processInfo.arguments.dropFirst().first {
        ["-SkyRadarPreviewLoading", "-SkyRadarPreviewConnection", "-SkyRadarPreviewRateLimit"].contains($0)
    }
    private(set) var isPreviewingState = false
    #else
    let isPreviewingState = false
    #endif

    private init() {
        if let data = defaults.data(forKey: "settings"),
           let saved = try? JSONDecoder().decode(AppSettings.self, from: data) { settings = saved }
        if ProcessInfo.processInfo.arguments.contains("-SkyRadarDemo") { settings.demoMode = true }
        blockedUntil = defaults.object(forKey: "openSkyBlockedUntil") as? Date
        retryAt = defaults.object(forKey: "openSkyRetryAt") as? Date
        if let region = defaults.string(forKey: "region").flatMap(AircraftRegion.init(rawValue:)) {
            filter.region = region
        }
    }

    var aircraft: [Aircraft] { snapshot?.aircraft ?? [] }
    var filtered: [Aircraft] { filter.apply(to: aircraft) }
    var cached: AircraftSnapshot? { cache.load(region: filter.region) }
    var lastSuccessfulUpdate: Date? {
        if snapshot?.source == .live { return snapshot?.fetchedAt }
        return cached?.fetchedAt
    }

    var recents: [String] { defaults.stringArray(forKey: "recentSearches") ?? [] }

    func recordSearch(_ term: String) {
        let trimmed = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let others = recents.filter { $0.caseInsensitiveCompare(trimmed) != .orderedSame }
        defaults.set(Array(([trimmed] + others).prefix(6)), forKey: "recentSearches")
    }

    func removeSearch(_ term: String) {
        defaults.set(recents.filter { $0 != term }, forKey: "recentSearches")
    }

    func clearSearches() { defaults.removeObject(forKey: "recentSearches") }

    func startUpdates() {
        isActive = true
        if case .idle = state { refresh() }
        scheduleTimer()
    }

    func stopUpdates() {
        isActive = false
        timer?.invalidate()
        timer = nil
    }

    func apply(_ newFilter: AircraftFilter) {
        let regionChanged = newFilter.region != filter.region
        filter = newFilter
        defaults.set(filter.region.rawValue, forKey: "region")
        guard regionChanged else { publish(); return }
        tracks.removeAll()
        snapshot = nil
        refresh()
    }

    func updateSettings(_ newSettings: AppSettings) {
        let modeChanged = newSettings.demoMode != settings.demoMode
        settings = newSettings
        if let data = try? JSONEncoder().encode(settings) { defaults.set(data, forKey: "settings") }
        if modeChanged {
            tracks.removeAll()
            snapshot = nil
            refresh()
        } else {
            publish()
        }
        scheduleTimer()
    }

    func refresh() {
        let region = filter.region
        let isDemo = settings.demoMode
        #if DEBUG
        if isDemo, let previewState {
            self.previewState = nil
            switch previewState {
            case "-SkyRadarPreviewConnection": preview(.failed(.connection))
            case "-SkyRadarPreviewRateLimit": preview(.failed(.rateLimited(retryAt: nil, remaining: nil)))
            default: preview(.loading)
            }
            return
        }
        isPreviewingState = false
        #endif
        if let activeRequest, activeRequest.region == region, activeRequest.isDemo == isDemo { return }
        if !isDemo, let blockedUntil, blockedUntil > Date() {
            state = .failed(.rateLimited(retryAt: retryAt, remaining: credits))
            publish()
            return
        }

        let id = UUID()
        activeRequest = (id, region, isDemo)
        state = .loading
        if !isDemo { lastRequestDate = Date() }
        publish()
        let service: AircraftServiceProtocol = isDemo ? demo : live
        service.fetch(region: region) { [weak self] result in
            self?.finish(result, requestID: id, region: region, isDemo: isDemo)
        }
    }

    private func finish(_ result: Result<AircraftLoad, APIError>, requestID: UUID,
                        region: AircraftRegion, isDemo: Bool) {
        if case .failure(.rateLimited(let date, let remaining)) = result {
            retryAt = date
            credits = remaining
            // An undocumented cooldown is internal and never presented as API retry metadata.
            blockedUntil = max(date ?? .distantPast, Date().addingTimeInterval(60))
            defaults.set(blockedUntil, forKey: "openSkyBlockedUntil")
            defaults.set(retryAt, forKey: "openSkyRetryAt")
        }

        if case .success(let load) = result, load.snapshot.source == .live {
            // A slow response must not replace a newer cached snapshot.
            let previousTime = cache.load(region: region)?.reportTime ?? .distantPast
            if load.snapshot.reportTime >= previousTime {
                do { try cache.save(load.snapshot) }
                catch { NSLog("SkyRadar cache write failed: %@", error.localizedDescription) }
            }
            bookmarks.update(from: load.snapshot)
        }

        guard activeRequest?.id == requestID else { return }
        activeRequest = nil
        guard region == filter.region, isDemo == settings.demoMode else { return }
        switch result {
        case .success(let load):
            if !isDemo {
                var updated: [String: FlightTrack] = [:]
                for plane in load.snapshot.aircraft where plane.coordinate != nil {
                    var track = tracks[plane.icao24] ?? FlightTrack()
                    track.record(plane)
                    updated[plane.icao24] = track
                }
                tracks = updated
            }
            snapshot = load.snapshot
            if !isDemo { credits = load.remainingCredits }
            if isDemo { bookmarks.update(from: load.snapshot) }
            state = .ready
        case .failure(let error):
            if !isDemo, snapshot?.source == .live { snapshot = snapshot?.asCached }
            state = .failed(error)
        }
        publish()
    }

    #if DEBUG
    func preview(_ state: ScreenState) {
        guard settings.demoMode else { return }
        isPreviewingState = true
        snapshot = nil
        self.state = state
        publish()
    }
    #endif

    func showCache() {
        guard let cached else { return }
        snapshot = cached
        state = .ready
        publish()
    }

    func toggleBookmark(_ aircraft: Aircraft, source: DataSource) {
        if bookmarks.contains(aircraft.icao24) { bookmarks.remove(aircraft.icao24) }
        else { bookmarks.save(aircraft, source: source == .cached ? .live : source) }
        publish()
    }

    func removeBookmark(_ identifier: String) {
        bookmarks.remove(identifier)
        publish()
    }

    private func scheduleTimer() {
        timer?.invalidate()
        guard isActive, settings.autoRefresh, !settings.demoMode else { return }
        timer = Timer.scheduledTimer(withTimeInterval: Double(settings.interval), repeats: true) { [weak self] _ in
            guard let self, self.blockedUntil.map({ $0 <= Date() }) ?? true else { return }
            if let date = self.lastRequestDate, Date().timeIntervalSince(date) < Double(self.settings.interval) { return }
            self.refresh()
        }
    }

    private func publish() { NotificationCenter.default.post(name: Self.didChange, object: self) }
}
