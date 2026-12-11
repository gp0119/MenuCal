import AppKit
import SwiftUI

extension View {
    func overlayScrollerStyle() -> some View {
        background(OverlayScrollerStyleAccessor())
    }
}

private struct OverlayScrollerStyleAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        OverlayScrollerStyleView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        (nsView as? OverlayScrollerStyleView)?.configureEnclosingScrollViewIfNeeded()
    }
}

private final class OverlayScrollerStyleView: NSView {
    private weak var configuredScrollView: NSScrollView?
    private var isConfigurationScheduled = false

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        configureEnclosingScrollViewIfNeeded()
    }

    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        configureEnclosingScrollViewIfNeeded()
    }

    func configureEnclosingScrollViewIfNeeded() {
        if let scrollView = enclosingScrollView, scrollView === configuredScrollView {
            return
        }
        guard !isConfigurationScheduled else { return }
        isConfigurationScheduled = true

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.isConfigurationScheduled = false
            guard let scrollView = self.enclosingScrollView else { return }
            guard scrollView !== self.configuredScrollView else { return }

            scrollView.scrollerStyle = .overlay
            scrollView.scrollerKnobStyle = .default
            scrollView.autohidesScrollers = true
            scrollView.hasVerticalScroller = true
            scrollView.hasHorizontalScroller = false
            scrollView.scrollerInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
            if let existingScroller = scrollView.verticalScroller, !(existingScroller is CalendarOverlayScroller) {
                let scroller = CalendarOverlayScroller(frame: existingScroller.frame)
                scroller.controlSize = .small
                scrollView.verticalScroller = scroller
            }
            self.configuredScrollView = scrollView
        }
    }
}

private final class CalendarOverlayScroller: NSScroller {
    override class var isCompatibleWithOverlayScrollers: Bool { true }

    override func drawKnobSlot(in slotRect: NSRect, highlight flag: Bool) {}
}
