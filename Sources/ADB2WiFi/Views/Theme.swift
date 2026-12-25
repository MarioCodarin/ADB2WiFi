import AppKit
import SwiftUI

enum Theme {
    static let popoverWidth: CGFloat = 340
    static let corner: CGFloat = 12
    static let rowCorner: CGFloat = 10

    /// One adaptive accent used for primary actions and the mark. Slightly brighter in
    /// dark mode so glyphs and small badges keep clear contrast on dark surfaces.
    static let accent = Color(nsColor: NSColor(name: nil) { appearance in
        if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
            return NSColor(red: 0.24, green: 0.56, blue: 1.00, alpha: 1.0)
        }
        return NSColor(red: 0.04, green: 0.42, blue: 0.98, alpha: 1.0)
    })
    static let success = Color(nsColor: NSColor(name: nil) { appearance in
        if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
            return NSColor(red: 0.20, green: 0.78, blue: 0.46, alpha: 1.0)
        }
        return NSColor(red: 0.10, green: 0.62, blue: 0.35, alpha: 1.0)
    })
    static let warning = Color(nsColor: NSColor(name: nil) { appearance in
        if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
            return NSColor(red: 0.98, green: 0.65, blue: 0.22, alpha: 1.0)
        }
        return NSColor(red: 0.86, green: 0.48, blue: 0.06, alpha: 1.0)
    })

    static let cardFill = Color(nsColor: .controlBackgroundColor).opacity(0.55)
    static let cardStroke = Color.primary.opacity(0.08)
    static let hairline = Color.primary.opacity(0.08)
    static let hoverFill = Color.primary.opacity(0.07)
    /// Slightly deeper green fill so white text inside emphasized badges stays high-contrast in both modes.
    static let successFill = Color(red: 0.08, green: 0.52, blue: 0.29)
}

/// `State` the property wrapper. Newer SDKs also ship a `@State` macro whose plugin is
/// absent from a Command Line Tools-only toolchain; a typealias never resolves to the macro.
/// This keeps `swift build` working without Xcode while preserving the familiar syntax.
typealias ViewState<Value> = State<Value>

enum DebugFlags {
    static var showSettingsOnLaunch: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["ADB2WIFI_SHOW_SETTINGS"] == "1"
        #else
        false
        #endif
    }

    static var lightAppearance: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["ADB2WIFI_APPEARANCE"] == "light"
        #else
        false
        #endif
    }
}

enum AppInfo {
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
    }

    static let repository = URL(string: "https://github.com/MarioCodarin/ADB2WiFi")!
}
