import UIKit
import MapKit

final class AircraftDetailViewController: AircraftBrowserViewController {
    @IBOutlet private weak var planeImage: UIImageView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var identifierLabel: UILabel!
    @IBOutlet private weak var contactLabel: UILabel!
    @IBOutlet private weak var speedLabel: UILabel!
    @IBOutlet private weak var barometricLabel: UILabel!
    @IBOutlet private weak var geometricLabel: UILabel!
    @IBOutlet private weak var verticalLabel: UILabel!
    @IBOutlet private weak var headingLabel: UILabel!
    @IBOutlet private weak var activityLabel: UILabel!
    @IBOutlet private weak var latitudeLabel: UILabel!
    @IBOutlet private weak var longitudeLabel: UILabel!
    @IBOutlet private weak var mapView: MKMapView!
    @IBOutlet private weak var plotView: AircraftPlotView!
    @IBOutlet private weak var locationNote: UILabel!
    @IBOutlet private weak var mapButton: UIButton!

    var aircraft: Aircraft?
    var source: DataSource = .cached

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.largeTitleDisplayMode = .never
        mapView.isUserInteractionEnabled = false
        plotView.isUserInteractionEnabled = false
        mapView.preferredConfiguration = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        updateScreen()
    }

    override func updateScreen() {
        guard let plane = aircraft else {
            mapButton.isEnabled = false
            return
        }
        let settings = store.settings
        nameLabel.text = plane.name
        identifierLabel.text = "ICAO24 \(plane.icao24.uppercased()) · \(plane.country) · \(source.rawValue)"
        contactLabel.text = "Last contact · " + RadarStyle.timestamp(plane.contactDate)
        statusLabel.text = plane.status.rawValue
        statusLabel.textColor = RadarStyle.statusColor(plane.status)
        planeImage.tintColor = plane.status == .unknown ? RadarStyle.muted : RadarStyle.ice
        speedLabel.text = settings.speed(plane.velocity)
        barometricLabel.text = settings.altitude(plane.barometricAltitude)
        geometricLabel.text = settings.altitude(plane.geometricAltitude)
        verticalLabel.text = settings.verticalRate(plane.verticalRate)
        headingLabel.text = plane.trueTrack.map { String(format: "%03.0f° true", $0) } ?? "N/A"
        activityLabel.text = plane.activity.rawValue
        activityLabel.textColor = plane.activity == .unknown ? RadarStyle.muted : RadarStyle.green
        let saved = store.bookmarks.contains(plane.icao24)
        navigationItem.rightBarButtonItem?.image = UIImage(systemName: saved ? "bookmark.fill" : "bookmark")
        navigationItem.rightBarButtonItem?.accessibilityLabel = saved ? "Remove bookmark" : "Bookmark aircraft"
        updateLocation(plane)
    }

    private func updateLocation(_ plane: Aircraft) {
        let coordinate = plane.coordinate
        mapButton.isEnabled = coordinate != nil
        mapButton.alpha = coordinate == nil ? 0.45 : 1
        locationNote.isHidden = coordinate != nil
        latitudeLabel.text = coordinate.map { coordinateText($0.latitude, positive: "N", negative: "S") } ?? "Unavailable"
        longitudeLabel.text = coordinate.map { coordinateText($0.longitude, positive: "E", negative: "W") } ?? "Unavailable"

        mapView.isHidden = coordinate == nil || source != .live
        plotView.isHidden = coordinate == nil || source == .live
        guard let coordinate else { return }
        if source == .live {
            mapView.removeAnnotations(mapView.annotations)
            let pin = MKPointAnnotation()
            pin.coordinate = coordinate
            mapView.addAnnotation(pin)
            mapView.setRegion(MKCoordinateRegion(center: coordinate,
                latitudinalMeters: 28_000, longitudinalMeters: 28_000), animated: false)
        } else {
            let region = store.filter.region.contains(coordinate) ? store.filter.region : .worldwide
            plotView.configure(aircraft: [plane], region: region, selected: plane, source: source)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if !plotView.isHidden, let coordinate = aircraft?.coordinate { plotView.focus(on: coordinate) }
    }

    private func coordinateText(_ value: Double, positive: String, negative: String) -> String {
        String(format: "%.4f° %@", abs(value), value < 0 ? negative : positive)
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
