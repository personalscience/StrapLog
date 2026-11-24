import SwiftUI

/// The rounded panel behind every metric tile: one radius and one fill, tinted when the tile
/// carries a colour of its own (an α1 band).
struct TileStyle: ViewModifier {
    static let cornerRadius: CGFloat = 14
    var tint: Color?

    func body(content: Content) -> some View {
        content.background(tint.map { AnyShapeStyle($0.opacity(0.18)) } ?? AnyShapeStyle(.quaternary.opacity(0.5)),
                           in: .rect(cornerRadius: Self.cornerRadius))
    }
}

extension View {
    func tileStyle(tint: Color? = nil) -> some View {
        modifier(TileStyle(tint: tint))
    }
}
