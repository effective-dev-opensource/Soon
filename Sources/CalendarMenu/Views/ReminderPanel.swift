import SwiftUI

struct ReminderPlacement: Equatable {
    let center: CGFloat
    let top: CGFloat
    let width: CGFloat

    init(frame: CGRect, safeTop: CGFloat, menuHeight: CGFloat, left: CGRect?, right: CGRect?) {
        if let left, let right, left.maxX < right.minX {
            center = (left.maxX + right.minX) / 2
        } else {
            center = frame.midX
        }
        top = frame.maxY - max(safeTop, menuHeight)
        width = min(460, frame.width - 32)
    }
}

@MainActor
final class ReminderPanel {
    private let shade = makePanel()
    private let content = makePanel()
    private let joinPanel = makePanel()
    private let dismissPanel = makePanel()
    private var animation: Timer?
    private var progress: CGFloat = 0
    private var pointerMonitors: [Any] = []

    private static func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.ignoresMouseEvents = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        return panel
    }

    func show(_ event: CalendarEvent, onSelect: @escaping (Bool) -> Void) {
        let screen = NSScreen.screens.first { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            else { return false }
            return CGDisplayIsBuiltin(number.uint32Value) != 0
        } ?? NSScreen.main
        guard let screen else { return }
        let frame = screen.frame
        let place = ReminderPlacement(frame: frame, safeTop: screen.safeAreaInsets.top,
                                      menuHeight: NSStatusBar.system.thickness,
                                      left: screen.auxiliaryTopLeftArea, right: screen.auxiliaryTopRightArea)
        let view = ReminderView(event: event, width: place.width,
                                join: { onSelect(true) }, dismiss: { onSelect(false) })
        let host = NSHostingView(rootView: view)
        let size = host.fittingSize
        let rect = CGRect(x: place.center - size.width / 2, y: place.top - size.height,
                          width: size.width, height: size.height).integral
        let height = frame.maxY - rect.minY + 100
        let gradient = CAGradientLayer()
        gradient.colors = [0.0, 0.51, 0.78, 0.82].map { NSColor.black.withAlphaComponent($0).cgColor }
        gradient.locations = [0, 0.37, 0.67, 1]
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
        let backdrop = NSView()
        backdrop.layer = gradient
        backdrop.wantsLayer = true
        shade.contentView = backdrop
        shade.setFrame(CGRect(x: frame.minX, y: frame.maxY - height, width: frame.width, height: height),
                       display: true)
        shade.alphaValue = min(1, progress * 1.5)
        shade.orderFrontRegardless()
        content.setFrame(rect, display: false)
        content.contentView = host
        host.layoutSubtreeIfNeeded()
        content.alphaValue = progress
        content.orderFrontRegardless()
        animate(opening: true, completion: {})
    }

    func hide(completion: @escaping () -> Void) {
        animate(opening: false, completion: completion)
    }

    // Each button owns a separate window so even the gap passes clicks to the app underneath.
    private func showButtons(_ view: ReminderView) {
        let join = view.canJoin ? NSHostingView(rootView: view.joinButton) : nil
        let dismiss = NSHostingView(rootView: view.dismissButton)
        let width = (join.map { $0.fittingSize.width + ReminderView.gap } ?? 0) + dismiss.fittingSize.width
        let y = content.frame.minY + ReminderView.bottom
        var x = (content.frame.midX - width / 2).rounded()
        func place(_ button: NSView, in panel: NSPanel) {
            let size = button.fittingSize
            panel.contentView = button
            panel.setFrame(CGRect(origin: CGPoint(x: x, y: y), size: size), display: true)
            panel.orderFrontRegardless()
            x += size.width + ReminderView.gap
        }
        if let join { place(join, in: joinPanel) }
        place(dismiss, in: dismissPanel)

        // WindowServer routes even the transparent corners of a rectangular
        // hosting window to it. Only the visible capsule should handle input.
        joinPanel.acceptsMouseMovedEvents = true
        dismissPanel.acceptsMouseMovedEvents = true
        let local = NSEvent.addLocalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            self?.updateCorners()
            return event
        }
        let global = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            self?.updateCorners()
        }
        pointerMonitors = [local, global].compactMap { $0 }
        updateCorners()
    }

    private func updateCorners() {
        let pointer = NSEvent.mouseLocation
        for button in [joinPanel, dismissPanel] {
            let box = button.frame
            let radius = box.height / 2
            let x = min(max(pointer.x, box.minX + radius), box.maxX - radius)
            let inCorner = box.contains(pointer) && hypot(pointer.x - x, pointer.y - box.midY) > radius
            if button.ignoresMouseEvents != inCorner {
                button.ignoresMouseEvents = inCorner
            }
        }
    }

    private func animate(opening: Bool, completion: @escaping () -> Void) {
        animation?.invalidate()
        pointerMonitors.forEach(NSEvent.removeMonitor)
        pointerMonitors.removeAll()
        joinPanel.orderOut(nil)
        dismissPanel.orderOut(nil)
        guard let host = content.contentView as? NSHostingView<ReminderView> else {
            progress = 0
            content.orderOut(nil)
            shade.orderOut(nil)
            completion()
            return
        }
        var snapshot = host.rootView
        snapshot.includeButtons = true
        let renderer = ImageRenderer(content: snapshot)
        renderer.scale = content.backingScaleFactor
        let effect = GenieView(frame: host.bounds)
        effect.image = renderer.cgImage
        let motion = effect.image != nil && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if motion {
            // Show the warped snapshot alone while the live controls are in motion.
            content.contentView = effect
        } else {
            host.rootView = snapshot
        }
        let initial = progress
        let start = CACurrentMediaTime()
        let duration = motion ? (opening ? 0.66 : 0.44) : 0.18
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self else { timer.invalidate(); return }
                let fraction = min(1, (CACurrentMediaTime() - start) / duration)
                self.progress = initial + ((opening ? 1 : 0) - initial) * fraction
                self.shade.alphaValue = min(1, self.progress * 1.5)
                self.content.alphaValue = motion ? min(1, self.progress * 6) : self.progress
                effect.progress = self.progress
                if fraction >= 1 {
                    timer.invalidate()
                    self.animation = nil
                    if opening {
                        host.rootView.includeButtons = false
                        self.content.contentView = host
                        self.showButtons(host.rootView)
                    } else {
                        self.content.orderOut(nil)
                        self.shade.orderOut(nil)
                        self.content.contentView = nil
                    }
                    completion()
                }
            }
        }
        animation = timer
        timer.fire()
        RunLoop.main.add(timer, forMode: .common)
    }
}

// Warp a single snapshot in horizontal strips. The bottom opens first and
// the top stays pinched at the camera until the last part of the animation.
private final class GenieView: NSView {
    var image: CGImage?
    var progress: CGFloat = 0 { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        guard let image, let context = NSGraphicsContext.current?.cgContext else { return }
        context.clear(bounds)
        let rise = 1 - pow(1 - progress, 3.4) * (1 + 3.4 * progress)
        let height = bounds.height * rise
        guard height > 0 else { return }
        let step = 1 / (window?.backingScaleFactor ?? 1)
        let base = bounds.height - height
        context.setShouldAntialias(false)
        for offset in stride(from: CGFloat.zero, to: height, by: step) {
            let phase = min(1, max(0, (progress - 0.36 * offset / height) / 0.59))
            let width = bounds.width * (0.19 + 0.81 * phase * phase * (3 - 2 * phase))
            context.saveGState()
            context.clip(to: CGRect(x: 0, y: base + offset, width: bounds.width, height: step))
            context.draw(image, in: CGRect(x: bounds.midX - width / 2, y: base,
                                           width: width, height: bounds.height * (0.37 + 0.63 * rise)))
            context.restoreGState()
        }
    }
}
