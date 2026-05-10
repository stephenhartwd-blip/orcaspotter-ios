import SwiftUI

/// Small helpers to make views look good on both iPhone and iPad.
/// - On iPad (regular horizontal size class), we keep "form-ish" content from stretching too wide.
/// - On iPhone, this does nothing.
struct AdaptiveMaxWidthModifier: ViewModifier {
    @Environment(\.horizontalSizeClass) private var hSizeClass
    let maxWidth: CGFloat

    func body(content: Content) -> some View {
        if hSizeClass == .regular {
            content
                .frame(maxWidth: maxWidth, alignment: .center)
                .frame(maxWidth: .infinity, alignment: .center)
        } else {
            content
        }
    }
}

extension View {
    /// Centers content and caps width on iPad while keeping iPhone layouts unchanged.
    func adaptiveMaxWidth(_ maxWidth: CGFloat = 560) -> some View {
        modifier(AdaptiveMaxWidthModifier(maxWidth: maxWidth))
    }
}
