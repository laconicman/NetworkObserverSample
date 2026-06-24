import SwiftUI

/// Status tab (handoff §4, frames 1–4). Hero + observation control + DETAILS, or the
/// idle state when stopped. All colors semantic, so Dark mode (frame 4) is free.
struct StatusView: View {
    @Environment(ObservationCoordinator.self) private var coordinator

    private var presenter: NetworkSnapshotPresenter { .init(snapshot: coordinator.snapshot) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    StatusHeroCard(presenter: presenter, isObserving: coordinator.isObserving)
                }

                controlSection

                if coordinator.isObserving {
                    StatusDetailSections(presenter: presenter)
                } else {
                    Section {
                        ContentUnavailableView(
                            "Not Observing",
                            systemImage: "pause.circle",
                            description: Text("Start observing to read the live network path.")
                        )
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Status")
            .toolbar { toolbarMenu }
        }
    }

    @ViewBuilder private var controlSection: some View {
        Section {
            if coordinator.isObserving {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        if let startedAt = coordinator.startedAt {
                            Text("Active since \(Formatters.clock.string(from: startedAt))")
                                .font(.subheadline)
                        }
                        Text("\(coordinator.eventCount) events")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Stop", systemImage: "stop.fill") { coordinator.stop() }
                        .buttonStyle(.bordered)
                        .tint(.red)
                }
            } else {
                Button {
                    coordinator.start()
                } label: {
                    Label("Start Observing", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    @ToolbarContentBuilder private var toolbarMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button("Copy Snapshot", systemImage: "doc.on.doc") {
                    UIPasteboard.general.string = snapshotText
                }
                ShareLink(item: snapshotText) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
    }

    private var snapshotText: String {
        let s = coordinator.snapshot
        return """
        Network Observer
        \(presenter.headline) — \(presenter.heroSubtitle)
        Status: \(presenter.statusLabel)
        Expensive: \(s.isExpensive ? "Yes" : "No") · Constrained: \(s.isConstrained ? "Yes" : "No")
        IPv4/IPv6/DNS: \(s.supportsIPv4 ? "Y" : "N")/\(s.supportsIPv6 ? "Y" : "N")/\(s.supportsDNS ? "Y" : "N")
        Local IP: \(s.localIPv4 ?? "—")
        SSID: \(presenter.display(s.ssid))
        """
    }
}
