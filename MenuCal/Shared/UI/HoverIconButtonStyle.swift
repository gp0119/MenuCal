//
//  HoverIconButtonStyle.swift
//  MenuCal
//

import SwiftUI

struct HoverIconButtonStyle: ButtonStyle {
    var size: CGFloat = 28
    var iconSize: CGFloat = 13
    var usesGlass: Bool = true

    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        let label = configuration.label
            .font(.system(size: iconSize, weight: .medium))
            .frame(width: size, height: size)

        if usesGlass, #available(macOS 26, *) {
            label
                .contentShape(Circle())
                .glassEffect(.regular.interactive(), in: .circle)
        } else {
            label
                .foregroundStyle(isHovered ? .primary : .secondary)
                .background(
                    Circle()
                        .fill(
                            configuration.isPressed
                                ? Color.primary.opacity(0.13)
                                : (isHovered ? Color.primary.opacity(0.09) : Color.primary.opacity(0.05))
                        )
                )
                .overlay {
                    Circle()
                        .strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.75)
                }
                .contentShape(Circle())
                .onHover { isHovered = $0 }
        }
    }
}
