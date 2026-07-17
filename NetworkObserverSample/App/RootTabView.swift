import SwiftUI

struct RootTabView: View {
    @Environment(ObservationCoordinator.self) private var coordinator

    var body: some View {
        TabView {
            StatusView()
                .tabItem { Label("Status", systemImage: "dot.radiowaves.left.and.right") }
            HistoryView()
                .tabItem { Label("History", systemImage: "clock") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        // Begin observing as soon as the UI appears (frames 1–2). The Stop button
        // returns to the idle state (frame 3).
        .task { coordinator.start() }
    }
}

#Preview {
    // The composition root's environment, rebuilt from live controllers (7.5).
    let settings = ObservationSettings()
    RootTabView()
        .environment(settings)
        .environment(ObservationCoordinator(settings: settings))
        .environment(PermissionService())
        .environment(LiveActivityController())
}
