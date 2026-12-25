import ADB2WiFiCore
import AppKit
import SwiftUI

struct SettingsPaneView: View {
    @Bindable var settings: AppSettings
    @Bindable var store: DeviceStore
    var onChooseADB: () -> Void
    var onDone: () -> Void

    @FocusState private var focusedField: Field?
    @ViewState private var adbPathDraft = ""
    @ViewState private var portDraft = ""
    @ViewState private var portError: String?
    @ViewState private var launchAtLogin = LaunchAtLogin.isEnabled || LaunchAtLogin.requiresApproval
    @ViewState private var launchAtLoginRequiresApproval = LaunchAtLogin.requiresApproval
    @ViewState private var launchAtLoginError: String?
    @ViewState private var notificationsError: String?

    private enum Field: Hashable {
        case adbPath
        case port
    }

    private var resolvedADB: URL? { store.adbPath ?? store.resolvedExecutable() }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(Theme.hairline)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    adbSection
                    connectionSection
                    generalSection
                    diagnosticsSection
                }
                .padding(14)
            }
            Divider().overlay(Theme.hairline)
            footer
        }
        .onAppear {
            adbPathDraft = settings.adbPathOverride?.path ?? ""
            portDraft = String(settings.port)
            refreshLaunchAtLoginStatus()
            focusedField = nil
            Task { await store.refreshVersion() }
        }
        .onDisappear {
            commitADBPath()
            commitPort()
        }
        .onChange(of: settings.adbPathOverride) { _, newValue in
            let path = newValue?.path ?? ""
            if adbPathDraft != path {
                adbPathDraft = path
            }
            Task { await store.refreshVersion() }
        }
        .onChange(of: focusedField) { previous, current in
            if previous == .adbPath && current != .adbPath {
                commitADBPath()
            } else if previous == .port && current != .port {
                commitPort()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshLaunchAtLoginStatus()
        }
    }

    // MARK: Header & Footer

    private var header: some View {
        HStack {
            Text("Settings")
                .font(.system(size: 13, weight: .semibold))
            Spacer()
            Button("Done", action: finish)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .accessibilityLabel("Done")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Text("ADB2WiFi \(AppInfo.version)")
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
            Spacer()
            Link("GitHub", destination: AppInfo.repository)
                .font(.system(size: 9))
            Text("·")
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
            Link("MIT License", destination: AppInfo.repository.appendingPathComponent("blob/main/LICENSE"))
                .font(.system(size: 9))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    // MARK: Sections

    private var adbSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(text: "Android Platform Tools")

            HStack(spacing: 6) {
                TextField("Auto-detected", text: $adbPathDraft)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 10, design: .monospaced))
                    .focused($focusedField, equals: .adbPath)
                    .onSubmit { focusedField = nil }
                    .accessibilityLabel("Path to adb")

                Button("Choose…") {
                    focusedField = nil
                    onChooseADB()
                }
                .controlSize(.small)
                .accessibilityLabel("Choose adb executable")
            }

            resolvedStatus
        }
    }

    @ViewBuilder
    private var resolvedStatus: some View {
        if let resolvedADB {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.success)
                    Text(store.adbVersion.map { "adb \($0)" } ?? "adb found")
                        .font(.system(size: 10, weight: .medium))
                    Spacer(minLength: 4)
                    if settings.adbPathOverride != nil {
                        autoDetectButton
                    }
                }
                Text(resolvedADB.path)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
                    .help(resolvedADB.path)
                if let override = settings.adbPathOverride, override.path != resolvedADB.path {
                    Text("Custom path not found — using auto-detected adb.")
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.warning)
                    Text("No adb found. Install Platform Tools or choose a path.")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 8) {
                    CopyButton(
                        text: "brew install --cask android-platform-tools",
                        label: "Copy install command",
                        systemImage: "terminal"
                    )
                    if settings.adbPathOverride != nil {
                        autoDetectButton
                    }
                }
            }
        }
    }

    private var autoDetectButton: some View {
        Button("Auto-detect") {
            focusedField = nil
            adbPathDraft = ""
            settings.resetADBPath()
        }
        .buttonStyle(.plain)
        .font(.system(size: 9, weight: .medium))
        .foregroundStyle(Theme.accent)
        .accessibilityLabel("Auto-detect adb")
    }

    private var connectionSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionLabel(text: "Connection")
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("ADB port")
                        .font(.system(size: 11, weight: .medium))
                    Text("Used by tcpip and connect. Default 5555.")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                }
                Spacer(minLength: 8)
                TextField("5555", text: $portDraft)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 11, design: .monospaced))
                    .multilineTextAlignment(.trailing)
                    .frame(width: 66)
                    .focused($focusedField, equals: .port)
                    .onSubmit { focusedField = nil }
                    .onChange(of: portDraft) { _, newValue in
                        let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                        if trimmed.isEmpty {
                            portError = nil
                        } else if let parsed = Int(trimmed), Endpoint.isValidPort(parsed) {
                            portError = nil
                        } else {
                            portError = "Enter a port between 1 and 65535."
                        }
                    }
                    .accessibilityLabel("ADB port")
            }
            if let portError {
                Text(portError)
                    .font(.system(size: 9))
                    .foregroundStyle(Theme.warning)
            }
        }
    }

    private var generalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "General")

            SettingsToggleRow(
                title: "Launch at login",
                subtitle: launchAtLoginRequiresApproval
                    ? "Approve in System Settings › Login Items."
                    : "Opens quietly when you log in.",
                isOn: Binding(
                    get: { launchAtLogin },
                    set: { toggleLaunchAtLogin($0) }
                ),
                accessibilityHint: "Opens ADB2WiFi automatically when you log in."
            ) {
                if let launchAtLoginError {
                    Text(launchAtLoginError)
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if launchAtLoginRequiresApproval {
                    Button("Open Login Items") { LaunchAtLogin.openSystemSettings() }
                        .buttonStyle(.plain)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(Theme.accent)
                }
            }

            SettingsToggleRow(
                title: "Reconnect remembered phones",
                subtitle: rememberedSubtitle,
                isOn: $settings.autoReconnect,
                accessibilityHint: "Tries the last verified Wi-Fi endpoint when ADB2WiFi launches or wakes."
            ) {
                if !settings.rememberedConnections.isEmpty {
                    Button("Clear remembered phones") { settings.clearRememberedEndpoints() }
                        .buttonStyle(.plain)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(Theme.accent)
                        .accessibilityLabel("Clear remembered endpoints")
                }
            }

            SettingsToggleRow(
                title: "Notify when ready",
                subtitle: "One local notification while the popover is closed.",
                isOn: Binding(
                    get: { settings.notifyOnReady },
                    set: { toggleNotifyOnReady($0) }
                ),
                accessibilityHint: "Posts one notification when a phone becomes ready, while the popover is closed."
            ) {
                if let notificationsError {
                    HStack(spacing: 6) {
                        Text(notificationsError)
                            .font(.system(size: 9))
                            .foregroundStyle(Theme.warning)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        Button("Open") { ReadyNotifier.openSystemSettings() }
                            .buttonStyle(.plain)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(Theme.accent)
                    }
                }
            }
        }
    }

    private var diagnosticsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionLabel(text: "Diagnostics")
            CopyButton(
                text: diagnostics,
                label: "Copy diagnostics",
                systemImage: "stethoscope"
            )
            Text("No account, telemetry, or keys. Nothing leaves this Mac.")
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Helpers

    private var rememberedSubtitle: String {
        let count = settings.rememberedConnections.count
        if count == 0 {
            return "No remembered phones yet."
        }
        return "\(count) remembered phone\(count == 1 ? "" : "s"). Tries on launch and wake."
    }

    private var diagnostics: String {
        Diagnostics.summary(
            appVersion: AppInfo.version,
            adbPath: resolvedADB,
            adbVersion: store.adbVersion,
            deviceCount: store.devices.count,
            connectedCount: store.connectedCount,
            lastError: store.globalError
        )
    }

    private func commitADBPath() {
        let trimmed = adbPathDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            settings.resetADBPath()
            adbPathDraft = ""
            return
        }
        let expanded = (trimmed as NSString).expandingTildeInPath
        let url = URL(fileURLWithPath: expanded)
        adbPathDraft = url.path
        settings.adbPathOverride = url
    }

    private func commitPort() {
        let trimmed = portDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let parsed = Int(trimmed), Endpoint.isValidPort(parsed) else {
            portDraft = String(settings.port)
            portError = nil
            return
        }
        settings.port = parsed
        portDraft = String(settings.port)
        portError = nil
    }

    private func finish() {
        commitADBPath()
        commitPort()
        onDone()
    }

    private func refreshLaunchAtLoginStatus() {
        launchAtLoginRequiresApproval = LaunchAtLogin.requiresApproval
        launchAtLogin = LaunchAtLogin.isEnabled || launchAtLoginRequiresApproval
    }

    private func toggleLaunchAtLogin(_ newValue: Bool) {
        do {
            try LaunchAtLogin.set(newValue)
            refreshLaunchAtLoginStatus()
            launchAtLoginError = nil
        } catch {
            refreshLaunchAtLoginStatus()
            launchAtLoginError = error.localizedDescription
        }
    }

    private func toggleNotifyOnReady(_ newValue: Bool) {
        settings.notifyOnReady = newValue
        guard newValue else {
            notificationsError = nil
            return
        }
        Task {
            let granted = await ReadyNotifier.requestAuthorization()
            guard settings.notifyOnReady else { return }
            if granted {
                notificationsError = nil
            } else {
                settings.notifyOnReady = false
                notificationsError = ReadyNotifier.isSupported
                    ? "Allow notifications in System Settings."
                    : "Notifications require the packaged app."
            }
        }
    }
}
