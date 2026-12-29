import AppKit
import CoreGraphics
import Foundation
import ScreenCaptureKit
import ZZZEnigmaCore

/// Tracks the PlayCover Zenless Zone Zero window and captures frames on demand using ScreenCaptureKit.
/// Capturing the desktop-independent ZZZ window automatically excludes our own floating overlay panels.
final class WindowTracker {
    private let state: AppState
    private var pollingTask: Task<Void, Never>?
    private var forceRealignFlag = false
    private var consecutiveClosedFrames = 0
    private var lastMapIdentifyTime: CFAbsoluteTime = 0
    private var lastKnownMap: MapSlug?
    private var lastTransform: MapTransform?
    private var isProcessingFrame = false

    init(state: AppState) {
        self.state = state
    }

    func start() {
        stop()
        pollingTask = Task.detached(priority: .utility) { [weak self] in
            await self?.runLoop()
        }
    }

    func stop() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    func requestRealign() {
        forceRealignFlag = true
    }

    private func runLoop() async {
        while !Task.isCancelled {
            let intervalNs = await tick()
            try? await Task.sleep(nanoseconds: intervalNs)
        }
    }

    private func tick() async -> UInt64 {
        let hasPerm = CGPreflightScreenCaptureAccess()
        await MainActor.run {
            if state.hasScreenCapturePermission != hasPerm {
                state.hasScreenCapturePermission = hasPerm
            }
        }
        guard hasPerm else {
            return 1_500_000_000
        }

        // Skip live capture while offline Preview window is open
        let inPreview = await MainActor.run { state.previewScreenshot != nil }
        if inPreview {
            return 500_000_000
        }

        guard let targetWindow = await findZZZWindow() else {
            lastTransform = nil
            lastKnownMap = nil
            consecutiveClosedFrames = 0
            await MainActor.run {
                state.isGameRunning = false
                state.gameWindowTitle = "Waiting for ZZZ (PlayCover)"
                state.gameWindowFrame = nil
                state.isMapOpen = false
                state.liveTransform = nil
            }
            return 1_200_000_000
        }

        let windowFrame = targetWindow.frame
        let title = targetWindow.title?.isEmpty == false
            ? targetWindow.title!
            : (targetWindow.owningApplication?.applicationName ?? "Zenless Zone Zero")

        await MainActor.run {
            state.isGameRunning = true
            state.gameWindowTitle = title
            state.gameWindowFrame = windowFrame
        }

        guard !isProcessingFrame else { return 250_000_000 }
        isProcessingFrame = true
        defer { isProcessingFrame = false }

        guard let frame = await captureWindowImage(targetWindow) else {
            return 600_000_000
        }

        let maps = await MainActor.run { state.dataset?.maps ?? [] }
        let manualMap = await MainActor.run { state.selectedMap }
        let autoDetect = await MainActor.run { state.autoDetectMapOpen }
        let needRealign = forceRealignFlag
        if needRealign {
            forceRealignFlag = false
            lastTransform = nil
            lastKnownMap = nil
        }

        let now = CFAbsoluteTimeGetCurrent()
        let shouldIdentifyMap = (lastKnownMap == nil) || (now - lastMapIdentifyTime > 4.0) || needRealign
        let detection = state.detector.detect(in: frame, maps: maps, identifyMap: shouldIdentifyMap)

        let mapIsOpenNow: Bool
        if detection.isMapOpen {
            consecutiveClosedFrames = 0
            mapIsOpenNow = true
            if let detectedSlug = detection.detectedMap {
                lastKnownMap = detectedSlug
                lastMapIdentifyTime = now
            }
        } else {
            consecutiveClosedFrames += 1
            // Hysteresis: tolerate 1 missed frame to prevent flicker during quick animations
            mapIsOpenNow = consecutiveClosedFrames < 2 && lastTransform != nil
        }

        if !mapIsOpenNow && autoDetect {
            lastTransform = nil
            await MainActor.run {
                state.isMapOpen = false
                state.liveTransform = nil
                state.lastOcrMs = detection.durationMs
            }
            return 550_000_000
        }

        // Map is open (or user pinned overlay manually) -> align!
        let hint: MapSlug? = autoDetect ? lastKnownMap : (lastKnownMap ?? manualMap)
        let aligned = state.aligner.align(
            frame: frame,
            mapHint: hint,
            previousTransform: lastTransform
        )

        if let aligned {
            lastTransform = aligned
            lastKnownMap = aligned.mapSlug
        }

        await MainActor.run {
            state.isMapOpen = mapIsOpenNow
            state.lastOcrMs = detection.durationMs
            if let aligned {
                state.liveTransform = aligned
                state.lastAlignMs = aligned.durationMs
                if state.selectedMap != aligned.mapSlug {
                    state.selectedMap = aligned.mapSlug
                }
            } else if !mapIsOpenNow {
                state.liveTransform = nil
            }
        }

        // Fast 180ms cadence (~5.5 fps) while map is open so panning/zooming tracks smoothly!
        return mapIsOpenNow ? 180_000_000 : 500_000_000
    }

    private func findZZZWindow() async -> SCWindow? {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            let ownBundle = Bundle.main.bundleIdentifier ?? "dev.gridness.zzz-enigma-router"

            let matching = content.windows.filter { win in
                guard win.frame.width >= 400 && win.frame.height >= 280 else { return false }
                guard let app = win.owningApplication else { return false }
                if app.bundleIdentifier == ownBundle { return false }

                let bid = app.bundleIdentifier.lowercased()
                let appName = app.applicationName.lowercased()
                let winTitle = (win.title ?? "").lowercased()

                if bid.contains("hoyoverse.nap") || bid.contains("mihoyo.nap") {
                    return true
                }
                if appName.contains("zenless") || winTitle.contains("zenless") {
                    return true
                }
                return false
            }

            // Pick the largest matching game viewport window
            return matching.max { ($0.frame.width * $0.frame.height) < ($1.frame.width * $1.frame.height) }
        } catch {
            return nil
        }
    }

    private func captureWindowImage(_ window: SCWindow) async -> CGImage? {
        let filter = SCContentFilter(desktopIndependentWindow: window)
        let cfg = SCStreamConfiguration()
        cfg.showsCursor = false
        cfg.capturesAudio = false

        // Cap capture width to 1600px (maintaining exact aspect ratio) for minimal latency and CPU load.
        let aspect = max(0.2, window.frame.height / max(1, window.frame.width))
        let targetW = min(1600, max(800, Int(round(window.frame.width))))
        cfg.width = targetW
        cfg.height = max(400, Int(round(Double(targetW) * aspect)))
        cfg.pixelFormat = kCVPixelFormatType_32BGRA

        do {
            return try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: cfg)
        } catch {
            return nil
        }
    }
}
