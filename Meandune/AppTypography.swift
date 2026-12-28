import SwiftUI
import UIKit

// Roobert is looked up only when the device already provides it. No font file
// or license is invented or bundled by this project. The system font remains a
// safe fallback on devices without that family.
enum AppTypography {
    static let floatingWindowTitleFamily = "Chalkboard SE"

    static func floatingWindowTitleFont(
        size: CGFloat = 16,
        emphasized: Bool = false
    ) -> Font {
        // Chalkboard SE is a system font on iPadOS; it is not bundled with the
        // app. Try its usual PostScript names first, then resolve the family
        // through UIKit so a differently named bold face is still honored.
        let candidates = emphasized
            ? ["ChalkboardSE-Bold", "ChalkboardSE-Regular", floatingWindowTitleFamily]
            : ["ChalkboardSE-Regular", floatingWindowTitleFamily]
        for name in candidates {
            if let uiFont = UIFont(name: name, size: size) {
                return Font(uiFont)
            }
        }
        if UIFont.familyNames.contains(floatingWindowTitleFamily) {
            let descriptor = UIFontDescriptor(
                fontAttributes: [.family: floatingWindowTitleFamily]
            )
            if emphasized, let boldDescriptor = descriptor.withSymbolicTraits(.traitBold) {
                return Font(UIFont(descriptor: boldDescriptor, size: size))
            }
            return Font(UIFont(descriptor: descriptor, size: size))
        }
        return .system(size: size, weight: emphasized ? .semibold : .regular)
    }

    static func font(size: CGFloat = 16, emphasized: Bool = false) -> Font {
        let candidates = emphasized
            ? ["Roobert-SemiBold", "Roobert-Bold", "Roobert"]
            : ["Roobert-Regular", "Roobert"]
        for name in candidates {
            if let uiFont = UIFont(name: name, size: size) {
                return Font(uiFont)
            }
        }
        return .system(size: size, weight: emphasized ? .semibold : .regular)
    }
}
