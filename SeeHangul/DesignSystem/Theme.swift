//
//  Theme.swift
//  SeeHangul
//
//  Organic design system tokens. Source of truth:
//  Design/handoff/styles.css
//

import SwiftUI
import UIKit

// MARK: - Color

/// Xcode generates a `Color` symbol per colorset (`.bg`, `.accent`, `.accent200`, …).
/// These aliases give the two-voice tokens names that read at the call site.
extension Color {
    /// `text` — body, headings, and the dark screen ground.
    static let ink = Color.text
    /// `accent` — the primary warm voice.
    static let brand = Color.accent

    /// `accent-2` — the sage second voice.
    static let sage = Color.accent2
    static let sage300 = Color.accent2300
    static let sage400 = Color.accent2400
    static let sage700 = Color.accent2700
    static let sage800 = Color.accent2800
}

// `danger` / `danger700` — form validation only, the other two families have
// no red — need no alias here: their colorset names already read at the call
// site.

// MARK: - Typography

enum AppFont {
    /// Display / headings.
    static func display(_ size: CGFloat) -> Font {
        // The font's PostScript name is "LilitaOne", not "LilitaOne-Regular"
        // — it ships as a single weight, so it carries no style suffix.
        Font(cascading(base: "LilitaOne", size: size))
    }

    /// Korean strings, every size.
    static func hangul(_ size: CGFloat) -> Font {
        .custom("Jua-Regular", size: size)
    }

    /// UI / body.
    static func ui(_ size: CGFloat, _ weight: UIWeight = .regular) -> Font {
        Font(cascading(base: weight.postScriptName, size: size))
    }

    enum UIWeight {
        case regular, medium, semibold, bold

        var postScriptName: String {
            switch self {
            case .regular: "Figtree-Regular"
            case .medium: "Figtree-Medium"
            case .semibold: "Figtree-SemiBold"
            case .bold: "Figtree-Bold"
            }
        }
    }

    /// Neither Lilita One nor Figtree carries Hangul, so both fall back to Jua.
    /// That keeps a mixed string like "안녕, Mira" correct inside one `Text`.
    private static func cascading(base: String, size: CGFloat) -> UIFont {
        let fallback = UIFont(name: "Jua-Regular", size: size) ?? .systemFont(ofSize: size)
        let descriptor = UIFontDescriptor(name: base, size: size)
            .addingAttributes([.cascadeList: [fallback.fontDescriptor]])
        return UIFont(descriptor: descriptor, size: size)
    }
}

/// Bundled fonts are registered at launch, so no `UIAppFonts` entry is needed
/// in the generated Info.plist.
enum FontRegistry {
    static func registerBundledFonts() {
        guard let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) else { return }
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

// MARK: - Elevation

extension View {
    /// `0 8px 24px rgba(32,30,29,.07)` — cards on the ground.
    func cardShadow() -> some View {
        shadow(color: Color.ink.opacity(0.07), radius: 12, x: 0, y: 8)
    }

    /// `0 6px 18px rgba(143,78,35,.28)` — warm accent-tinted button shadow.
    func accentButtonShadow() -> some View {
        shadow(color: Color(red: 143 / 255, green: 78 / 255, blue: 35 / 255).opacity(0.28),
               radius: 9, x: 0, y: 6)
    }
}

// MARK: - Sticker case

/// A room's sticker carries the same two colours everywhere it is drawn — the
/// case on Profile, the badge on the avatar, the chip on the reward screen.
extension Word.Room {
    var stickerBackground: Color {
        switch self {
        case .kitchen: .brand
        case .desk: .sage
        case .home: .ink
        case .cafe: .accent200
        case .street: .accent2700
        case .bathroom: .accent300
        case .outdoors: .sage400
        }
    }

    var stickerForeground: Color {
        switch self {
        case .cafe, .bathroom: .accent700
        case .outdoors: .sage800
        default: .neutral100
        }
    }
}

// MARK: - Avatar

extension Avatar.Ground {
    var color: Color {
        switch self {
        case .sage: .sage300
        case .sand: .accent200
        case .cream: .neutral100
        case .moss: .accent2700
        case .ink: .ink
        }
    }
}

// MARK: - Room palette

/// The album row and the word-detail tag row colour a room the same way. Two
/// rooms carry the two brand voices; the rest stay quiet on `text` at 7%.
extension Word.Room {
    var tagBackground: Color {
        switch self {
        case .kitchen: Color.accent200
        case .desk: Color.sage300
        default: Color.ink.opacity(0.07)
        }
    }

    var tagForeground: Color {
        switch self {
        case .kitchen: Color.accent700
        case .desk: Color.sage700
        default: Color.ink.opacity(0.55)
        }
    }
}
