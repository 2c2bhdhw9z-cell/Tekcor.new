import Foundation

/// A colour as plain numbers (0...1), so the accent maths can be tested anywhere.
public struct RGB: Codable, Equatable, Hashable, Sendable {
    public var r: Double
    public var g: Double
    public var b: Double

    public init(r: Double, g: Double, b: Double) {
        self.r = min(max(r, 0), 1)
        self.g = min(max(g, 0), 1)
        self.b = min(max(b, 0), 1)
    }

    /// "#FF4F8B" or "FF4F8B". Returns nil for anything else.
    public init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(r: Double((v >> 16) & 0xFF) / 255, g: Double((v >> 8) & 0xFF) / 255, b: Double(v & 0xFF) / 255)
    }

    public var hex: String {
        func c(_ x: Double) -> Int { Int((x * 255).rounded()) }
        return String(format: "#%02X%02X%02X", c(r), c(g), c(b))
    }

    public static let white = RGB(r: 1, g: 1, b: 1)
    public static let black = RGB(r: 0, g: 0, b: 0)

    /// WCAG relative luminance.
    public var luminance: Double {
        func lin(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
    }

    public func contrast(with other: RGB) -> Double {
        let a = luminance, b = other.luminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// Straight mix: amount 0 = self, 1 = other.
    public func mixed(with other: RGB, amount: Double) -> RGB {
        let t = min(max(amount, 0), 1)
        return RGB(r: r + (other.r - r) * t, g: g + (other.g - g) * t, b: b + (other.b - b) * t)
    }
}

public enum Accent {
    /// About 8 ready-made circles, like the clean picker in the plan (Part 2).
    /// The first is a FreeMilk-style pink, so the default feels familiar.
    public static let presets: [(name: String, color: RGB)] = [
        ("Pink", RGB(hex: "#FF5C93")!),
        ("Coral", RGB(hex: "#FF7A59")!),
        ("Amber", RGB(hex: "#F5B12E")!),
        ("Lime", RGB(hex: "#7BC950")!),
        ("Teal", RGB(hex: "#21B8A6")!),
        ("Sky", RGB(hex: "#3D9BFF")!),
        ("Violet", RGB(hex: "#8C6CFF")!),
        ("Graphite", RGB(hex: "#8E8E93")!),
    ]

    public static let defaultAccent = presets[0].color

    /// Text on top of the accent: black or white, whichever passes WCAG AA (4.5:1);
    /// if neither passes, whichever is higher.
    public static func textColor(on bg: RGB) -> RGB {
        let w = bg.contrast(with: .white), k = bg.contrast(with: .black)
        if w >= 4.5 && w >= k { return .white }
        if k >= 4.5 { return .black }
        return w >= k ? .white : .black
    }

    /// The softer shade used to tint the current roadmap card and the play button.
    /// Mixed toward the surface it sits on, so it works on the always-dark board.
    public static func muted(_ accent: RGB, on surface: RGB = RGB(hex: "#1C1C1E")!) -> RGB {
        accent.mixed(with: surface, amount: 0.62)
    }

    /// The accent as text on a page: nudged darker (on light pages) or lighter (on dark pages)
    /// until it reaches at least 4.5:1, so links like "Read more" stay readable.
    public static func readable(_ accent: RGB, on page: RGB, minimum: Double = 4.5) -> RGB {
        let toward: RGB = page.luminance > 0.5 ? .black : .white
        var c = accent
        var t = 0.0
        while c.contrast(with: page) < minimum && t < 1 {
            t += 0.05
            c = accent.mixed(with: toward, amount: t)
        }
        return c
    }
}
