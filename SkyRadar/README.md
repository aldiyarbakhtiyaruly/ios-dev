# SkyRadar — Live Flight Tracker

SkyRadar is a native UIKit app for browsing aircraft reported by OpenSky Network, inspecting their latest measurements, and saving aircraft for later.

- **Author** · Aldiyar Bakhtiyaruly
- **Platform** · iPhone, portrait, iOS 17 or later. Developed with Xcode 27.0.
- **Data** · [OpenSky Network REST API](https://openskynetwork.github.io/opensky-api/rest.html)

## Features

- Radar with regional MapKit browsing, heading-aware aircraft markers, selection, and a detail card.
- Aircraft list with status, sorting, filters, search, pull to refresh, and reusable cells.
- Details with live map focus, bookmarks, and explicit unavailable fields.
- Regional snapshot statistics, saved aircraft, persistent units, and optional foreground refresh.
- Clearly labeled live, cached, and bundled demo data, with loading, empty, error, and rate-limit states.

## Build and run

1. Open `SkyRadar.xcodeproj` in Xcode and select the `SkyRadar` scheme.
2. Resolve packages while online. Xcode reads the committed pin for [Swift Collections](https://github.com/apple/swift-collections), version 1.4.1. `OrderedSet` keeps bookmarked ICAO24 IDs unique and in insertion order.
3. Pick an iPhone simulator and press **⌘R**. For a signed device run, select your development team in Signing & Capabilities.
4. Run XCTest with **⌘U**. See the [verification and screenshot checklist](docs/testing.md).

Live mode uses the supported anonymous OpenSky endpoint. Its credits and availability depend on OpenSky. The aircraft registration country is inferred from its ICAO address. Data may be delayed or incomplete and is for educational use.

## Offline defense

Build once while online so Swift Collections is available on the Mac. Select **Saved → Settings → Demo Mode** or add `-SkyRadarDemo` to the scheme’s launch arguments. Pick **Switzerland**. Open **SKY214**, bookmark it, use **View on Map**, and inspect Statistics. Search for **D0000C** for the missing-data case and choose **Kazakhstan** for an empty demo region. The [defense guide](docs/defense_guide.md) includes the complete walkthrough.

## Architecture and study

The app uses MVC. Storyboards define layouts, navigation, outlets, and actions. Swift structs model aircraft, filters, settings, and statistics. The URLSession service and bundled mock conform to the same protocol. The store selects the active service and publishes changes to the UIKit controllers. JSON cache files are stored per region, while bookmarks, recents, and settings use UserDefaults.

- [Architecture and data flow](docs/architecture.md)
- [Requirements checklist](docs/requirements_checklist.md)
- [Defense guide in Russian](docs/defense_guide.md)
- [Learning notes in Russian](docs/learning_notes.md)

## Screenshots

Simulator screenshots are pending. CoreSimulator was unreachable from the implementation session. The [capture checklist](docs/testing.md#screenshot-checklist) identifies the real screen and input for each image.
