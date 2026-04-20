//
//  iOSComponents.swift
//  strikethru-ios
//
//  iOS mirror of the shared checkbox + strike-through primitives from the Mac app.
//

import SwiftUI

struct iOSTaskCheckbox: View {
    var isCompleted: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .strokeBorder(Color.stInkFaint, lineWidth: 1)
                    .frame(width: 16, height: 16)
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Color.stInk)
                    .frame(width: 16, height: 16)
                    .scaleEffect(isCompleted ? 1 : 0.1)
                    .opacity(isCompleted ? 1 : 0)
            }
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: isCompleted)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Renders a `Text` with an animated strike-through line that sweeps in from the leading edge.
/// Apply to any title view that toggles between "active" and "done" states.
struct StrikethroughOverlay: ViewModifier {
    let isStruck: Bool

    func body(content: Content) -> some View {
        content
            .overlay(
                Rectangle()
                    .fill(Color.stInkFaint)
                    .frame(height: 1)
                    .scaleEffect(x: isStruck ? 1 : 0, y: 1, anchor: .leading)
            )
            .animation(.easeOut(duration: 0.38), value: isStruck)
    }
}

extension View {
    func strikeSweep(_ isStruck: Bool) -> some View {
        modifier(StrikethroughOverlay(isStruck: isStruck))
    }
}
