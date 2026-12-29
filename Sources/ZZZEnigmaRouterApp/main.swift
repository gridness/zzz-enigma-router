import AppKit
import SwiftUI
import ZZZEnigmaCore

MainActor.assumeIsolated {
    let args = CommandLine.arguments
    if args.count >= 2 && (args[1] == "--version" || args[1] == "-v") {
        print(AppVersion.current)
        exit(0)
    } else if args.count >= 4 && args[1] == "--render-preview" {
        let inputURL = URL(fileURLWithPath: args[2])
        let outDir = URL(fileURLWithPath: args[3])
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)

        Task { @MainActor in
            try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
            let state = AppState()
            await state.bootstrap()
            await state.runPreview(onFileURL: inputURL)

            if let img = state.previewScreenshot {
                // Seed realistic in-run state: 1 cleared target so cleared + next + remaining states all render
                if let sampleCleared = state.currentRoutes.first?.stops.dropFirst(4).first?.point.id {
                    state.clearedPointIDs.insert(sampleCleared)
                }

                let targetSize = CGSize(width: 1440, height: round(1440 * img.size.height / max(1, img.size.width)))

                // 1. Live WindowServer capture (Light Mode)
                await captureLiveWindow(
                    size: targetSize,
                    appearance: .aqua,
                    activateKey: false,
                    to: outDir.appendingPathComponent("desktop-light.png")
                ) {
                    ZStack(alignment: .topTrailing) {
                        Image(nsImage: img)
                            .resizable()
                            .frame(width: targetSize.width, height: targetSize.height)
                        AlignedOverlayView(state: state, transformOverride: state.previewTransform)
                            .frame(width: targetSize.width, height: targetSize.height)
                        DockedHUDView(state: state, onToggleLock: {}, onCloseHUD: {})
                            .frame(width: 348, height: min(650, targetSize.height - 160))
                            .nativeGlass(in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .padding(.top, 118)
                            .padding(.trailing, 24)
                    }
                    .frame(width: targetSize.width, height: targetSize.height)
                }

                // 2. Live WindowServer capture (Dark Mode)
                await captureLiveWindow(
                    size: targetSize,
                    appearance: .darkAqua,
                    activateKey: false,
                    to: outDir.appendingPathComponent("desktop-dark.png")
                ) {
                    ZStack(alignment: .topTrailing) {
                        Image(nsImage: img)
                            .resizable()
                            .frame(width: targetSize.width, height: targetSize.height)
                        AlignedOverlayView(state: state, transformOverride: state.previewTransform)
                            .frame(width: targetSize.width, height: targetSize.height)
                        DockedHUDView(state: state, onToggleLock: {}, onCloseHUD: {})
                            .frame(width: 348, height: min(650, targetSize.height - 160))
                            .nativeGlass(in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .padding(.top, 118)
                            .padding(.trailing, 24)
                    }
                    .frame(width: targetSize.width, height: targetSize.height)
                }

                // 3. Darkwater multi-floor HUD capture (verifies honest Manual state, 3-floor colors, Next row #1)
                state.selectedMap = .darkwater
                await captureLiveWindow(
                    size: CGSize(width: 420, height: 700),
                    appearance: .darkAqua,
                    activateKey: true,
                    to: outDir.appendingPathComponent("hud-darkwater-dark.png")
                ) {
                    ZStack {
                        Image(nsImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 420, height: 700)
                            .clipped()
                            .blur(radius: 10)
                        DockedHUDView(state: state, onToggleLock: {}, onCloseHUD: {})
                            .frame(width: 356, height: 644)
                            .nativeGlass(in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .frame(width: 420, height: 700)
                }

                // 4. Native Menu Bar Popover captures (Light & Dark, key-activated so active switches render live accent!)
                state.selectedMap = .janus
                state.isGameRunning = true
                state.isMapOpen = true
                state.gameWindowTitle = "Zenless Zone Zero"

                let dummyUpdater = UpdaterController()
                await captureLiveWindow(
                    size: CGSize(width: 368, height: 530),
                    appearance: .aqua,
                    activateKey: true,
                    to: outDir.appendingPathComponent("popover-light.png")
                ) {
                    ZStack {
                        Color(nsColor: .windowBackgroundColor)
                        MenuBarPopoverView(
                            state: state,
                            updater: dummyUpdater,
                            onForceRealign: {},
                            onOpenScreenshotPreview: {},
                            onQuit: {}
                        )
                        .nativeGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .frame(width: 368, height: 530)
                }

                await captureLiveWindow(
                    size: CGSize(width: 368, height: 530),
                    appearance: .darkAqua,
                    activateKey: true,
                    to: outDir.appendingPathComponent("popover-dark.png")
                ) {
                    ZStack {
                        Color(nsColor: .windowBackgroundColor)
                        MenuBarPopoverView(
                            state: state,
                            updater: dummyUpdater,
                            onForceRealign: {},
                            onOpenScreenshotPreview: {},
                            onQuit: {}
                        )
                        .nativeGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .frame(width: 368, height: 530)
                }

                print("Rendered live WindowServer captures -> \(outDir.path) | \(state.previewStatus)")
            } else {
                fputs("Failed to load input screenshot.\n", stderr)
            }
            NSApp.terminate(nil)
        }
        app.run()
    } else {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}

private final class KeyableBorderlessWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
private func captureLiveWindow<V: View>(
    size: CGSize,
    appearance: NSAppearance.Name,
    activateKey: Bool,
    to url: URL,
    @ViewBuilder content: () -> V
) async {
    let win = KeyableBorderlessWindow(
        contentRect: NSRect(x: 40, y: 40, width: size.width, height: size.height),
        styleMask: [.borderless],
        backing: .buffered,
        defer: false
    )
    win.isOpaque = false
    win.backgroundColor = .clear
    win.hasShadow = false
    win.level = .floating
    win.appearance = NSAppearance(named: appearance)
    win.contentView = NSHostingView(rootView: content())
    if activateKey {
        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    } else {
        win.orderFrontRegardless()
    }
    win.displayIfNeeded()

    try? await Task.sleep(nanoseconds: 350_000_000)

    let proc = Process()
    proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    proc.arguments = ["-l", "\(win.windowNumber)", "-x", "-o", url.path]
    try? proc.run()
    proc.waitUntilExit()

    win.orderOut(nil)
}
