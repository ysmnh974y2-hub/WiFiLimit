# WiFi Limit — Xcode project

Native SwiftUI starter project for iOS 17+.

## Important measurement limitation

This project does **not** have a supported Apple API that guarantees total device Wi-Fi usage. It contains an experimental `getifaddrs()` sampler that:
- samples BSD interface counters only while the app is running;
- uses `NWPathMonitor` to confirm that the active path uses Wi-Fi;
- heuristically aggregates interfaces whose names begin with `en`;
- can include non-Internet/local traffic, miss interfaces, reset, or be unavailable;
- cannot reliably split usage across midnight if the app was not sampling at the boundary;
- is not a reliable background data cap or carrier/router billing meter.

Do not market this build as an accurate Wi-Fi usage meter. Validate the counter behavior on physical devices and different iOS versions before relying on it.

## Open in Xcode

1. Open `WiFiLimit.xcodeproj`.
2. Select the `WiFiLimit` scheme and an iPhone simulator or connected iPhone.
3. In Signing & Capabilities, select your Personal Team for local development.
4. Change the bundle identifier from `com.example.WiFiLimit` to a unique identifier.
5. The main app target is intentionally configured without App Groups so it can be tested with free Personal Team signing.
6. The WidgetKit extension is included as a separate target but is not yet embedded in the app. To activate it, register an App Group with an eligible Apple Developer team, use the same group identifier in both targets and in `UsageStore.swift` / `WiFiLimitWidget.swift`, then add the widget extension as an embedded app extension.
7. Build and run the `WiFiLimit` scheme.

## Targets

- `WiFiLimit`: SwiftUI app, local JSON persistence, notifications, experimental interface counter.
- `WiFiLimitWidget`: WidgetKit extension scaffold. It requires an App Group and must be embedded into the app after provisioning supports that capability.

## Known MVP limitations

- The reset-time setting is stored but current daily bucketing uses local calendar midnight. Custom reset-time support is not yet implemented.
- Background refresh is not implemented; iOS does not guarantee periodic background execution.
- Widget refresh is controlled by WidgetKit and is not real-time.
- App Group identifier must be changed consistently in the widget source and both entitlements before activating the widget.
- This project has not been compiled with Xcode in this environment. Build and device validation are required.

## Product recommendation

For a commercial product with reliable total Wi-Fi usage, consider router integrations (vendor-specific APIs) or a VPN architecture only if the product and App Review requirements make it viable. A standalone no-VPN iOS app cannot promise complete device-wide Wi-Fi accounting.
