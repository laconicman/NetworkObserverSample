# Network Observer Sample

A SwiftUI **iPhone** app demonstrating [`NetworkPathMonitor`](https://github.com/laconicman/NetworkPathMonitor) —
observing live connectivity as state and rendering it honestly, including the platform
capabilities iOS restricts or no longer exposes.

This is a **separate repository** from the package: it consumes the package as a public
Swift Package Manager dependency (`url` @ `1.1.0`), exactly as a real client would. The
package is **not** modified.

## What it shows

- **A `@MainActor @Observable` bridge** (`ObservationCoordinator`) over the package. The
  package is a `struct NetworkPathMonitor` that is an `AsyncSequence` — no `.shared`,
  `.start()/.stop()`, or Combine. The coordinator models start/stop by owning the `Task`
  that iterates the stream, mutating state only on the main actor (no `@unchecked Sendable`,
  no background-queue data race, no leaked monitor). It iterates `nwPaths()` and derives
  `NetworkPath(raw)` — using the package's mirror for the chips and its raw-`NWPath` escape
  hatch for IPv4/IPv6/DNS/gateways.
- **Status tab** — hero + observing/idle/offline states; flag chips in one canonical order
  (`Online · Expensive/Low-Cost · Constrained/Unrestricted`, matching `NetworkPath`'s field
  order); DETAILS for Path / Reachability / Addresses / Wi-Fi / Cellular. The Path section
  surfaces the 1.1.0 VPN-aware fields: **Uses** (`usesInterfaceType` — the physical media
  under a `utun` primary) and the unsatisfied **Reason** (e.g. "VPN inactive").
- **History tab** — *the event log is OSLog itself*: the coordinator writes one entry per
  change, the tab reads them back via `OSLogStore` (search + level/time/metadata filters),
  and the detail sheet recovers the full snapshot embedded in each log line.
- **Settings tab** — observe/notify gates (`@AppStorage`, mirrored to the App Group), and a
  Permissions screen (PermissionsKit) that renders every restricted field honestly:
  `Requires Location`, `Deprecated`, `No public API`, `Spoofed since iOS 7`.
- **WidgetKit extension** — small/medium + Lock-Screen accessories, reading the latest
  snapshot from the App Group.

Restricted/never-available fields are **never silently omitted** — they show the honest
state, so the app teaches the platform's limits. (`.satisfied` ≠ reachable: the library
does no captive-portal detection by design.)

## Requirements

- Xcode 16+ (developed against Xcode 26), iOS 17+.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).
- A signing **team** for the App Group + Access-Wi-Fi-Information entitlement (set
  `DEVELOPMENT_TEAM` in `project.yml`, or pick it in Xcode ▸ Signing & Capabilities).
  Simulator builds need no team — SSID then reads the honest "Requires Location".

## Build & run

```sh
xcodegen generate            # NetworkObserverSample.xcodeproj from project.yml
open NetworkObserverSample.xcodeproj
```

Run on an iOS Simulator or device. (The `.xcodeproj` is git-ignored; `project.yml` is the
source of truth.) Toggle the network (Simulator ▸ Features, or device control center) to see
Status, History, and the widget update live.

> Note on the Simulator: network values reflect the **host Mac's** stack — e.g. a host VPN
> can surface as a `utun` interface with IPv4/IPv6/DNS reported `No`. A real device on Wi-Fi
> shows `en0` and `Yes`.

## Layout

```
Shared/            NetworkSnapshot (Codable DTO), SharedState (App Group), SF Symbols — app + widget
NetworkObserverSample/
  App/             app entry, RootTabView
  Model/           ObservationCoordinator, NetworkProbe, ChangeDetector, presenter
  Status/ History/ Settings/   the three tabs
NetworkObserverWidget/   WidgetKit extension
```

## License

Apache-2.0 — see [`LICENSE`](LICENSE).
