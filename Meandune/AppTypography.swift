import SwiftUI
import UIKit

/// The app's single, explicitly selected typeface. Helvetica Neue is a system
/// font on iPadOS, so no font file or license has to be bundled. Both entry
/// points deliberately ignore the old `emphasized` flag: the requested style
/// is Normal everywhere, including floating-window titles.
enum AppTypography {
    static let family = "Helvetica Neue"
    private static let postScriptNames = [
        "HelveticaNeue",
        "HelveticaNeue-Regular",
        "Helvetica Neue"
    ]

    static func font(size: CGFloat = 16, emphasized: Bool = false) -> Font {
        _ = emphasized
        for name in postScriptNames {
            if let uiFont = UIFont(name: name, size: size) {
                return Font(uiFont)
            }
        }
        if UIFont.familyNames.contains(family) {
            let descriptor = UIFontDescriptor(fontAttributes: [.family: family])
            return Font(UIFont(descriptor: descriptor, size: size))
        }
        // This is only a last-resort fallback for a device without Helvetica
        // Neue; normal iPadOS installations resolve one of the names above.
        return .system(size: size, weight: .regular)
    }

    /// UIKit counterpart of `font(size:)` for UILabels → RedHint module etc.
    static func uiFont(size: CGFloat = 16) -> UIFont {
        for name in postScriptNames {
            if let uiFont = UIFont(name: name, size: size) {
                return uiFont
            }
        }
        if UIFont.familyNames.contains(family) {
            let descriptor = UIFontDescriptor(fontAttributes: [.family: family])
            return UIFont(descriptor: descriptor, size: size)
        }
        return UIFont.systemFont(ofSize: size)
    }

    static func floatingWindowTitleFont(
        size: CGFloat = 18,
        emphasized: Bool = false
    ) -> Font {
        font(size: size, emphasized: false)
    }
}
