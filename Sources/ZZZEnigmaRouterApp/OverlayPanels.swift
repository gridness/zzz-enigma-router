import AppKit
import SwiftUI

enum ScreenGeometry {
    static func cgRectToAppKit(_ cgRect: CGRect) -> NSRect {
        let primaryHeight = NSScreen.screens
            .first(where: { $0.frame.origin == .zero })?.frame.height
            ?? NSScreen.main?.frame.height
            ?? 1080
        return NSRect(
            x: cgRect.origin.x,
            y: primaryHeight - cgRect.origin.y - cgRect.size.height,
            width: cgRect.size.width,
            height: cgRect.size.height
        )
    }
}

/// Non-activating, 100% click-through overlay panel pinned over the PlayCover ZZZ window.
final class AlignedOverlayPanel: NSPanel {
    init(rootView: AnyView) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 1280, height: 800),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        level = .statusBar
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        contentView = NSHostingView(rootView: rootView)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func syncFrame(withCGWindowFrame cgFrame: CGRect) {
        let target = ScreenGeometry.cgRectToAppKit(cgFrame)
        if abs(frame.origin.x - target.origin.x) > 0.5
            || abs(frame.origin.y - target.origin.y) > 0.5
            || abs(frame.size.width - target.size.width) > 0.5
            || abs(frame.size.height - target.size.height) > 0.5
        {
            setFrame(target, display: true)
        }
    }
}

/// Floating native Liquid Glass companion HUD panel.
/// Backed directly by `NSGlassEffectView` on macOS 26+ and `NSVisualEffectView` on macOS 14–15.
final class DockedHUDPanel: NSPanel {
    private static let frameKey = "DockedHUDPanelFrame"

    init(rootView: AnyView) {
        let defaultRect: NSRect
        if let saved = UserDefaults.standard.string(forKey: Self.frameKey) {
            let parsed = NSRectFromString(saved)
            defaultRect = parsed.width >= 300 ? parsed : Self.initialDefaultRect()
        } else {
            defaultRect = Self.initialDefaultRect()
        }

        super.init(
            contentRect: defaultRect,
            styleMask: [.borderless, .nonactivatingPanel, .resizable],
            backing: .buffered,
            defer: false
        )
        minSize = NSSize(width: 312, height: 440)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = true
        level = .statusBar
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]

        let hosting = NSHostingView(rootView: rootView)
        hosting.translatesAutoresizingMaskIntoConstraints = true
        hosting.autoresizingMask = [.width, .height]

        if NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency {
            let opaque = NSView(frame: NSRect(origin: .zero, size: defaultRect.size))
            opaque.wantsLayer = true
            opaque.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
            opaque.layer?.cornerRadius = 22
            opaque.layer?.masksToBounds = true
            hosting.frame = opaque.bounds
            opaque.addSubview(hosting)
            contentView = opaque
        } else if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView(frame: NSRect(origin: .zero, size: defaultRect.size))
            glass.style = .regular
            glass.cornerRadius = 22
            glass.contentView = hosting
            contentView = glass
        } else {
            let effect = NSVisualEffectView(frame: NSRect(origin: .zero, size: defaultRect.size))
            effect.material = .hudWindow
            effect.blendingMode = .behindWindow
            effect.state = .active
            effect.wantsLayer = true
            effect.layer?.cornerRadius = 22
            effect.layer?.masksToBounds = true
            hosting.frame = effect.bounds
            effect.addSubview(hosting)
            contentView = effect
        }
    }

    override var canBecomeKey: Bool { !ignoresMouseEvents }
    override var canBecomeMain: Bool { false }

    func applyClickThrough(_ locked: Bool) {
        ignoresMouseEvents = locked
        isMovableByWindowBackground = !locked
    }

    func saveFrame() {
        UserDefaults.standard.set(NSStringFromRect(frame), forKey: Self.frameKey)
    }

    private static func initialDefaultRect() -> NSRect {
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let w: CGFloat = 348
        let h: CGFloat = min(640, screen.height - 140)
        return NSRect(
            x: screen.maxX - w - 24,
            y: screen.maxY - h - 104,
            width: w,
            height: h
        )
    }
}

/// Interactive offline preview window rendering a screenshot beneath the AlignedOverlayView.
final class PreviewWindowController: NSWindowController {
    init(state: AppState, onClose: @escaping () -> Void) {
        let window = NSWindow(
            contentRect: NSRect(x: 100, y: 100, width: 1220, height: 780),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "ZZZ Enigma Router — Calibration Preview"
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false

        let view = PreviewScreenshotView(state: state)
        window.contentView = NSHostingView(rootView: view)
        super.init(window: window)
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: window,
            queue: .main
        ) { _ in
            onClose()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

struct PreviewScreenshotView: View {
    @ObservedObject var state: AppState

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Label(
                    state.previewStatus.isEmpty ? "Load a ZZZ Enigma map screenshot to preview alignment." : state.previewStatus,
                    systemImage: state.previewTransform != nil ? "checkmark.circle.fill" : "scope"
                )
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(state.previewTransform != nil ? .primary : .secondary)

                Spacer()

                Toggle("Route", isOn: $state.showRouteLine)
                    .toggleStyle(.checkbox)
                Toggle("Bosses Only", isOn: $state.bossesOnly)
                    .toggleStyle(.checkbox)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.bar)

            Divider()

            GeometryReader { geo in
                if let img = state.previewScreenshot {
                    let fitted = aspectFitRect(imageSize: img.size, in: geo.size)
                    ZStack {
                        Color(nsColor: .windowBackgroundColor)
                        Image(nsImage: img)
                            .resizable()
                            .frame(width: fitted.width, height: fitted.height)
                            .overlay {
                                AlignedOverlayView(state: state, transformOverride: state.previewTransform)
                            }
                            .position(x: fitted.midX, y: fitted.midY)
                    }
                } else {
                    ContentUnavailableView(
                        "No Screenshot Loaded",
                        systemImage: "photo.on.rectangle.angled",
                        description: Text("Choose a ZZZ Enigma map screenshot from the menu bar to test alignment.")
                    )
                }
            }
        }
    }

    private func aspectFitRect(imageSize: CGSize, in container: CGSize) -> CGRect {
        guard imageSize.width > 0 && imageSize.height > 0 else { return .zero }
        let scale = min(container.width / imageSize.width, container.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(
            x: (container.width - w) / 2,
            y: (container.height - h) / 2,
            width: w,
            height: h
        )
    }
}
