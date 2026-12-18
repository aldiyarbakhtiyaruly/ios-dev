# Testing and verification

Run **⌘U** for the shared SkyRadar scheme on an iPhone simulator, or use:

```sh
xcodebuild -project SkyRadar.xcodeproj -scheme SkyRadar \
  -destination 'platform=iOS Simulator,name=<installed iPhone simulator>' test
```

XCTest covers the OpenSky state vector, nullable and empty data, conversions, searching, filtering and sorting, statistics, bookmark uniqueness/order, regional cache, bundled demo, and HTTP error handling. The tests use local inputs.

## Original verification before the passenger view update

- Xcode 27.0 (27A266a). The original project resolved Swift Collections 1.4.1 and produced `Package.resolved`. In this shell, the Xcode resolver then failed to start its nested manifest sandbox.
- An unsigned generic iOS Release build and a generic iOS Simulator `build-for-testing` succeeded in temporary project copies linked to the corresponding prebuilt Swift Collections 1.4.1 objects. The project retains its regular SPM dependency. Swift compiler warnings were treated as errors. The Xcode metadata step reported that there were no App Intents to extract.
- Both storyboards compiled with no Interface Builder document warnings. The static connection check resolved 128 outlets, 50 actions, and 18 segues in Main.storyboard.
- All 11 XCTest cases passed in a temporary macOS SwiftPM harness with the same model and service sources, fixture, and pinned Swift Collections version. The iOS test bundle compiled. Command-line CoreSimulator could not connect to the booted device for test execution.
- A direct anonymous Switzerland request returned HTTP 200 with 99 state vectors and 399 remaining credits on December 11, 2026. The installed app also loaded live aircraft on iPhone 18 Pro and iPhone 17. Credit values varied with each request. See the [OpenSky REST API](https://openskynetwork.github.io/opensky-api/rest.html).
- Device Hub verified the live Radar, the list on both iPhones, and the main demo flows on iPhone 18 Pro. Applying Airborne through the filter sheet changed the demo list from 10 to 7 aircraft. The SKY214 bookmark and Demo Mode survived reinstall and relaunch. Missing data disabled View on Map. The connection and rate-limit previews used the actual previously downloaded cache.
- The launch screen screenshot was captured by rendering the final LaunchScreen storyboard in the on-device Debug preview. An earlier cold-launch recording showed a black system transition with the prior SF Symbols artwork. Automatic cold-launch display of the updated artwork remains unconfirmed. Loading, connection failure and rate-limit screenshots also used Debug previews. Layout and navigation were inspected visually. A complete runtime console audit and the extreme phone-size sweep remain pending.

## Screenshot checklist

The simulator captures in [screenshots](screenshots) use Switzerland in Demo Mode for the normal offline cases. Settings can be reached from the Saved tab.

| File | Screen and setup |
|---|---|
| `01-launch.png` | Use Preview Launch Screen from About SkyRadar in Debug Demo Mode. Tap the preview to return. |
| `02-radar.png` | Radar. Select SKY214. |
| `03-aircraft.png` | Aircraft. Keep All selected. |
| `04-details.png` | SKY214 Details. |
| `05-search.png` | Search with a recent term and suggested aircraft. |
| `06-filters.png` | Open the filter sheet from Aircraft or Radar. |
| `07-statistics.png` | Regional snapshot dashboard. |
| `08-saved.png` | Bookmark SKY214 and ALP803 before opening Saved. |
| `09-settings.png` | Open Settings from Saved. |
| `10-loading.png` | Aircraft with the Debug loading launch argument below. |
| `11-empty.png` | Demo Mode, Kazakhstan, On Ground filter. |
| `12-network.png` | Aircraft with failed live request or Debug connection preview. |
| `13-rate-limit.png` | Aircraft with actual HTTP 429 or Debug rate-limit preview. |
| `14-missing.png` | Search for D0000C and open its detail screen. |
| `15-route.png` | Select SKY851 in Kazakhstan demo. |
| `16-passenger.png` | Open SKY851 and compare both times with Radar. |
| `17-departures.png` | Scroll the Switzerland demo list to check different flight times. |

With Demo Mode enabled in a Debug build, open **Saved → Settings → About SkyRadar** and choose a preview. Alternatively, run with `-SkyRadarDemo` and one launch argument:

- `-SkyRadarPreviewLoading`
- `-SkyRadarPreviewConnection`
- `-SkyRadarPreviewRateLimit`

Launch arguments are displayed when you open Aircraft. The section identifies the demo preview. The next refresh loads regular sample data without sending a network request. A previously downloaded real snapshot is required to show a real cache action.

## Runtime checks

- On both a small and large iPhone, exercise tabs, push navigation, modal dismissal, keyboard search, and detail-to-radar focus. Watch the console for layout warnings and outlet errors.
- Run back-to-back region switches while a live request is in flight. Confirm the latest selected region controls the visible snapshot.
- Keep a saved aircraft, change regions, and relaunch. Confirm it remains available as a saved snapshot. Change a unit and relaunch to verify settings.
- Before an offline demo, cache a live region once, then disable Wi-Fi and cellular for the simulator/device where possible. Try the live retry and cached-data actions. Enable Demo Mode and verify all four tabs work with no connection.

## Airport routes

1. In Demo Mode, choose Kazakhstan. SKY851 should show Almaty → Astana with ALA and NQZ labels. Full route fits both endpoints. All aircraft restores the regional view.
2. In Switzerland demo, switch from SKY214 to ALP803. The airport labels should change from Geneva → Altenrhein to Basel → Lugano. Verify both times change and match the list and details.
3. In Live, open a matched commercial flight. Compare the two codes in Radar and Details. Verify that a late lookup for one aircraft does not change the next selection.
4. In Live, try a missing callsign, offline cache, or a route request failure. The rest of the radar should keep working without invented endpoints.
