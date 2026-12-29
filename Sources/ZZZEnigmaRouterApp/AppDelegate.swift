import AppKit
import Combine
import SwiftUI
import UniformTypeIdentifiers
import ZZZEnigmaCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let state = AppState()
    private let updater = UpdaterController()
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private var alignedPanel: AlignedOverlayPanel?
    private var dockedHUDPanel: DockedHUDPanel?
    private var tracker: WindowTracker?
    private var hotkeys: GlobalHotkeyManager?
    private var previewController: PreviewWindowController?
    private var cancellables: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        setupStatusItem()
        setupOverlayPanels()
        setupBindings()
        setupHotkeys()
        updater.start()

        tracker = WindowTracker(state: state)
        tracker?.start()

        Task {
            await state.bootstrap()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        dockedHUDPanel?.saveFrame()
        tracker?.stop()
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let btn = item.button {
            let img = NSImage(systemSymbolName: "scope", accessibilityDescription: "ZZZ Enigma Router")
            img?.isTemplate = true
            btn.image = img
            btn.title = " ZZZ"
            btn.action = #selector(togglePopover(_:))
            btn.target = self
        }
        self.statusItem = item

        popover.behavior = .transient
        let hostingController = NSHostingController(
            rootView: MenuBarPopoverView(
                state: state,
                updater: updater,
                onForceRealign: { [weak self] in self?.tracker?.requestRealign() },
                onOpenScreenshotPreview: { [weak self] in self?.openScreenshotPreview() },
                onQuit: { NSApp.terminate(nil) }
            )
        )
        hostingController.sizingOptions = .preferredContentSize
        popover.contentViewController = hostingController
    }

    private func setupOverlayPanels() {
        let alignedView = AnyView(AlignedOverlayView(state: state))
        alignedPanel = AlignedOverlayPanel(rootView: alignedView)

        let hudView = AnyView(
            DockedHUDView(
                state: state,
                onToggleLock: { [weak self] in
                    self?.state.hudLockedClickThrough.toggle()
                },
                onCloseHUD: { [weak self] in
                    self?.state.showDockedHUD = false
                }
            )
        )
        let hud = DockedHUDPanel(rootView: hudView)
        hud.delegate = self
        dockedHUDPanel = hud
    }

    private func setupBindings() {
        state.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.syncPanels()
                }
            }
            .store(in: &cancellables)
    }

    private func setupHotkeys() {
        hotkeys = GlobalHotkeyManager { [weak self] action in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch action {
                case .toggleAlignedOverlay:
                    self.state.showAlignedOverlay.toggle()
                case .toggleDockedHUD:
                    self.state.showDockedHUD.toggle()
                case .toggleAutoDetect:
                    self.state.autoDetectMapOpen.toggle()
                case .forceRealign:
                    self.tracker?.requestRealign()
                case .resetCleared:
                    self.state.resetRun()
                case .toggleHUDLock:
                    self.state.hudLockedClickThrough.toggle()
                }
            }
        }
    }

    private func setPanelVisibility(_ panel: NSPanel, visible: Bool) {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if visible {
            if !panel.isVisible {
                if reduceMotion {
                    panel.alphaValue = 1
                    panel.orderFrontRegardless()
                } else {
                    panel.alphaValue = 0
                    panel.orderFrontRegardless()
                    NSAnimationContext.runAnimationGroup { ctx in
                        ctx.duration = 0.16
                        ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                        panel.animator().alphaValue = 1
                    }
                }
            }
        } else if panel.isVisible {
            if reduceMotion {
                panel.orderOut(nil)
            } else {
                NSAnimationContext.runAnimationGroup({ ctx in
                    ctx.duration = 0.14
                    ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
                    panel.animator().alphaValue = 0
                }, completionHandler: {
                    Task { @MainActor in
                        panel.orderOut(nil)
                        panel.alphaValue = 1
                    }
                })
            }
        }
    }

    private func syncPanels() {
        // 1. Aligned AR overlay panel
        if let panel = alignedPanel {
            if state.shouldShowAlignedPanel, let cgFrame = state.gameWindowFrame {
                panel.syncFrame(withCGWindowFrame: cgFrame)
                setPanelVisibility(panel, visible: true)
            } else {
                setPanelVisibility(panel, visible: false)
            }
        }

        // 2. Docked companion HUD panel
        if let hud = dockedHUDPanel {
            hud.applyClickThrough(state.hudLockedClickThrough)
            if state.shouldShowDockedHUDPanel {
                setPanelVisibility(hud, visible: true)
            } else {
                if hud.isVisible { hud.saveFrame() }
                setPanelVisibility(hud, visible: false)
            }
        }

        // 3. Native SF Symbol status indicator (no raw Unicode dots)
        if let btn = statusItem?.button {
            let locked = state.isMapOpen && state.liveTransform != nil
            let symbolName = locked ? "viewfinder.circle.fill" : "scope"
            let img = NSImage(systemSymbolName: symbolName, accessibilityDescription: "ZZZ Enigma Router")
            img?.isTemplate = true
            btn.image = img
            btn.title = " ZZZ"
        }
    }

    func windowDidMove(_ notification: Notification) {
        dockedHUDPanel?.saveFrame()
    }

    func windowDidEndLiveResize(_ notification: Notification) {
        dockedHUDPanel?.saveFrame()
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let btn = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            state.hasScreenCapturePermission = CGPreflightScreenCaptureAccess()
            popover.show(relativeTo: btn.bounds, of: btn, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func openScreenshotPreview() {
        popover.performClose(nil)
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Choose a ZZZ Enigma Map Screenshot"

        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }

        if previewController == nil {
            previewController = PreviewWindowController(state: state) { [weak self] in
                Task { @MainActor in
                    self?.state.clearPreview()
                }
            }
        }
        previewController?.showWindow(nil)
        previewController?.window?.makeKeyAndOrderFront(nil)

        Task {
            await state.runPreview(onFileURL: url)
        }
    }
}
