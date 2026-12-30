import SwiftUI
import UIKit

/// Thin UIViewRepresentable delivering raw zero-latency touch down/up events for the speedcubing timer.
struct TimerTouchView: UIViewRepresentable {
    var onTouchDown: () -> Void
    var onTouchUp: () -> Void
    var onTouchCancelled: () -> Void

    func makeUIView(context: Context) -> TouchSurfaceUIView {
        let view = TouchSurfaceUIView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = false
        view.onTouchDown = onTouchDown
        view.onTouchUp = onTouchUp
        view.onTouchCancelled = onTouchCancelled
        return view
    }

    func updateUIView(_ uiView: TouchSurfaceUIView, context: Context) {
        uiView.onTouchDown = onTouchDown
        uiView.onTouchUp = onTouchUp
        uiView.onTouchCancelled = onTouchCancelled
    }

    final class TouchSurfaceUIView: UIView {
        var onTouchDown: (() -> Void)?
        var onTouchUp: (() -> Void)?
        var onTouchCancelled: (() -> Void)?

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            super.touchesBegan(touches, with: event)
            onTouchDown?()
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            super.touchesEnded(touches, with: event)
            onTouchUp?()
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            super.touchesCancelled(touches, with: event)
            onTouchCancelled?()
        }
    }
}
