import UIKit
import MapKit

final class RadarViewController: FilterableAircraftViewController {
    @IBOutlet private weak var regionButton: UIButton!
    @IBOutlet private weak var sourceBadge: UILabel!
    @IBOutlet private weak var mapView: MKMapView!
    @IBOutlet private weak var plotView: AircraftPlotView!
    @IBOutlet private weak var totalLabel: UILabel!
    @IBOutlet private weak var airborneLabel: UILabel!
    @IBOutlet private weak var updatedLabel: UILabel!
    @IBOutlet private weak var selectionCard: UIView!
    @IBOutlet private weak var planeName: UILabel!
    @IBOutlet private weak var planeStatus: UILabel!
    @IBOutlet private weak var planeSubtitle: UILabel!
    @IBOutlet private weak var planeAltitude: UILabel!
    @IBOutlet private weak var planeSpeed: UILabel!
    @IBOutlet private weak var planeHeading: UILabel!

    private var currentRegion: AircraftRegion?
    private var plotted: [Aircraft] = []
    private var selected: Aircraft?
    private var focused: (aircraft: Aircraft, source: DataSource)?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        mapView.delegate = self
        mapView.register(AircraftAnnotationView.self, forAnnotationViewWithReuseIdentifier: "AircraftPin")
        mapView.preferredConfiguration = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        plotView.onSelect = { [weak self] plane in
            guard let self else { return }
            if self.focused?.aircraft.icao24 != plane.icao24 { self.focused = nil }
            self.selected = plane
            self.updateScreen()
        }
    }

    // MARK: - Map and selection

    override func updateScreen() {
        let region = store.filter.region
        if currentRegion != region {
            currentRegion = region
            selected = nil
            focused = nil
            showRegion(region)
        }
        let rows = store.filtered
        if let selected, focused == nil {
            self.selected = rows.first { $0.icao24 == selected.icao24 }
        }
        if selected == nil, store.snapshot?.source == .demo {
            selected = rows.first { $0.icao24 == "d00001" && $0.coordinate != nil }
        }

        let snapshot = store.snapshot
        regionButton.setTitle(region.rawValue + " ⌄", for: .normal)
        let mapSource = focused?.source ?? snapshot?.source
        sourceBadge.text = mapSource?.rawValue.uppercased() ?? "OFFLINE"
        sourceBadge.textColor = mapSource == .live ? RadarStyle.green : RadarStyle.ice
        totalLabel.text = "\(rows.count) Total"
        airborneLabel.text = "\(rows.filter { $0.status == .airborne }.count) Airborne"
        updatedLabel.text = updatedText()

        let mapRegion = plotRegion(for: region)
        var points = rows.filter { $0.coordinate != nil }
        if let focused {
            points = mapSource == snapshot?.source ? points.filter { $0.icao24 != focused.aircraft.icao24 } : []
            points.append(focused.aircraft)
        }
        mapView.isHidden = mapSource != .live
        plotView.isHidden = !mapView.isHidden
        if mapView.isHidden {
            plotView.configure(aircraft: points, region: mapRegion, selected: selected, source: mapSource ?? .cached)
        } else {
            updateAnnotations(points)
        }
        updateSelection()
    }

    private func plotRegion(for current: AircraftRegion) -> AircraftRegion {
        guard let point = focused?.aircraft.coordinate, !current.contains(point) else { return current }
        return .worldwide
    }

    private func updatedText() -> String {
        if let focused, focused.source != store.snapshot?.source {
            return "\(focused.source.rawValue) aircraft · Last seen \(RadarStyle.timestamp(focused.aircraft.contactDate))"
        }
        if case .failed(let error) = store.state {
            return error.title + " · OpenSky Network"
        }
        if case .loading = store.state, store.snapshot == nil { return "Loading aircraft data… · OpenSky Network" }
        return RadarStyle.snapshotLabel(store.snapshot)
            + (store.snapshot?.source == .demo ? " · Bundled sample" : " · OpenSky Network")
    }

    private func showRegion(_ region: AircraftRegion) {
        guard let bounds = region.bounds else {
            mapView.setRegion(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 15, longitude: 0),
                span: MKCoordinateSpan(latitudeDelta: 135, longitudeDelta: 300)), animated: false)
            return
        }
        mapView.setRegion(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: (bounds.south + bounds.north) / 2,
            longitude: (bounds.west + bounds.east) / 2), span: MKCoordinateSpan(latitudeDelta: bounds.north - bounds.south,
                longitudeDelta: bounds.east - bounds.west)), animated: false)
    }

    private func updateAnnotations(_ points: [Aircraft]) {
        guard plotted != points else { return }
        plotted = points
        mapView.removeAnnotations(mapView.annotations)
        let annotations = points.compactMap { plane -> AircraftAnnotation? in
            guard let point = plane.coordinate else { return nil }
            return AircraftAnnotation(aircraft: plane, coordinate: point)
        }
        mapView.addAnnotations(annotations)
    }

    private func updateSelection() {
        selectionCard.isHidden = selected == nil
        guard let selected else { return }
        planeName.text = selected.name
        planeSubtitle.text = "\(selected.icao24.uppercased()) · \(selected.country)"
        planeStatus.text = selected.status.rawValue
        planeStatus.textColor = RadarStyle.statusColor(selected.status)
        planeAltitude.text = store.settings.altitude(selected.barometricAltitude)
        planeSpeed.text = store.settings.speed(selected.velocity)
        planeHeading.text = selected.trueTrack.map { String(format: "%03.0f°", $0) } ?? "N/A"
    }

    func focus(on plane: Aircraft, source: DataSource) {
        guard let coordinate = plane.coordinate else { return }
        loadViewIfNeeded()
        updateScreen()
        focused = (plane, source)
        selected = plane
        updateScreen()
        view.layoutIfNeeded()
        if mapView.isHidden {
            plotView.focus(on: coordinate)
        } else {
            mapView.setRegion(MKCoordinateRegion(center: coordinate,
                latitudinalMeters: 55_000, longitudinalMeters: 55_000), animated: true)
            if let annotation = mapView.annotations.compactMap({ $0 as? AircraftAnnotation })
                .first(where: { $0.aircraft.icao24 == plane.icao24 }) {
                mapView.selectAnnotation(annotation, animated: true)
            }
        }
    }

    // MARK: - Actions

    @IBAction private func refresh(_ sender: UIButton) { store.refresh() }

    @IBAction private func openSearch(_ sender: UIButton) {
        performSegue(withIdentifier: "ShowSearch", sender: self)
    }

    @IBAction private func viewDetails(_ sender: UIButton) {
        guard let selected else { return }
        open(selected, source: focused?.aircraft.icao24 == selected.icao24 ? focused?.source : nil)
    }
}

// MARK: - Map delegate

extension RadarViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {
        guard annotation is AircraftAnnotation else { return nil }
        return mapView.dequeueReusableAnnotationView(withIdentifier: "AircraftPin", for: annotation)
    }

    func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
        guard let plane = (view.annotation as? AircraftAnnotation)?.aircraft else { return }
        if focused?.aircraft.icao24 != plane.icao24 { focused = nil }
        selected = plane
        updateSelection()
    }
}
