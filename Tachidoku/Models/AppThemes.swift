//
//  AppThemes.swift
//  Tachidoku
//
//  The app themes Mihon ships, converted from its Material colour schemes, plus
//  the palette each one gives the app's SwiftUI views.
//

import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

struct AppThemePalette: Hashable {
    let theme: MihonTheme
    let isDark: Bool
    let primary: Color
    let onPrimary: Color
    let secondary: Color
    let tertiary: Color
    let background: Color
    let surface: Color
    let surfaceContainer: Color
    let surfaceVariant: Color
    let onBackground: Color
    let onSurfaceVariant: Color
    let outline: Color
    let error: Color

    /// A dark palette with the backgrounds Mihon's pure black mode uses.
    var pureBlack: AppThemePalette {
        guard isDark else { return self }
        return AppThemePalette(
            theme: theme,
            isDark: true,
            primary: primary,
            onPrimary: onPrimary,
            secondary: secondary,
            tertiary: tertiary,
            background: Color(hex: 0x000000),
            surface: Color(hex: 0x000000),
            surfaceContainer: Color(hex: 0x0B0B0B),
            surfaceVariant: Color(hex: 0x111111),
            onBackground: onBackground,
            onSurfaceVariant: onSurfaceVariant,
            outline: outline,
            error: error
        )
    }
}

enum MihonTheme: String, Codable, CaseIterable, Identifiable {
    case defaultTheme = "default"
    case dynamic
    case catppuccin
    case greenApple
    case lavender
    case midnightDusk
    case nord
    case strawberryDaiquiri
    case tako
    case tealTurquoise
    case tidalWave
    case yinYang
    case yotsuba
    case tokyoNight
    case monochrome

    var id: String { rawValue }

    var title: String {
        switch self {
        case .defaultTheme: return "Default"
        case .dynamic: return "Dynamic"
        case .catppuccin: return "Catppuccin"
        case .greenApple: return "Green Apple"
        case .lavender: return "Lavender"
        case .midnightDusk: return "Midnight Dusk"
        case .nord: return "Nord"
        case .strawberryDaiquiri: return "Strawberry Daiquiri"
        case .tako: return "Tako"
        case .tealTurquoise: return "Teal & Turquoise"
        case .tidalWave: return "Tidal Wave"
        case .yinYang: return "Yin & Yang"
        case .yotsuba: return "Yotsuba"
        case .tokyoNight: return "Tokyo Night"
        case .monochrome: return "Monochrome"
        }
    }

