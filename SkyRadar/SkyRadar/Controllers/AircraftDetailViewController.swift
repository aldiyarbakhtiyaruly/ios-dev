import UIKit

final class AircraftDetailViewController: AircraftBrowserViewController {
    @IBOutlet private weak var modelLabel: UILabel!
    @IBOutlet private weak var departureTime: UILabel!
    @IBOutlet private weak var arrivalTime: UILabel!
    @IBOutlet private weak var flightProgress: UIProgressView!
    @IBOutlet private weak var distanceLabel: UILabel!
    @IBOutlet private weak var routeRow: RouteRow!
    @IBOutlet private weak var routeInfo: UILabel!
    private let lookup = FlightRouteLookup()
    @IBOutlet private weak var symbolPanel: UIView!
    @IBOutlet private weak var photoPanel: UIStackView!
    @IBOutlet private weak var photoImage: UIImageView!
    @IBOutlet private weak var photoCredit: UILabel!
    @IBOutlet private weak var planeImage: UIImageView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var mapButton: UIButton!

    private var modelTask: Task<Void, Never>?
    private var model: String?
    private var photoTask: Task<Void, Never>?
    private var photoLink: URL?
    var aircraft: Aircraft?
    var source: DataSource = .cached

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.largeTitleDisplayMode = .never
        updateScreen()
        photoPanel.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(openPhoto)))
        title = "Flight details"
        loadModel()
        displayRoute()
        loadPhoto()
    }

    deinit {
        photoTask?.cancel()
        modelTask?.cancel()
    }

    private func loadModel() {
        guard let aircraft else { return }
        if source == .demo {
            model = DemoFlights.find(aircraft.callsign ?? aircraft.icao24)?.model
            return
        }
        guard !store.settings.demoMode else { return }
        let id = aircraft.icao24
        modelTask = Task { [weak self] in
            let record = try? await AircraftModelService().fetch(id)
            guard !Task.isCancelled, let self, self.aircraft?.icao24 == id else { return }
            self.modelTask = nil
            self.model = record?.model
            self.displayRoute()
        }
    }

    // MARK: - Photo

    private func loadPhoto() {
        guard source != .demo, !store.settings.demoMode, let id = aircraft?.icao24 else { return }
        photoTask = Task { [weak self] in
            guard let photo = try? await AircraftPhotoService().fetch(icao24: id),
                  !Task.isCancelled, let self, self.aircraft?.icao24 == id,
                  let image = UIImage(data: photo.data) else { return }
            self.photoLink = photo.link
            self.photoImage.image = image
            self.photoCredit.text = "© \(photo.photographer) · Planespotters.net ↗"
            self.photoPanel.isAccessibilityElement = true
            self.photoPanel.accessibilityLabel = self.photoCredit.text
            self.photoPanel.accessibilityTraits = [.image, .link]
            self.symbolPanel.isHidden = true
            self.photoPanel.isHidden = false
        }
    }

    @objc private func openPhoto() {
        if let photoLink { UIApplication.shared.open(photoLink) }
    }

    // MARK: - Aircraft data

    override func updateScreen() {
        if source == .live, store.snapshot?.source == .live,
           let latest = store.aircraft.first(where: { $0.icao24 == aircraft?.icao24 && $0.callsign == aircraft?.callsign }),
           (latest.lastContact ?? 0) > (aircraft?.lastContact ?? 0) {
            aircraft = latest
        }
        guard let plane = aircraft else {
            mapButton.isEnabled = false
            return
        }
        mapButton.isEnabled = plane.coordinate != nil
        mapButton.alpha = mapButton.isEnabled ? 1 : 0.45
        statusLabel.text = plane.status == .airborne ? "In flight" : plane.status.rawValue
        statusLabel.textColor = RadarStyle.statusColor(plane.status)
        planeImage.tintColor = plane.status == .unknown ? RadarStyle.muted : RadarStyle.ice
        let saved = store.bookmarks.contains(plane.icao24)
        navigationItem.rightBarButtonItem?.image = UIImage(systemName: saved ? "bookmark.fill" : "bookmark")
        navigationItem.rightBarButtonItem?.accessibilityLabel = saved ? "Remove bookmark" : "Bookmark aircraft"
        lookup.select(plane, source: source) { [weak self] in self?.displayRoute() }
    }

    private func displayRoute() {
        guard let plane = aircraft else { return }
        let route = lookup.route
        nameLabel.text = route?.callsignIata ?? plane.name
        let modelName = model ?? (modelTask != nil && source == .live ? "Finding aircraft…" : nil)
        modelLabel.text = [route?.airline?.name, modelName].compactMap { $0 }.joined(separator: " · ")
        modelLabel.isHidden = modelLabel.text?.isEmpty != false
        routeRow.display(route)
        let timing = route.map { FlightTiming(plane: plane, route: $0, source: source) }
        departureTime.attributedText = timeLabel("Departure", timing?.departureText ?? "—")
        arrivalTime.attributedText = timeLabel("Arrival", timing?.arrivalText ?? "—")
        flightProgress.isHidden = timing?.fraction == nil
        flightProgress.progress = timing?.fraction ?? 0
        flightProgress.accessibilityLabel = "Approximate distance covered"
        distanceLabel.text = timing?.distanceSummary
        distanceLabel.isHidden = distanceLabel.text == nil
        let via = route?.midpoint.map { "Via \($0.city) · " } ?? ""
        routeInfo.text = via + (timing?.caption ?? lookup.message)
    }

    private func timeLabel(_ title: String, _ value: String) -> NSAttributedString {
        let text = NSMutableAttributedString(string: title + "\n", attributes: [
            .font: UIFont.systemFont(ofSize: 12, weight: .medium), .foregroundColor: RadarStyle.muted
        ])
        text.append(NSAttributedString(string: value, attributes: [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 21, weight: .semibold),
            .foregroundColor: RadarStyle.text
        ]))
        return text
    }

    // MARK: - Actions

    @IBAction private func toggleBookmark(_ sender: UIBarButtonItem) {
        guard let aircraft else { return }
        store.toggleBookmark(aircraft, source: source)
    }

    @IBAction private func viewOnMap(_ sender: UIButton) {
        guard let aircraft, aircraft.coordinate != nil, let tabs = tabBarController,
              let radarNav = tabs.viewControllers?.first as? UINavigationController,
              let radar = radarNav.viewControllers.first as? RadarViewController else { return }
        navigationController?.popToRootViewController(animated: false)
        radarNav.popToRootViewController(animated: false)
        tabs.selectedViewController = radarNav
        radar.focus(on: aircraft, source: source)
    }
}
