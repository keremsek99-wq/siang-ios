# Siang — learn Thai by ear and by eye

iOS app (SwiftUI, iOS 17+) for long-stay foreigners in Thailand: the five tones, the 44 consonants by class, and short real-life scenes.

## Layout

- `SiangKit/` — Swift package with everything that is not UI, tested with `swift test --package-path SiangKit`:
  consonants and classes, the tone rule engine, the checked word list, the 24-lesson course, tone drills,
  two-button spaced review, streaks, the six scenes, and the learner's saved progress.
- `Siang/` — the app: `Design/` (colours, type, tactile buttons, the gecko mascot, tone glyphs),
  `Services/` (speech, microphone and pitch tracing, StoreKit 2), `Features/` (one file per screen).
- `project.yml` — XcodeGen spec. The Xcode project is generated, not committed.

## Build

```
brew install xcodegen
xcodegen generate
open Siang.xcodeproj
```

The scheme runs with `Siang/Siang.storekit`, so purchases work in the simulator without App Store Connect.

## CI

- `CI` (every pull request): SiangKit tests and an unsigned build.
- `TestFlight` (push to `main`): signed archive and upload. Pushing a `signing/...` branch validates without uploading.

## One-time setup in App Store Connect

1. App ID `com.keremsekerci.siang`, then an app record (suggested name: "Siang: Learn Thai & Tones").
2. Subscription group **Siang** with `com.keremsekerci.siang.yearly` (1 year, 7-day free introductory offer)
   and `com.keremsekerci.siang.monthly` (1 month). Non-consumable `com.keremsekerci.siang.lifetime`.
   Family Sharing on for all three.
3. Repository secrets: `IOS_DIST_P12_BASE64`, `IOS_DIST_P12_PASSWORD`, `ASC_KEY_ID`, `ASC_ISSUER_ID`,
   `ASC_KEY_P8_BASE64`, `APPLE_TEAM_ID`, `ASC_APP_ID`. The provisioning profile is created by `scripts/asc_signing.py`.
4. Privacy policy URL: `https://keremsek99-wq.github.io/siang-ios/privacy` (GitHub Pages from `docs/`).

## Known gaps in this first build

- Audio is the device's Thai text-to-speech voices. The tone drills rotate through every Thai voice the device has.
  Store text must not claim native-speaker recordings until real recordings replace it.
- The 15 concept lessons (vowels, tone rules, leading ห and อ, clusters, signs, menus, messages) live in
  `SiangKit/Sources/SiangKit/Concepts.swift`; tests check every word against the tone rules.
- Only ถ has its picture (the bag). The other 43 key-word pictures are still to be drawn.
- All Thai lines and romanizations need a native speaker's review before release.
