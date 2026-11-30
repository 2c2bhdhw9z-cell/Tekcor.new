import Foundation
import SwiftUI

/// Launch arguments. The screenshot tests use them; nothing here changes the app in normal use.
enum LaunchOptions {
    static var arguments: [String] { ProcessInfo.processInfo.arguments }

    /// "-demo" runs the app with sample data: no GitHub, no keys, no network.
    static var demo: Bool { arguments.contains("-demo") }

    static func value(_ name: String) -> String? {
        guard let index = arguments.firstIndex(of: name), arguments.count > index + 1 else { return nil }
        return arguments[index + 1]
    }

    /// Which screen to open first: signin, keys, cap, limits, home, workspace, workspaceChat,
    /// workspacePlan, workspaceCanvas, settings, colour.
    static var screen: String? { value("-screen") }

    /// "light" or "dark". Forces the appearance for a screenshot.
    static var forcedScheme: ColorScheme? {
        switch value("-appearance") {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
}
