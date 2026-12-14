//
//  DesignSystem.swift
//  Tempus
//
//  Shared design tokens: colours, type, spacing, shapes and number formatting.
//  Colours live in Assets.xcassets with light, dark and increased-contrast variants:
//  - AccentColor (`.accent` / `Color.accentColor`): brand orange. Deepened in light mode
//    (#BF530A, 4.7:1 on white) so text and glyphs stay legible; #FF8F3D in dark mode.
//  - Positive (`.positive`): goal met, upward deltas
//  - Recovery (`.recovery`): deload weeks
//  Use `.red` / `role: .destructive` for destructive actions and `.secondary` for everything else.
//

import SwiftUI
import UIKit

// MARK: - Spacing

enum Spacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 28
}

// MARK: - Corner radii

enum Radius {
    /// Top-level cards
    static let card: CGFloat = 22
    /// Tiles and fields inside a card
    static let inner: CGFloat = 14
    /// Small chips and tags (use Capsule where the content is a single line)
    static let small: CGFloat = 10
}

// MARK: - Surfaces

extension Color {
    /// Screen background. Black in dark mode, light grey in light mode.
    static let appBackground = Color(uiColor: .systemGroupedBackground)
    /// Card surface on top of `appBackground`
    static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
    /// Tiles, fields and chips nested inside a card
    static let insetBackground = Color(uiColor: .tertiarySystemGroupedBackground)
}

/// Solid content card. Glass is reserved for floating controls (bars, buttons),
/// so content sits on opaque surfaces.
struct TempusCardModifier: ViewModifier {
    var padding: CGFloat = Spacing.md
    var radius: CGFloat = Radius.card
    var background: Color = .cardBackground

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .padding(padding)
            .background(background, in: shape)
            .overlay {
                // A hairline edge separates cards from the black background in dark mode
                if colorScheme == .dark {
                    shape.strokeBorder(.white.opacity(0.06), lineWidth: 1)
                }
            }
    }
}

extension View {
    /// Wraps the view in a solid card surface
    func tempusCard(padding: CGFloat = Spacing.md, radius: CGFloat = Radius.card) -> some View {
        modifier(TempusCardModifier(padding: padding, radius: radius))
    }

    /// Wraps the view in a nested tile, for use inside a card
    func tempusTile(padding: CGFloat = Spacing.sm, radius: CGFloat = Radius.inner) -> some View {
        modifier(TempusCardModifier(padding: padding, radius: radius, background: .insetBackground))
    }
}

// MARK: - Typography

extension Font {
    /// Rounded, fixed-width numerals for stats so values don't shift as they change.
    /// Scales with Dynamic Type. The weight is applied with `.weight()` because widgets
    /// ignore the `weight:` argument of `.system(_:design:weight:)`.
    static func metric(_ style: Font.TextStyle = .title2, weight: Font.Weight = .bold) -> Font {
        .system(style, design: .rounded).weight(weight).monospacedDigit()
    }
}

// MARK: - Number formatting

enum TempusFormat {
    private static let weightFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    /// A logged weight without trailing zeros: 75 → "75", 67.5 → "67.5", 1.25 → "1.25"
    static func weight(_ kg: Double) -> String {
        weightFormatter.string(from: NSNumber(value: kg)) ?? "\(kg)"
    }

    /// Volume in compact form: 950 → "950", 16_100 → "16.1k"
    static func volume(_ kg: Double) -> String {
        let value = Int(kg.rounded())
        if abs(value) >= 1000 {
            return String(format: "%.1fk", Double(value) / 1000)
        }
        return "\(value)"
    }

    /// Signed compact volume change: "+1.6k", "-250"
    static func volumeChange(_ kg: Double) -> String {
        let sign = kg >= 0 ? "+" : "-"
        return sign + volume(abs(kg))
    }
}
