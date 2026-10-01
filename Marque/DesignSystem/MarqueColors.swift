import SwiftUI

enum MarqueColor {
    /// Cool paper ground
    static let background = Color(hex: 0xF4F3F0)
    /// Raised surface
    static let surface = Color(hex: 0xFFFFFF)
    /// Ink
    static let text = Color(hex: 0x121212)
    /// Secondary type
    static let textMuted = Color(hex: 0x6A6762)
    /// Primary actions
    static let accent = Color(hex: 0x121212)
    /// Single metal mark — index rules and uncertain states
    static let brass = Color(hex: 0x8C7355)
    /// Structural rules
    static let hairline = Color(hex: 0xE2E0DB)
    /// Camera shell
    static let cameraChrome = Color(hex: 0x0C0C0C)
    /// Viewfinder fill
    static let viewfinder = Color(hex: 0x0C0C0C)
    /// Light card on the camera
    static let cardLight = Color(hex: 0xFFFFFF)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
