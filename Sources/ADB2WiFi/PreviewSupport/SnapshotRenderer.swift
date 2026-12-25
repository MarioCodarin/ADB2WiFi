#if DEBUG
import ADB2WiFiCore
import AppKit
import SwiftUI

/// Debug-only PNG renderer used for visual QA and the README screenshot.
private final class EphemeralDefaults: DefaultsStorage {
    private var values: [String: Any] = [:]
    func string(forKey defaultName: String) -> String? { values[defaultName] as? String }
    func integer(forKey defaultName: String) -> Int { values[defaultName] as? Int ?? 0 }
    func object(forKey defaultName: String) -> Any? { values[defaultName] }
    func set(_ value: Any?, forKey defaultName: String) { values[defaultName] = value }
}

@MainActor
enum SnapshotRenderer {
    static func render(to path: String) {
        let mode = ProcessInfo.processInfo.environment["ADB2WIFI_SNAPSHOT_MODE"] ?? "devices"
        let settings = AppSettings(storage: EphemeralDefaults())
        let store = DeviceStore(settings: settings, runner: ProcessCommandRunner())
        let model = PopoverModel(showingSettings: mode == "settings")
        if mode == "devices" {
            store.replaceDevicesForPreview(FixtureDevices.showcase)
        } else if mode == "recent" {
            store.replaceDevicesForPreview([])
            settings.remember(
                endpoint: "192.0.2.42:5555",
                model: "Pixel 8 Pro",
                for: "TEST00000008",
                lastConnected: Date().addingTimeInterval(-2 * 3600)
            )
            settings.remember(
                endpoint: "198.51.100.55:5555",
                model: "Pixel 6",
                for: "TEST00000009",
                lastConnected: Date().addingTimeInterval(-11 * 86_400)
            )
        } else if mode == "settings" {
            store.replaceDevicesForPreview(FixtureDevices.showcase)
        }
        let coordinator = ConnectionCoordinator(store: store, clientProvider: { store.makeClient() })

        let height: CGFloat = mode == "recent" ? 300 : 540
        let root = PopoverRootView(
            settings: settings,
            store: store,
            model: model,
            coordinator: coordinator,
            onQuit: {},
            onChooseADB: {}
        )
        .frame(width: Theme.popoverWidth, height: height)

        let light = root.environment(\.colorScheme, .light)
        let dark = root.environment(\.colorScheme, .dark)
        write(light, appearance: .aqua, to: path)
        write(dark, appearance: .darkAqua, to: path.replacingOccurrences(of: ".png", with: "-dark.png"))
    }

    private static func write(_ view: some View, appearance name: NSAppearance.Name, to path: String) {
        var rendered: NSImage?
        let render = {
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            renderer.isOpaque = false
            rendered = renderer.nsImage
        }
        if let appearance = NSAppearance(named: name) {
            appearance.performAsCurrentDrawingAppearance(render)
        } else {
            render()
        }
        guard
            let image = rendered,
            let tiff = image.tiffRepresentation,
            let bitmap = NSBitmapImageRep(data: tiff),
            let png = bitmap.representation(using: .png, properties: [:])
        else {
            Log.app.error("snapshot render failed")
            return
        }
        do {
            try png.write(to: URL(fileURLWithPath: path))
            Log.app.notice("snapshot written path=\(path, privacy: .public)")
        } catch {
            Log.app.error("snapshot write failed error=\(String(describing: error), privacy: .private)")
        }
    }
}
#endif