    func palette(dark: Bool) -> AppThemePalette {
        func make(
            _ primary: UInt32,
            _ onPrimary: UInt32,
            _ secondary: UInt32,
            _ tertiary: UInt32,
            _ background: UInt32,
            _ surface: UInt32,
            _ surfaceContainer: UInt32,
            _ surfaceVariant: UInt32,
            _ onBackground: UInt32,
            _ onSurfaceVariant: UInt32,
            _ outline: UInt32,
            _ error: UInt32
        ) -> AppThemePalette {
            AppThemePalette(
                theme: self,
                isDark: dark,
                primary: Color(hex: primary),
                onPrimary: Color(hex: onPrimary),
                secondary: Color(hex: secondary),
                tertiary: Color(hex: tertiary),
                background: Color(hex: background),
                surface: Color(hex: surface),
                surfaceContainer: Color(hex: surfaceContainer),
                surfaceVariant: Color(hex: surfaceVariant),
                onBackground: Color(hex: onBackground),
                onSurfaceVariant: Color(hex: onSurfaceVariant),
                outline: Color(hex: outline),
                error: Color(hex: error)
            )
        }

        let fallbackError: UInt32 = dark ? 0xFFB4AB : 0xBA1A1A
        switch self {
        case .defaultTheme:
            return dark
                ? make(0xB0C6FF, 0x002D6E, 0xB0C6FF, 0x7ADC77, 0x1B1B1F, 0x1B1B1F, 0x211F26, 0x211F26,
                       0xE3E2E6, 0xC5C6D0, 0x8F9099, 0xFFB4AB)
                : make(0x0058CA, 0xFFFFFF, 0x0058CA, 0x006E1B, 0xFEFBFF, 0xFEFBFF, 0xF3EDF7, 0xF3EDF7,
                       0x1B1B1F, 0x44464F, 0x757780, 0xBA1A1A)
        case .dynamic:
            return dark
                ? make(0x0A84FF, 0xFFFFFF, 0x30B0C7, 0xBF5AF2, 0x000000, 0x1C1C1E, 0x1C1C1E, 0x2C2C2E,
                       0xFFFFFF, 0x98989F, 0x38383A, 0xFF453A)
                : make(0x007AFF, 0xFFFFFF, 0x32ADE6, 0xAF52DE, 0xF2F2F7, 0xFFFFFF, 0xFFFFFF, 0xE5E5EA,
                       0x000000, 0x6C6C70, 0xC7C7CC, 0xFF3B30)
        case .catppuccin:
            return dark
                ? make(0xCBA6F7, 0x11111B, 0xB4BEFE, 0xA6E3A1, 0x181825, 0x181825, 0x1E1E2E, 0x1E1E2E,
                       0xCDD6F4, 0xCDD6F4, 0xCBA6F7, 0xF38BA8)
                : make(0x8839EF, 0xDCE0E8, 0x7287FD, 0x40A02B, 0xE6E9EF, 0xE6E9EF, 0xEFF1F5, 0xEFF1F5,
                       0x4C4F69, 0x4C4F69, 0x8839EF, 0xD20F39)
        case .greenApple:
            return dark
                ? make(0x7ADB8F, 0x003917, 0x7ADB8F, 0xFFB3AC, 0x0F1510, 0x0F1510, 0x1C211C, 0x3F493F,
                       0xDFE4DB, 0xBECABC, 0x889487, 0xFFB4AB)
                : make(0x005927, 0xFFFFFF, 0x005927, 0x9D0012, 0xF6FBF2, 0xF6FBF2, 0xEAEFE6, 0xDAE6D7,
                       0x181D18, 0x3F493F, 0x6F7A6E, 0xBA1A1A)
        case .lavender:
            return dark
                ? make(0xA177FF, 0x3D0090, 0xA177FF, 0xCDBDFF, 0x111129, 0x111129, 0x1D193B, 0x3D2F6B,
                       0xE7E0EC, 0xCBC3D6, 0x958E9F, 0xFFB4AB)
                : make(0x6D41C8, 0xFFFFFF, 0x7B46AF, 0xEDE2FF, 0xEDE2FF, 0xEDE2FF, 0xE4D5F8, 0xE4D5F8,
                       0x1D1A22, 0x4A4453, 0x7B7485, 0xBA1A1A)
        case .midnightDusk:
            return dark
                ? make(0xF02475, 0xFFFFFF, 0xF02475, 0x55971C, 0x16151D, 0x16151D, 0x281624, 0x281624,
                       0xE5E1E5, 0xD6C1C4, 0x9F8C8F, fallbackError)
                : make(0xBB0054, 0xFFFFFF, 0xBB0054, 0x006638, 0xFFFBFF, 0xFFFBFF, 0xF9E6F1, 0xF9E6F1,
                       0x1C1B1F, 0x524346, 0x847376, fallbackError)
        case .nord:
            return dark
                ? make(0x88C0D0, 0x2E3440, 0x81A1C1, 0x5E81AC, 0x2E3440, 0x2E3440, 0x414C5C, 0x414C5C,
                       0xECEFF4, 0xECEFF4, 0x6D717B, 0xBF616A)
                : make(0x5E81AC, 0x000000, 0x81A1C1, 0x88C0D0, 0xECEFF4, 0xE5E9F0, 0xDAE0EA, 0xDAE0EA,
                       0x2E3440, 0x2E3440, 0x2E3440, 0xBF616A)
        case .strawberryDaiquiri:
            return dark
                ? make(0xFFB2B8, 0x67001D, 0xED4A65, 0xE8C08E, 0x201A1A, 0x201A1A, 0x322727, 0x322727,
                       0xF7DCDD, 0xE1BEC0, 0xA9898B, 0xFFB4AB)
                : make(0xA10833, 0xFFFFFF, 0xA10833, 0x5F441D, 0xFAFAFA, 0xFAFAFA, 0xF6EAED, 0xF6EAED,
                       0x261819, 0x594042, 0x8D7071, 0xBA1A1A)
        case .tako:
            return dark
                ? make(0xF3B375, 0x38294E, 0xF3B375, 0x66577E, 0x21212E, 0x21212E, 0x2A2A3C, 0x2A2A3C,
                       0xE3E0F2, 0xCBC4CE, 0x958F99, fallbackError)
                : make(0x66577E, 0xF3B375, 0x66577E, 0xF3B375, 0xF7F5FF, 0xF7F5FF, 0xE8E0EB, 0xE8E0EB,
                       0x1B1B22, 0x49454E, 0x7A757E, fallbackError)
        case .tealTurquoise:
            return dark
                ? make(0x40E0D0, 0x000000, 0x40E0D0, 0xBF1F2F, 0x202125, 0x202125, 0x233133, 0x233133,
                       0xDFDEDA, 0xDFDEDA, 0x899391, fallbackError)
                : make(0x008080, 0xFFFFFF, 0x008080, 0xFF7F7F, 0xFAFAFA, 0xFAFAFA, 0xEBF3F1, 0xEBF3F1,
                       0x050505, 0x050505, 0x6F7977, fallbackError)
        case .tidalWave:
            return dark
                ? make(0x5ED4FC, 0x003544, 0x5ED4FC, 0x92F7BC, 0x001C3B, 0x001C3B, 0x082B4B, 0x082B4B,
                       0xD5E3FF, 0xBFC8CC, 0x8A9296, fallbackError)
                : make(0x006780, 0xFFFFFF, 0x006780, 0x92F7BC, 0xFDFBFF, 0xFDFBFF, 0xE8EFF5, 0xE8EFF5,
                       0x001C3B, 0x40484C, 0x70787C, fallbackError)
        case .yinYang:
            return dark
                ? make(0xFFFFFF, 0x5A5A5A, 0xFFFFFF, 0x000000, 0x1E1E1E, 0x1E1E1E, 0x313131, 0x313131,
                       0xE6E6E6, 0xD1D1D1, 0x999999, fallbackError)
                : make(0x000000, 0xFFFFFF, 0x000000, 0xFFFFFF, 0xFDFDFD, 0xFDFDFD, 0xE8E8E8, 0xE8E8E8,
                       0x222222, 0x515151, 0x838383, fallbackError)
        case .yotsuba:
            return dark
                ? make(0xFFB59D, 0x5F1600, 0xFFB59D, 0xD7C68D, 0x211A18, 0x211A18, 0x332723, 0x332723,
                       0xEDE0DD, 0xD8C2BC, 0xA08C87, fallbackError)
                : make(0xAE3200, 0xFFFFFF, 0xAE3200, 0x6B5E2F, 0xFCFCFC, 0xFCFCFC, 0xF6EBE7, 0xF6EBE7,
                       0x211A18, 0x53433F, 0x85736E, fallbackError)
        case .tokyoNight:
            return dark
                ? make(0x82AAFF, 0x1B1D2B, 0x86E1FC, 0xC099FF, 0x222436, 0x222436, 0x2D304B, 0x444A73,
                       0xC8D3F5, 0x828BB8, 0x828BB8, 0xFF757F)
                : make(0x2E7DE9, 0xFFFFFF, 0x007197, 0x9854F1, 0xE1E2E7, 0xE1E2E7, 0xC1C9DF, 0xC4C8DA,
                       0x3760BF, 0x6172B0, 0x68709A, 0xF52A65)
        case .monochrome:
            return dark
                ? make(0xFFFFFF, 0x000000, 0xFFFFFF, 0x777777, 0x000000, 0x000000, 0x000000, 0x000000,
                       0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF)
                : make(0x000000, 0xFFFFFF, 0x000000, 0x888888, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF,
                       0x000000, 0x000000, 0x000000, 0x000000)
        }
    }
}

