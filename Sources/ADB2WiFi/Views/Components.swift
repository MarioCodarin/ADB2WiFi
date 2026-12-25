import AppKit
import SwiftUI

/// Small, quiet capsule used for transport and state labels.
struct CapsuleBadge: View {
    let text: String
    var systemImage: String?
    var tint: Color = .secondary
    var emphasized: Bool = false
    var emphasizedFill: Color?

    var body: some View {
        HStack(spacing: 3) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 8, weight: .bold))
            }
            Text(text)
                .font(.system(size: 9, weight: .semibold))
                .textCase(.uppercase)
                .tracking(0.4)
        }
        .foregroundStyle(emphasized ? Color.white : tint)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(
            emphasized ? (emphasizedFill ?? tint) : tint.opacity(0.12),
            in: Capsule()
        )
    }
}

/// Rounded square icon badge used on device and recent connection rows.
struct IconBadge: View {
    let systemImage: String
    var size: CGFloat = 30
    var iconSize: CGFloat = 14
    var cornerRadius: CGFloat = 8
    var tint: Color = Theme.accent

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(tint.opacity(0.14))
                .frame(width: size, height: size)
            Image(systemName: systemImage)
                .font(.system(size: iconSize, weight: .medium))
                .foregroundStyle(tint)
        }
        .accessibilityHidden(true)
    }
}

/// Icon + title + optional detail. Used for success, warning, and failure states.
struct StatusLine: View {
    let systemImage: String
    let tint: Color
    let title: String
    var detail: String?

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 16, height: 16)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)
                if let detail {
                    Text(detail)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Copies a string and briefly confirms it in place.
struct CopyButton: View {
    let text: String
    var label: String = "Copy"
    var systemImage: String = "doc.on.doc"

    @ViewState private var copied = false
    @ViewState private var resetTask: Task<Void, Never>?

    var body: some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
            resetTask?.cancel()
            withAnimation(.easeOut(duration: 0.15)) { copied = true }
            resetTask = Task {
                do {
                    try await Task.sleep(for: .seconds(1.2))
                } catch {
                    return
                }
                withAnimation(.easeOut(duration: 0.15)) { copied = false }
                resetTask = nil
            }
        } label: {
            Label(copied ? "Copied" : label, systemImage: copied ? "checkmark" : systemImage)
                .font(.system(size: 11, weight: .medium))
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .accessibilityLabel(copied ? "Copied" : label)
        .onDisappear {
            resetTask?.cancel()
            resetTask = nil
            copied = false
        }
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .textCase(.uppercase)
            .tracking(0.7)
            .foregroundStyle(.tertiary)
    }
}

/// Settings row with leading title/caption and a trailing-aligned switch.
struct SettingsToggleRow<Accessory: View>: View {
    let title: String
    var subtitle: String?
    @Binding var isOn: Bool
    var accessibilityHint: String = ""
    @ViewBuilder var accessory: () -> Accessory

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 8)
                Toggle(title, isOn: $isOn)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .accessibilityLabel(title)
                    .accessibilityHint(accessibilityHint)
            }
            accessory()
        }
    }
}

extension SettingsToggleRow where Accessory == EmptyView {
    init(
        title: String,
        subtitle: String? = nil,
        isOn: Binding<Bool>,
        accessibilityHint: String = ""
    ) {
        self.title = title
        self.subtitle = subtitle
        self._isOn = isOn
        self.accessibilityHint = accessibilityHint
        self.accessory = { EmptyView() }
    }
}

/// Human-friendly relative timestamp ("just now", "2 hours ago", "1 week ago").
@MainActor
enum RelativeTimestamp {
    private static let formatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        formatter.dateTimeStyle = .numeric
        formatter.locale = .autoupdatingCurrent
        return formatter
    }()

    static func string(for date: Date, relativeTo now: Date = Date()) -> String {
        let interval = abs(now.timeIntervalSince(date))
        if interval < 45 { return "just now" }
        return formatter.localizedString(for: date, relativeTo: now)
    }
}

/// Subtle hover plate for quiet icon and footer actions.
struct HoverHighlightModifier: ViewModifier {
    var cornerRadius: CGFloat = 6
    var horizontalPadding: CGFloat = 6
    var verticalPadding: CGFloat = 4
    @ViewState private var isHovering = false

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background(
                isHovering ? Theme.hoverFill : .clear,
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.12)) { isHovering = hovering }
            }
    }
}

extension View {
    func subtleHover(cornerRadius: CGFloat = 6, horizontal: CGFloat = 6, vertical: CGFloat = 4) -> some View {
        modifier(HoverHighlightModifier(
            cornerRadius: cornerRadius,
            horizontalPadding: horizontal,
            verticalPadding: vertical
        ))
    }
}
