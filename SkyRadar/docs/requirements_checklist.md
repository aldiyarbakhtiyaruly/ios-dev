# Requirements checklist

| Requirement | Implementation and verification |
|---|---|
| Native Swift + UIKit, MVC | Implemented. Swift app code compiled for the iOS 17 deployment target with warnings treated as errors. |
| Three or more screens, native navigation, detail and modal | Four storyboard navigation stacks plus Search, Details, Filters, and Settings. Main demo flows verified on iPhone 18 Pro. |
| Storyboard-only Auto Layout and UIStackView | Layout constraints are in both storyboards. Interface Builder compiled both without document warnings. Visually checked on iPhone 18 Pro and spot-checked on iPhone 17. A runtime console audit is pending. |
| Standard controls, private outlets, actions | Implemented. XML outlet and action references checked against Swift source. |
| Custom reusable list cell | Storyboard prototypes in Aircraft, Search, and Saved use the same class and reuse identifier. |
| Real public API with networking separated | Anonymous OpenSky endpoint returned HTTP 200 and 99 state vectors in one Switzerland request. The app service uses URLSession, URLComponents and Codable. The installed app displayed live results on both tested simulators. |
| Forward and backward data passing | Storyboard segue passes aircraft to detail. A weak custom filter delegate sends a struct to the presenting controller. Airborne reduced the demo list from 10 to 7. |
| Loading, empty, network error, and 429 | Implemented. Debug Settings actions and launch arguments support offline state previews, verified in Device Hub. Rate-limit metadata is displayed when OpenSky supplies it. |
| App icon and launch screen | Icon asset catalog and LaunchScreen storyboard compiled. The launch storyboard renders in the simulator preview. Automatic cold-launch display remains unconfirmed. |
| Swift package used in app, pinned version | Swift Collections 1.4.1, `OrderedSet` in Saved. Xcode produced Package.resolved, and the exact pin compiled for iPhoneOS. |
| Offline defense | Bundled demo JSON, search and regional snapshots, coordinate grid, local bookmarks, cache, and settings implemented. Mock and cache verified by XCTest and demo flows exercised on the simulator. |
| XCTest | 11 tests passed on macOS against the same app model and service sources. The iOS XCTest bundle compiled, while command-line execution could not connect to the simulator. |
| All 14 reference screens and states | Implemented as eight screen controllers, a launch screen, and state variants. The dark reference was implemented with native UIKit controls. Real captures and verification notes are in the README. |
| README and defense documents | Included in the project. |
| Clean repository, no credentials | SkyRadar .gitignore excludes Xcode user data, build artifacts and test results. The OpenSky request uses anonymous access. |
| GitHub link and lecturer approval | Submission and approval are tracked by the student. |
