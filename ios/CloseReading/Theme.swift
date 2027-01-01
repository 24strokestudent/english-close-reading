import SwiftUI

enum Palette {
    static let primary = Color(red: 0x3B / 255, green: 0x7B / 255, blue: 0xF6 / 255)
    static let primaryBright = Color(red: 0x4A / 255, green: 0x86 / 255, blue: 0xF7 / 255)
    static let primaryDeep = Color(red: 0x2F / 255, green: 0x6A / 255, blue: 0xE0 / 255)
    static let onPrimary = Color.white
    static let primaryContainer = Color(red: 0xDC / 255, green: 0xE8 / 255, blue: 0xFF / 255)
    static let onPrimaryContainer = Color(red: 0x1A / 255, green: 0x3F / 255, blue: 0x9A / 255)
    static let background = Color(red: 0xF7 / 255, green: 0xF9 / 255, blue: 0xFC / 255)
    static let onSurface = Color(red: 0x1A / 255, green: 0x21 / 255, blue: 0x38 / 255)
    static let onSurfaceVariant = Color(red: 0x6B / 255, green: 0x72 / 255, blue: 0x80 / 255)
    static let card = Color.white
    static let surfaceContainer = Color(red: 0xF5 / 255, green: 0xF8 / 255, blue: 0xFF / 255)
    static let outline = Color(red: 0xC5 / 255, green: 0xCE / 255, blue: 0xDD / 255)
    static let divider = Color(red: 0xE6 / 255, green: 0xEC / 255, blue: 0xF5 / 255)
    static let inkTranslation = Color(red: 0x3F / 255, green: 0x47 / 255, blue: 0x58 / 255)
    static let inkFaint = Color(red: 0x8B / 255, green: 0x93 / 255, blue: 0xA3 / 255)
    static let savedWord = Color(red: 0xDC / 255, green: 0xE8 / 255, blue: 0xFF / 255)
    static let noteAccent = Color(red: 0x7E / 255, green: 0xC6 / 255, blue: 0x9B / 255)
    static let accentYellow = Color(red: 0xF6 / 255, green: 0xCD / 255, blue: 0x58 / 255)
    static let errorContainer = Color(red: 0xFC / 255, green: 0xEC / 255, blue: 0xE8 / 255)
    static let onErrorContainer = Color(red: 0x7E / 255, green: 0x27 / 255, blue: 0x15 / 255)
    static let mockContainer = Color(red: 0xFF / 255, green: 0xF4 / 255, blue: 0xD6 / 255)
    static let onMockContainer = Color(red: 0x7A / 255, green: 0x5A / 255, blue: 0x10 / 255)
}

enum Typeface {
    static let english = Font.system(.body, design: .default)
    static let title = Font.system(size: 22, weight: .semibold)
}
