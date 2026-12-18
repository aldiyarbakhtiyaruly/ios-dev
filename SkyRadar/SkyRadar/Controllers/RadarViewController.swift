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

    @IBOutlet private weak var metrics: RadarMetrics!
    @IBOutlet private weak var routeRow: RouteRow!
    @IBOutlet private weak var routeButton: UIButton!
    @IBOutlet private weak var countsPanel: UIView!
    private let lookup = FlightRouteLookup()
    private lazy var routeMap = FlightRouteMap(map: mapView)
    private var fullRoute = false
    private var overviewCallsign: String?
    private var currentRegion: AircraftRegion?
    private lazy var traffic = RadarTraffic(map: mapView)
    private var motionTimer: Timer?
    private var isVisible = false
    private var lastDemoMode: Bool?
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

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        isVisible = true
        startMotion()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        isVisible = false
        motionTimer?.invalidate()
        motionTimer = nil
    }

    private func startMotion() {
        guard isVisible, motionTimer == nil, let snapshot = store.snapshot,
              snapshot.source != .cached, !snapshot.aircraft.isEmpty else { return }
        let timer = Timer(timeInterval: 1.0 / 20, repeats: true) { [weak self] timer in
            guard let self, let snapshot = self.store.snapshot, snapshot.source != .cached else {
                timer.invalidate()
                self?.motionTimer = nil
                return
            }
            guard self.view.window?.windowScene?.activationState == .foregroundActive else { return }
            let now = Date()
            if self.mapView.isHidden { self.plotView.advanceDemo(to: now) }
            else { self.traffic.advance(to: now) }
            if now.timeIntervalSince(snapshot.fetchedAt) > Aircraft.predictionLimit + 6 {
                timer.invalidate()
                self.motionTimer = nil
            }
        }
        motionTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    // MARK: - Map and selection

    override func updateScreen() {
        let region = store.filter.region
        if currentRegion != region || lastDemoMode != store.settings.demoMode {
            currentRegion = region
            lastDemoMode = store.settings.demoMode
            selected = nil
            fullRoute = false
            focused = nil
            showRegion(region)
        }
        let rows = store.filtered
        if let focus = focused, focus.source == .live {
            if store.snapshot?.source == .live,
               let latest = store.aircraft.first(where: { $0.icao24 == focus.aircraft.icao24 && $0.coordinate != nil }) {
                focused = (latest, .live)
                selected = latest
            } else {
                focused = nil
                selected = nil
            }
        }
        if let selected, focused == nil {
            self.selected = rows.first { $0.icao24 == selected.icao24 && $0.coordinate != nil }
        }
        if selected == nil, store.snapshot?.source == .demo {
            selected = rows.first { $0.icao24 == (region == .kazakhstan ? "d0000e" : "d00001") && $0.coordinate != nil }
        }

        let snapshot = store.snapshot
        regionButton.setTitle(region.rawValue + " ⌄", for: .normal)
        let mapSource = focused?.source ?? snapshot?.source
        sourceBadge.text = mapSource?.rawValue.uppercased() ?? "OFFLINE"
        sourceBadge.textColor = mapSource == .live ? RadarStyle.green : RadarStyle.ice
        totalLabel.text = "\(rows.count) Total"
        airborneLabel.text = "\(rows.filter { $0.status == .airborne }.count) Airborne"
        if fullRoute && (selected == nil || selected?.callsign != overviewCallsign || mapSource == .cached) {
            fullRoute = false
            showRegion(region)
            plotView.fitRoute(false)
        }

        let mapRegion = plotRegion(for: region)
        var points = rows.filter { $0.coordinate != nil }
        if let focused {
            points = mapSource == snapshot?.source ? points.filter { $0.icao24 != focused.aircraft.icao24 } : []
            points.append(focused.aircraft)
        }
        if fullRoute, let selected { points = [selected] }
        mapView.isHidden = mapSource != .live
        plotView.isHidden = !mapView.isHidden
        if mapView.isHidden {
            traffic.display([], at: Date())
            plotView.configure(aircraft: points, region: mapRegion, selected: selected, source: mapSource,
                               demoStart: snapshot?.source == .demo ? snapshot?.fetchedAt : nil)
        } else {
            traffic.display(points, at: Date())
        }
        startMotion()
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

    private func updateSelection() {
        let id = mapView.isHidden ? nil : selected?.icao24
        traffic.showTrail(for: id, history: id.flatMap { store.tracks[$0] })
        selectionCard.isHidden = selected == nil
        lookup.select(selected, source: focused?.source ?? store.snapshot?.source) { [weak self] in
            self?.displayRoute()
        }
        guard let selected else { return }
        planeStatus.text = selected.status == .airborne ? "In flight" : selected.status.rawValue
        planeStatus.textColor = RadarStyle.statusColor(selected.status)
    }

    private func displayRoute() {
        let route = lookup.route
        routeMap.show(mapView.isHidden ? nil : route)
        plotView.showRoute(mapView.isHidden ? route : nil)
        routeRow.display(route)
        routeButton.isHidden = route == nil
        routeButton.setTitle(fullRoute ? "All aircraft" : "Full route", for: .normal)
        countsPanel.isHidden = fullRoute
        updatedLabel.text = updatedText()
        guard let selected else {
            if !mapView.isHidden, !traffic.pins.isEmpty {
                updatedLabel.text = updatedText() + "\nTap an aircraft to see its route and flight details."
            }
            return
        }
        planeName.text = selected.name
        let source = focused?.source ?? store.snapshot?.source ?? .cached
        let timing = route.map { FlightTiming(plane: selected, route: $0, source: source) }
        metrics.display(timing: timing)
        if let route {
            let identity = route.airline?.name
            planeName.text = route.callsignIata ?? selected.name
            planeSubtitle.text = [identity, timing?.shortCaption]
                .compactMap { $0 }.joined(separator: " · ")
            updatedLabel.text = updatedText() + (mapView.isHidden
                ? "\nYellow: demo route · Dashes: simulation"
                : "\nYellow: airport route · Blue: track · Dashes: estimate")
        } else {
            planeSubtitle.text = lookup.message
            if !mapView.isHidden { updatedLabel.text = updatedText() + "\nBlue: reported track · Dashes: estimate" }
        }
    }

    @IBAction private func toggleRoute(_ sender: UIButton) {
        guard let plane = selected, let point = plane.coordinate, lookup.route != nil else { return }
        fullRoute.toggle()
        overviewCallsign = plane.callsign
        if !fullRoute { focused = nil }
        updateScreen()
        view.layoutIfNeeded()
        if mapView.isHidden { plotView.fitRoute(fullRoute) }
        else if fullRoute { routeMap.fit(including: traffic.pins[plane.icao24]?.coordinate ?? point) }
        else { showRegion(store.filter.region) }
    }

    func focus(on plane: Aircraft, source: DataSource) {
        guard let coordinate = plane.coordinate else { return }
        loadViewIfNeeded()
        fullRoute = false
        updateScreen()
        focused = (plane, source)
        selected = plane
        updateScreen()
        view.layoutIfNeeded()
        if mapView.isHidden {
            plotView.focus(on: plotView.displayedPosition(of: plane) ?? coordinate)
        } else {
            let pin = traffic.pins[plane.icao24]
            pin?.advance(to: Date())
            mapView.setRegion(MKCoordinateRegion(center: pin?.coordinate ?? coordinate,
                latitudinalMeters: 55_000, longitudinalMeters: 55_000), animated: true)
            if let pin { mapView.selectAnnotation(pin, animated: true) }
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
    func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
        traffic.renderer(for: overlay)
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {
        if let airport = annotation as? AirportPin { return airport.marker() }
        guard annotation is AircraftAnnotation else { return nil }
        return mapView.dequeueReusableAnnotationView(withIdentifier: "AircraftPin", for: annotation)
    }

    func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView]) {
        let now = Date()
        for view in views { (view.annotation as? AircraftAnnotation)?.advance(to: now) }
    }

    func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
        guard let plane = (view.annotation as? AircraftAnnotation)?.aircraft else { return }
        if focused?.aircraft.icao24 != plane.icao24 { focused = nil }
        selected = plane
        updateSelection()
    }
}
