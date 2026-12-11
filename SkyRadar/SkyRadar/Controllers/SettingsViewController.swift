import UIKit

final class SettingsViewController: AircraftBrowserViewController {
    @IBOutlet private weak var speedControl: UISegmentedControl!
    @IBOutlet private weak var altitudeControl: UISegmentedControl!
    @IBOutlet private weak var autoRefresh: UISwitch!
    @IBOutlet private weak var intervalControl: UISegmentedControl!
    @IBOutlet private weak var demoSwitch: UISwitch!
    @IBOutlet private weak var creditsLabel: UILabel!
    @IBOutlet private weak var versionLabel: UILabel!

    private let intervals = [60, 120, 300]

    // MARK: - Form

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.largeTitleDisplayMode = .never
    }

    override func updateScreen() {
        let settings = store.settings
        speedControl.selectedSegmentIndex = settings.useKnots ? 1 : 0
        altitudeControl.selectedSegmentIndex = settings.useFeet ? 0 : 1
        autoRefresh.isOn = settings.autoRefresh
        intervalControl.selectedSegmentIndex = intervals.firstIndex(of: settings.interval) ?? 1
        autoRefresh.isEnabled = !settings.demoMode
        intervalControl.isEnabled = !settings.demoMode
        demoSwitch.isOn = settings.demoMode
        creditsLabel.text = settings.demoMode ? "Unavailable in Demo" : store.credits.map { String($0) } ?? "Unavailable"
        versionLabel.text = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unavailable"
    }

    // MARK: - Actions

    @IBAction private func save(_ sender: UIControl) {
        let settings = AppSettings(useKnots: speedControl.selectedSegmentIndex == 1,
            useFeet: altitudeControl.selectedSegmentIndex == 0, autoRefresh: autoRefresh.isOn,
            interval: intervals[intervalControl.selectedSegmentIndex], demoMode: demoSwitch.isOn)
        store.updateSettings(settings)
    }

    @IBAction private func showAbout(_ sender: UIButton) {
        let alert = UIAlertController(title: "About SkyRadar",
            message: "SkyRadar shows aircraft reported by OpenSky Network. The country shown is inferred from the aircraft address. Flight data is for education and may be delayed or incomplete.",
            preferredStyle: .alert)
        #if DEBUG
        if store.settings.demoMode {
            let examples: [(String, ScreenState)] = [
                ("Preview Loading", .loading),
                ("Preview Connection Error", .failed(.connection)),
                ("Preview Rate Limit", .failed(.rateLimited(retryAt: nil, remaining: nil)))
            ]
            for (title, state) in examples {
                alert.addAction(UIAlertAction(title: title, style: .default) { [weak self] _ in
                    self?.showPreview(state)
                })
            }
            alert.addAction(UIAlertAction(title: "Preview Launch Screen", style: .default) { [weak self] _ in
                self?.showLaunchPreview()
            })
        }
        #endif
        alert.addAction(UIAlertAction(title: "Done", style: .default))
        present(alert, animated: true)
    }

    #if DEBUG
    private func showLaunchPreview() {
        let storyboard = UIStoryboard(name: "LaunchScreen", bundle: nil)
        guard let screen = storyboard.instantiateInitialViewController() else { return }
        screen.modalPresentationStyle = .fullScreen
        screen.view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(closeLaunchPreview)))
        DispatchQueue.main.async { [weak self] in self?.present(screen, animated: false) }
    }

    @objc private func closeLaunchPreview() { dismiss(animated: false) }

    private func showPreview(_ state: ScreenState) {
        guard let tabs = tabBarController,
              let aircraftTab = tabs.viewControllers?.dropFirst().first as? UINavigationController else { return }
        store.preview(state)
        aircraftTab.popToRootViewController(animated: false)
        tabs.selectedViewController = aircraftTab
    }
    #endif
}
