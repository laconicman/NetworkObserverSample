import SwiftUI
import WidgetKit

/// Lock Screen presentation of the network Live Activity — same vocabulary as the
/// app hero ("Connected", "Offline", "VPN — No Network"), storing only the values it
/// renders (Course 3.2).
struct NetworkActivityLockScreenView: View {
    let symbolName: String
    let tint: Color
    let headline: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbolName)
                .font(.system(size: 32))
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 3) {
                Text(headline)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding()
    }
}

extension NetworkActivityLockScreenView {
    /// Bridges from the presenter at the call site (Course 3.4).
    init(presenter: NetworkSnapshotPresenter) {
        self.init(
            symbolName: presenter.heroSymbol,
            tint: presenter.heroTint,
            headline: presenter.headline,
            subtitle: presenter.heroSubtitle
        )
    }
}

#Preview {
    NetworkActivityLockScreenView(
        symbolName: "wifi",
        tint: .blue,
        headline: "Connected",
        subtitle: "Wi-Fi · HomeNet-5G"
    )
}
