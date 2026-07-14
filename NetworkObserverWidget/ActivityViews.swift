import SwiftUI
import WidgetKit

/// Lock Screen presentation of the network Live Activity — same presenter, same
/// vocabulary as the app hero ("Connected", "Offline", "VPN — No Network").
struct NetworkActivityLockScreenView: View {
    let presenter: NetworkSnapshotPresenter

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: presenter.heroSymbol)
                .font(.system(size: 32))
                .foregroundStyle(presenter.heroTint)
            VStack(alignment: .leading, spacing: 3) {
                Text(presenter.headline)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(presenter.heroSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding()
    }
}
