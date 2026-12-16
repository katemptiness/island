import AppKit
import SwiftUI
import Combine

/// Owns the panel and the shared `IslandModel`.
///
/// The panel is kept at the *expanded* size and transparent; opening/closing is a
/// pure SwiftUI spring on the inner shape (see `IslandRootView`), not a window
/// resize. While collapsed the panel ignores mouse events so clicks pass through
/// to the menu bar / desktop; it grabs them again when expanded.
///
/// Hover is detected by watching the *global* mouse position against two fixed
/// zones — a small "open" zone on the notch and the large "stay-open" zone.
/// Because the open zone is entirely inside the stay-open zone, the two states
/// can't oscillate. Pinning prevents collapse but still lets the light track.
final class NotchController {
    private var panel: NotchPanel?
    private var dropCatcher: NotchDropCatcher?
    private var geometry: NotchGeometry?
    private let model = IslandModel()
    private let glint = EdgeGlint()
    private var tabSwipe = TabSwipeGesture()

    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var clickMonitor: Any?
    private var cancellables = Set<AnyCancellable>()

    func show() {
        guard let geo = NotchGeometry.current() else {
            elog("could not find a screen — island not shown")
            return
        }
        geometry = geo
        model.collapsedSize = geo.collapsedSize
        model.expandedSize = geo.expandedSize

        elog("screen '\(geo.screen.localizedName)'")
        elog("window=\(geo.windowFrame) trigger=\(geo.hoverTriggerRect)")

        let panel = NotchPanel(contentRect: geo.windowFrame)
        panel.acceptsMouseMovedEvents = true

        let container = NSView()
        let host = NSHostingView(rootView: IslandRootView(model: model, glint: glint))
        host.autoresizingMask = [.width, .height]
        container.addSubview(host)
        panel.contentView = container
        host.frame = container.bounds

        self.panel = panel
        panel.onScroll = { [weak self] event in self?.handleScroll(event) ?? false }

        panel.setFrame(geo.windowFrame, display: true)
        panel.ignoresMouseEvents = true // collapsed: let clicks through
        panel.orderFrontRegardless()

        // Catch files dragged to the notch and open the shelf for them. Kept to
        // the notch gap so it never swallows menu-bar clicks; ordered after the
        // panel so it's in front for that small strip.
        let catcher = NotchDropCatcher(frame: geo.hoverTriggerRect)
        catcher.onEnter = { [weak self] in self?.openForDrop() }
        catcher.onDrop = { [weak self] urls in self?.model.shelf.add(urls) }
        catcher.show()
        dropCatcher = catcher

        // Collapse out of the way when an item is dragged off the shelf.
        model.shelf.onDragOut = { [weak self] in self?.collapse() }

        startMouseMonitoring()
        observePin()
    }

    /// A file is being dragged to the notch: jump to the Files tab and open, so
    /// the island is a ready drop target regardless of which tab was last shown.
    private func openForDrop() {
        model.selectedTab = .files
        expand()
    }

    /// React to the pinned flag: when pinned (e.g. typing a city) make the panel
    /// key so the text field accepts input; when unpinned, re-check hover so the
    /// island can collapse if the pointer has already left.
    private func observePin() {
        model.$isPinned
            .removeDuplicates()
            .sink { [weak self] pinned in
                guard let self, let panel = self.panel else { return }
                if pinned {
                    panel.makeKeyAndOrderFront(nil)
                } else {
                    self.evaluateHover()
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Hover detection

    private func startMouseMonitoring() {
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
            self?.evaluateHover()
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            self?.evaluateHover()
            return event
        }
        // A click outside our panel while pinned cancels city editing. Global
        // monitors only fire for events delivered to *other* apps, so any hit
        // here is by definition outside the island.
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            // Only cancel city editing on an outside click; cancelling clears
            // `isEditing`, which unpins via IslandModel. The Files tab also pins
            // the island, but must survive the mouse-down that starts a drag in,
            // so we key off editing rather than `isPinned`.
            guard let self, self.model.weather.isEditing else { return }
            self.model.weather.cancelEditing()
        }
    }

    private func evaluateHover() {
        guard let geo = geometry else { return }
        let p = NSEvent.mouseLocation
        if model.isExpanded {
            // Use one hit test for the light and the panel, including over
            // child controls that can interrupt SwiftUI hover callbacks.
            let point = geo.expandedPoint(p, height: model.currentExpandedHeight)
            glint.track(point)
            // A shorter tab can move out from under the pointer mid-swipe.
            if point == nil, !model.isPinned, !tabSwipe.isTrackingHorizontal { collapse() }
        } else if geo.hoverTriggerRect.containsInclusive(p) {
            expand()
        }
    }

    // MARK: - Tab swipes

    private func handleScroll(_ event: NSEvent) -> Bool {
        guard model.isExpanded, let panel, let geo = geometry else { return false }
        let point = panel.convertPoint(toScreen: event.locationInWindow)
        let result = tabSwipe.handle(
            deltaX: event.scrollingDeltaX, deltaY: event.scrollingDeltaY,
            phase: event.phase, momentumPhase: event.momentumPhase,
            isPrecise: event.hasPreciseScrollingDeltas,
            isInverted: event.isDirectionInvertedFromDevice,
            canBegin: geo.expandedPoint(point, height: model.currentExpandedHeight) != nil
        )
        switch result {
        case .passThrough:
            return false
        case .consume:
            return true
        case .switchTab(let offset):
            if let next = model.selectedTab.adjacent(by: offset, in: AppSettings.shared.visibleTabs) {
                withAnimation(motion(Theme.Tide.selection)) { model.selectedTab = next }
            }
            return true
        }
    }

    // MARK: - State transitions

    private func motion(_ animation: Animation) -> Animation? {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? nil : animation
    }

    func expand() {
        guard !model.isExpanded else { return }
        glint.track(geometry?.expandedPoint(NSEvent.mouseLocation, height: model.currentExpandedHeight))
        panel?.ignoresMouseEvents = false
        withAnimation(motion(Theme.Tide.open)) { model.isExpanded = true }
    }

    func collapse() {
        guard model.isExpanded else { return }
        glint.track(nil)
        tabSwipe.reset()
        panel?.ignoresMouseEvents = true
        withAnimation(motion(Theme.Tide.close)) { model.isExpanded = false }
    }

    func reposition() {
        guard let geo = NotchGeometry.current() else { return }
        tabSwipe.reset()
        geometry = geo
        model.collapsedSize = geo.collapsedSize
        model.expandedSize = geo.expandedSize
        panel?.setFrame(geo.windowFrame, display: true)
        dropCatcher?.setFrame(geo.hoverTriggerRect)
    }
}
