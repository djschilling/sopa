# SOPA

Slide rows and columns on a 4×4 board to connect both gates using every pipe.
Play through 100 levels, solve the daily puzzle or race the clock in SOPA Blitz.

[iPhone beta on TestFlight](https://sopaapp.com/#app) · [Website](https://sopaapp.com)

## Projects

Clone this repository once and open the relevant directory in your IDE.

| Directory | Open | Local checks from the repository root |
| --- | --- | --- |
| [android/](android/README.md) | Android Studio, Kotlin and Jetpack Compose | `(cd android && ./gradlew testDebugUnitTest assembleDebug)` |
| [ios/](ios/README.md) | `ios/SOPA.xcodeproj` in Xcode | `(cd ios && xcodebuild -project SOPA.xcodeproj -scheme SOPA -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test)` |
| [website/](website/README.md) | Astro and TypeScript | `(cd website && npm ci && npm run build)` |

For Android, use JDK 21 and Android SDK 36. Keep machine-specific SDK and signing settings in
`android/local.properties` and `android/keystore.properties`. For iOS, choose an installed simulator.
Run `npm run dev` from `website/` for a local preview.

## Automation

The [iOS workflow](.github/workflows/ios-ci.yml) runs for changes to iOS.
The [Pages workflow](.github/workflows/deploy.yml) builds and deploys changes to
`website/` or the daily puzzle catalog on `master`. Both workflows also support manual runs.
See the [website deployment notes](website/README.md#deployment) for the production configuration.

## Licenses

See the [Android license](android/LICENSE.txt) and [iOS license](ios/LICENSE).
