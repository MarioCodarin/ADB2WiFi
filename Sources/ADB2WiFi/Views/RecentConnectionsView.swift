import ADB2WiFiCore
import SwiftUI

/// Rows for phones that are remembered but not currently listed by `adb devices`.
struct RecentConnectionsView: View {
    let connections: [RememberedDevice]
    var showsEmptyHeader: Bool
    var onReconnect: (RememberedDevice) async -> Bool
    var onForget: (RememberedDevice) -> Void

    @ViewState private var connecting: Set<DeviceIdentity> = []
    @ViewState private var failures: Set<DeviceIdentity> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if showsEmptyHeader {
                VStack(alignment: .leading, spacing: 2) {
                    Text("No phones connected")
                        .font(.system(size: 12, weight: .semibold))
                    Text("Reconnect a phone you used before, or plug in USB.")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 2)
            }

            SectionLabel(text: "Recently connected")

            ForEach(connections) { connection in
                row(connection)
            }
        }
        .padding(.horizontal, 2)
    }

    private func row(_ connection: RememberedDevice) -> some View {
        let displayName = connection.model.isEmpty ? "Android phone" : connection.model
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                IconBadge(
                    systemImage: "clock.arrow.circlepath",
                    size: 28,
                    iconSize: 12,
                    cornerRadius: 7
                )

                VStack(alignment: .leading, spacing: 1) {
                    Text(displayName)
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                    Text(connection.endpoint)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer(minLength: 4)

                if connecting.contains(connection.identity) {
                    ProgressView()
                        .controlSize(.small)
                        .frame(width: 66)
                } else {
                    Button("Reconnect") { reconnect(connection) }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .accessibilityLabel("Reconnect \(displayName)")
                    Button {
                        onForget(connection)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .bold))
                            .frame(width: 14, height: 14)
                            .subtleHover(cornerRadius: 5, horizontal: 4, vertical: 4)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .help("Forget this phone")
                    .accessibilityLabel("Forget \(displayName)")
                }
            }

            TimelineView(.periodic(from: .now, by: 60)) { context in
                Text("Last connected \(RelativeTimestamp.string(for: connection.lastConnected, relativeTo: context.date))")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
            }

            if failures.contains(connection.identity) {
                Text("Not reachable. Check that the phone is on Wi-Fi.")
                    .font(.system(size: 9))
                    .foregroundStyle(Theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(9)
        .background(Theme.cardFill, in: RoundedRectangle(cornerRadius: Theme.rowCorner, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.rowCorner, style: .continuous)
                .strokeBorder(Theme.cardStroke)
        )
        .accessibilityElement(children: .contain)
    }

    private func reconnect(_ connection: RememberedDevice) {
        guard !connecting.contains(connection.identity) else { return }
        connecting.insert(connection.identity)
        failures.remove(connection.identity)
        Task { @MainActor in
            let connected = await onReconnect(connection)
            connecting.remove(connection.identity)
            if !connected {
                failures.insert(connection.identity)
            }
        }
    }
}
