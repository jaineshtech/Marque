import SwiftUI

/// Classic modern type: a single grotesque, tight display, tracked labels.
enum MarqueFont {
    static func display(_ size: CGFloat) -> Font {
        .system(size: size, weight: .medium, design: .default)
    }

    static func heading(_ size: CGFloat) -> Font {
        .system(size: size, weight: .semibold, design: .default)
    }

    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static func label(_ size: CGFloat = 11) -> Font {
        .system(size: size, weight: .medium, design: .default)
    }

    static let hero = display(48)
    static let title = display(32)
    static let titleSmall = display(22)
    static let bodyLarge = body(17, weight: .regular)
    static let bodyMedium = body(15, weight: .regular)
    static let bodySemibold = body(15, weight: .medium)
    static let caption = body(13, weight: .regular)
    static let micro = label(11)
}
