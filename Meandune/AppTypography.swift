import SwiftUI
import UIKit

// Roobert is looked up only when the device already provides it. No font file
// or license is invented or bundled by this project. The system font remains a
// safe fallback on devices without that family.
enum AppTypography {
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
