import SwiftUI
import UIKit

/// Small shared helpers so the source icon/color/label logic isn't
/// duplicated across every view that shows a reel.
enum ReelSource {
    static func icon(for source: String) -> String {
        switch source {
        case "instagram": return "camera.fill"
        case "youtube": return "play.rectangle.fill"
        default: return "link"
        }
    }

    static func color(for source: String) -> Color {
        switch source {
        case "instagram": return .pink
        case "youtube": return .red
        default: return .gray
        }
    }

    static func label(for source: String) -> String {
        switch source {
        case "instagram": return "Instagram"
        case "youtube": return "YouTube"
        default: return "Link"
        }
    }
}

enum ReelStatus {
    static func color(for status: String) -> Color {
        switch status {
        case "ready": return .green
        case "downloading": return .blue
        case "failed": return .red
        default: return .secondary
        }
    }

    static func icon(for status: String) -> String {
        switch status {
        case "ready": return "checkmark.circle.fill"
        case "downloading": return "arrow.down.circle.fill"
        case "failed": return "exclamationmark.triangle.fill"
        default: return "clock.fill"
        }
    }

    static func label(for status: String) -> String {
        switch status {
        case "ready": return "Ready"
        case "downloading": return "Downloading…"
        case "failed": return "Failed"
        default: return "Pending"
        }
    }
}

extension Color {
    /// Warm "sunrise" accent used across the app.
    static let sunrise = Color(red: 1.0, green: 0.42, blue: 0.28)
}

extension Haptic {
    static func light() { Haptic.impact(.light) }
    static func success() { Haptic.notify(.success) }
}

/// Thin wrapper so call sites read as `Haptic.light()` instead of spelling
/// out generator boilerplate every time.
enum Haptic {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}
