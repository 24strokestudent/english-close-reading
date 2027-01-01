import SwiftUI

enum Palette {
    static let primary = Color(red: 0x1D / 255, green: 0x4E / 255, blue: 0x40 / 255)
    static let onPrimary = Color.white
    static let primaryContainer = Color(red: 0xDC / 255, green: 0xE9 / 255, blue: 0xE1 / 255)
    static let onPrimaryContainer = Color(red: 0x14 / 255, green: 0x3A / 255, blue: 0x2F / 255)
    static let background = Color(red: 0xFB / 255, green: 0xF8 / 255, blue: 0xF3 / 255)
    static let onSurface = Color(red: 0x1E / 255, green: 0x1B / 255, blue: 0x18 / 255)
    static let onSurfaceVariant = Color(red: 0x5F / 255, green: 0x59 / 255, blue: 0x50 / 255)
    static let card = Color.white
    static let surfaceContainer = Color(red: 0xF3 / 255, green: 0xEF / 255, blue: 0xE7 / 255)
    static let outline = Color(red: 0x8C / 255, green: 0x84 / 255, blue: 0x78 / 255)
    static let divider = Color(red: 0xE8 / 255, green: 0xE2 / 255, blue: 0xD7 / 255)
    static let inkTranslation = Color(red: 0x4A / 255, green: 0x45 / 255, blue: 0x3E / 255)
    static let inkFaint = Color(red: 0x7A / 255, green: 0x73 / 255, blue: 0x6A / 255)
    static let savedWord = Color(red: 0xFB / 255, green: 0xE3 / 255, blue: 0xB3 / 255)
    static let noteAccent = Color(red: 0xB9 / 255, green: 0xCD / 255, blue: 0xBF / 255)
    static let errorContainer = Color(red: 0xFC / 255, green: 0xEC / 255, blue: 0xE8 / 255)
    static let onErrorContainer = Color(red: 0x7E / 255, green: 0x27 / 255, blue: 0x15 / 255)
    static let mockContainer = Color(red: 0xFE / 255, green: 0xF3 / 255, blue: 0xDC / 255)
    static let onMockContainer = Color(red: 0x6B / 255, green: 0x3E / 255, blue: 0x06 / 255)
}

enum Typeface {
    static let english = Font.system(.body, design: .serif)
    static let title = Font.system(size: 22, weight: .medium)
}
