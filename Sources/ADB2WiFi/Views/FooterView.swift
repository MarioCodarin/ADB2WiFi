import SwiftUI

struct FooterView: View {
    var onSettings: () -> Void
    var onQuit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onSettings) {
                Label("Settings", systemImage: "gearshape")
                    .subtleHover(cornerRadius: 5, horizontal: 6, vertical: 3)
            }
            .accessibilityLabel("Settings")

            Spacer(minLength: 4)

            Text("v\(AppInfo.version)")
                .foregroundStyle(.tertiary)
                .accessibilityLabel("Version \(AppInfo.version)")

            Spacer(minLength: 4)

            Button(action: onQuit) {
                Label("Quit", systemImage: "power")
                    .subtleHover(cornerRadius: 5, horizontal: 6, vertical: 3)
            }
            .accessibilityLabel("Quit ADB2WiFi")
        }
        .font(.system(size: 10, weight: .medium))
        .labelStyle(.titleAndIcon)
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }
}