private struct AppThemeKey: EnvironmentKey {
    static let defaultValue = MihonTheme.defaultTheme.palette(dark: true)
}

extension EnvironmentValues {
    var appTheme: AppThemePalette {
        get { self[AppThemeKey.self] }
        set { self[AppThemeKey.self] = newValue }
    }
}

extension View {
    /// Gives a screen the current theme's background and lets its lists and forms
    /// show it through instead of the system background.
    func themedScreenBackground() -> some View {
        modifier(ThemedScreenBackground())
    }
}

private struct ThemedScreenBackground: ViewModifier {
    @Environment(\.appTheme) private var theme

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
    }
}

extension View {
    /// Gives list and form rows the theme's card colour, in place of the system grey.
    func themedListRow() -> some View {
        modifier(ThemedListRow())
    }
}

private struct ThemedListRow: ViewModifier {
    @Environment(\.appTheme) private var theme

    func body(content: Content) -> some View {
        content.listRowBackground(theme.surfaceContainer)
    }
}

/// Keeps UIKit's bars and windows in step with the palette, so navigation bars,
/// tab bars and sheet backdrops match the SwiftUI views.
enum ThemeChrome {
    static func apply(_ palette: AppThemePalette) {
        let primary = UIColor(palette.primary)
        let secondaryText = UIColor(palette.onSurfaceVariant)

        // Leave the bars' native translucent material in place; only their tint follows the theme.
        UINavigationBar.appearance().tintColor = primary
        UITabBar.appearance().tintColor = primary
        UITabBar.appearance().unselectedItemTintColor = secondaryText

        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.tintColor = primary
                if let root = window.rootViewController {
                    var visited = Set<ObjectIdentifier>()
                    update(root, primary: primary, secondaryText: secondaryText, visited: &visited)
                }
            }
        }
    }

    /// Updates bars that already exist, not only the appearance proxies, so a theme
    /// change shows at once instead of waiting for those bars to be recreated.
    private static func update(
        _ controller: UIViewController,
        primary: UIColor,
        secondaryText: UIColor,
        visited: inout Set<ObjectIdentifier>
    ) {
        guard visited.insert(ObjectIdentifier(controller)).inserted else { return }
        if let nav = controller as? UINavigationController {
            nav.navigationBar.tintColor = primary
        }
        if let tab = controller as? UITabBarController {
            tab.tabBar.tintColor = primary
            tab.tabBar.unselectedItemTintColor = secondaryText
        }
        for child in controller.children {
            update(child, primary: primary, secondaryText: secondaryText, visited: &visited)
        }
        if let presented = controller.presentedViewController {
            update(presented, primary: primary, secondaryText: secondaryText, visited: &visited)
        }
    }
}
