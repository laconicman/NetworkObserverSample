# Network Observer Sample

[![Ask DeepWiki](https://deepwiki.com/badge.svg)](https://deepwiki.com/laconicman/NetworkObserverSample)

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
  under a `utun` primary) and the unsatisfied **Reason** (e.g. "VPN inactive"). A satisfied
  tunnel with **no physical underlay** (kill-switch VPN after the real network died — the
  path honestly stays `.satisfied`) renders as "VPN — No Network", not "Connected".
- **History tab** — *the event log is OSLog itself*: the coordinator writes one entry per
  change, the tab reads them back via `OSLogStore` (search + level/time/metadata filters),
  and the detail sheet recovers the full snapshot embedded in each log line.
- **Settings tab** — observe/notify gates (`@AppStorage`, mirrored to the App Group), and a
  Permissions screen (PermissionsKit) that renders every restricted field honestly:
  `Requires Location`, `Deprecated`, `No public API`, `Spoofed since iOS 7`.
- **WidgetKit extension** — small/medium + Lock-Screen accessories, reading the latest
  snapshot from the App Group and rendering it through the **same shared
  `NetworkSnapshotPresenter`** as the app's hero — one source of display truth, so the
  widget shows "VPN — No Network" and friends identically.
- **Live Activity** — Lock Screen banner + Dynamic Island (Settings ▸ Lock Screen), fed by
  the coordinator's fan-out and refreshed by tier-1 background wakes. Honestly labeled:
  without location/audio background modes (what navigators and players use), it shows the
  last known state between wakes, and the system ends it after ~8 h.
- **Local notifications with honest liveness tiers** — foreground banners via a
  notification-center delegate, a ~30 s grace period after backgrounding, and a
  best-effort `BGAppRefreshTask` chain while suspended. See *Notifications & background*.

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

## Notifications & background

Change notifications work in three regimes, honestly labeled:

- **Foreground** — the path stream posts immediately; banners actually show because the app
  installs a `UNUserNotificationCenterDelegate` (`NotificationPresenter`) — without one,
  iOS silently drops foreground notifications.
- **~30 s after backgrounding (Tier 0)** — a background-task assertion keeps the
  observation stream alive through the system-granted grace period.
- **Suspended (Tier 1)** — a `BGAppRefreshTask` chain (`BackgroundRefresher`) wakes the app
  opportunistically: sample the path once, diff against the last App Group snapshot,
  notify, refresh the widget, re-schedule. The system decides *when* (typically tens of
  minutes; requires Background App Refresh ON; never after a force quit) — best-effort by
  platform contract, not real-time.

To exercise Tier 1 on a device: run from Xcode, background the app, pause the debugger and
resume after:

```
e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.laconicman.NetworkObserverSample.refresh"]
```

## Layout

```
Shared/            NetworkSnapshot (Codable DTO), NetworkSnapshotPresenter + FlagChip,
                   NetworkActivityAttributes, SharedState (App Group), SF Symbols — app + widget
NetworkObserverSample/
  App/             app entry, RootTabView
  Model/           ObservationCoordinator, NetworkProbe, ChangeDetector/Notifier,
                   BackgroundRefresher, LiveActivityController, snapshot mapping
  Support/         NotificationPresenter, Formatters
  Status/ History/ Settings/   the three tabs
NetworkObserverWidget/   WidgetKit extension
```

## License

Apache-2.0 — see [`LICENSE`](LICENSE).
