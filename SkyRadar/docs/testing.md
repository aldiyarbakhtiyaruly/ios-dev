# Testing and verification

Run **⌘U** for the shared SkyRadar scheme on an iPhone simulator, or use:

```sh
xcodebuild -project SkyRadar.xcodeproj -scheme SkyRadar \
  -destination 'platform=iOS Simulator,name=<installed iPhone simulator>' test
```

XCTest covers the OpenSky state vector, nullable and empty data, conversions, searching, filtering and sorting, statistics, bookmark uniqueness/order, regional cache, bundled demo, and HTTP error handling. The tests use local inputs.

## Recorded verification

- Xcode 27.0 (27A266a) was installed. The Swift compiler and iOS SDK were used to compile and link the application code with Swift Collections. Both storyboard documents and the app icon compiled separately. An unsigned generic iOS build succeeded in a temporary project copy linked against the prebuilt Swift Collections 1.4.1 objects. Swift compiler warnings were treated as errors. Xcode emitted an App Intents metadata notice because the app has no App Intents target.
- All 11 XCTest cases passed in a temporary macOS SwiftPM harness using the same model/service sources, fixture, and resolved Swift Collections version.
- A direct anonymous Switzerland request to `/api/states/all` returned HTTP 200 with 99 vectors and `X-Rate-Limit-Remaining: 399` on December 11, 2026. This was one observed header value at the time of the request.
- `xcodebuild build` and `xcodebuild test` hit a nested SwiftPM sandbox error. An iPhone 18 Pro simulator booted in Device Hub, but the command-line CoreSimulator connection still failed, so the app could not be installed or launched from this session. Runtime Auto Layout, interactive navigation, and screenshots remain unverified.

## Screenshot checklist

Capture real simulator frames after the app can run. Use Switzerland in Demo Mode for the normal offline cases. Settings can be reached from the Saved tab.

| File | Screen and setup |
|---|---|
| `01-launch.png` | Cold launch. Capture from a simulator screen recording if the launch frame passes quickly. |
| `02-radar.png` | Radar. Select SKY214. |
| `03-aircraft.png` | Aircraft. Keep All selected. |
| `04-details.png` | SKY214 Details. |
| `05-search.png` | Search with a recent term and suggested aircraft. |
| `06-filters.png` | Open the filter sheet from Aircraft or Radar. |
| `07-statistics.png` | Regional snapshot dashboard. |
| `08-saved.png` | Bookmark SKY214 and ALP803 before opening Saved. |
| `09-settings.png` | Open Settings from Saved. |
| `10-loading.png` | Aircraft with the Debug loading launch argument below. |
| `11-empty.png` | Demo Mode, Kazakhstan. |
| `12-network.png` | Aircraft with failed live request or Debug connection preview. |
| `13-rate-limit.png` | Aircraft with actual HTTP 429 or Debug rate-limit preview. |
| `14-missing.png` | Search for D0000C and open its detail screen. |

Debug previews run with `-SkyRadarDemo` and one launch argument:

- `-SkyRadarPreviewLoading`
- `-SkyRadarPreviewConnection`
- `-SkyRadarPreviewRateLimit`

Open Aircraft after launch. The section identifies the demo preview. The next refresh loads regular sample data without sending a network request. A previously downloaded real snapshot is required to show a real cache action.

## Runtime checks

- On both a small and large iPhone, exercise tabs, push navigation, modal dismissal, keyboard search, and detail-to-radar focus. Watch the console for layout warnings and outlet errors.
- Run back-to-back region switches while a live request is in flight. Confirm the latest selected region controls the visible snapshot.
- Keep a saved aircraft, change regions, and relaunch. Confirm it remains available as a saved snapshot. Change a unit and relaunch to verify settings.
- Before an offline demo, cache a live region once, then disable Wi-Fi and cellular for the simulator/device where possible. Try the live retry and cached-data actions. Enable Demo Mode and verify all four tabs work with no connection.
