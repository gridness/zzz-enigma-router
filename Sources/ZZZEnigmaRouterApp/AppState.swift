import AppKit
import Combine
import Foundation
import SwiftUI
import ZZZEnigmaCore

@MainActor
final class AppState: ObservableObject {
    private enum DefaultsKey {
        static let showAlignedOverlay = "showAlignedOverlay"
        static let showDockedHUD = "showDockedHUD"
        static let autoDetectMapOpen = "autoDetectMapOpen"
        static let showRouteLine = "showRouteLine"
        static let showBadges = "showBadges"
        static let bossesOnly = "bossesOnly"
        static let anchorRouteToPlayer = "anchorRouteToPlayer"
        static let overlayOpacity = "overlayOpacity"
        static let enabledCategories = "enabledCategories"
    }

    // MARK: - Persistent Settings
    @Published var showAlignedOverlay: Bool {
        didSet { UserDefaults.standard.set(showAlignedOverlay, forKey: DefaultsKey.showAlignedOverlay) }
    }
    @Published var showDockedHUD: Bool {
        didSet { UserDefaults.standard.set(showDockedHUD, forKey: DefaultsKey.showDockedHUD) }
    }
    @Published var autoDetectMapOpen: Bool {
        didSet { UserDefaults.standard.set(autoDetectMapOpen, forKey: DefaultsKey.autoDetectMapOpen) }
    }
    @Published var showRouteLine: Bool {
        didSet { UserDefaults.standard.set(showRouteLine, forKey: DefaultsKey.showRouteLine) }
    }
    @Published var showBadges: Bool {
        didSet { UserDefaults.standard.set(showBadges, forKey: DefaultsKey.showBadges) }
    }
    @Published var bossesOnly: Bool {
        didSet { UserDefaults.standard.set(bossesOnly, forKey: DefaultsKey.bossesOnly) }
    }
    @Published var anchorRouteToPlayer: Bool {
        didSet { UserDefaults.standard.set(anchorRouteToPlayer, forKey: DefaultsKey.anchorRouteToPlayer) }
    }
    @Published var overlayOpacity: Double {
        didSet { UserDefaults.standard.set(overlayOpacity, forKey: DefaultsKey.overlayOpacity) }
    }
    @Published var enabledCategories: Set<EnemyCategory> {
        didSet {
            let raw = enabledCategories.map(\.rawValue)
            UserDefaults.standard.set(raw, forKey: DefaultsKey.enabledCategories)
        }
    }
    @Published var hudLockedClickThrough: Bool = false
    @Published var showDisplayOptions: Bool = false

    // MARK: - Live Runtime State
    @Published var dataset: EnigmaDataset?
    @Published var mapImages: [MapSlug: NSImage] = [:]
    @Published var selectedMap: MapSlug = .janus
    @Published var clearedPointIDs: Set<Int> = []

    @Published var hasScreenCapturePermission: Bool = CGPreflightScreenCaptureAccess()
    @Published var isGameRunning: Bool = false
    @Published var gameWindowTitle: String = "Waiting for ZZZ (PlayCover)"
    @Published var gameWindowFrame: CGRect?
    @Published var isMapOpen: Bool = false
    @Published var liveTransform: MapTransform?
    @Published var lastOcrMs: Double = 0
    @Published var lastAlignMs: Double = 0
    @Published var syncStatus: String = "Bundled"
    @Published var isSyncing: Bool = false
    @Published var mapsLoadedCount: Int = 0

    // Offline screenshot calibration preview
    @Published var previewScreenshot: NSImage?
    @Published var previewTransform: MapTransform?
    @Published var previewStatus: String = ""

    let repository = DataRepository()
    let detector = MapDetector()
    let aligner = MapAligner()

    init() {
        let d = UserDefaults.standard
        self.showAlignedOverlay = d.object(forKey: DefaultsKey.showAlignedOverlay) as? Bool ?? true
        self.showDockedHUD = d.object(forKey: DefaultsKey.showDockedHUD) as? Bool ?? true
        self.autoDetectMapOpen = d.object(forKey: DefaultsKey.autoDetectMapOpen) as? Bool ?? true
        self.showRouteLine = d.object(forKey: DefaultsKey.showRouteLine) as? Bool ?? true
        self.showBadges = d.object(forKey: DefaultsKey.showBadges) as? Bool ?? true
        self.bossesOnly = d.object(forKey: DefaultsKey.bossesOnly) as? Bool ?? false
        self.anchorRouteToPlayer = d.object(forKey: DefaultsKey.anchorRouteToPlayer) as? Bool ?? true
        self.overlayOpacity = d.object(forKey: DefaultsKey.overlayOpacity) as? Double ?? 0.94

        if let raw = d.stringArray(forKey: DefaultsKey.enabledCategories) {
            let parsed = Set(raw.compactMap(EnemyCategory.init(rawValue:)))
            self.enabledCategories = parsed.isEmpty ? Set(EnemyCategory.allCases) : parsed
        } else {
            self.enabledCategories = Set(EnemyCategory.allCases)
        }
    }

    var currentMap: MapDefinition? {
        dataset?.map(for: selectedMap)
    }

    var activeTransform: MapTransform? {
        if previewScreenshot != nil {
            return previewTransform
        }
        return liveTransform
    }

    /// Only returns `activeTransform` when it actually belongs to the currently selected map.
    var matchingTransform: MapTransform? {
        guard let t = activeTransform, t.mapSlug == selectedMap else { return nil }
        return t
    }

    var currentRoutes: [ZoneRoute] {
        guard let map = currentMap else { return [] }
        let anchor: CGPoint? = anchorRouteToPlayer ? matchingTransform?.playerRefPoint : nil
        return RoutePlanner.buildRoutes(
            for: map,
            enabledCategories: enabledCategories,
            bossesOnly: bossesOnly,
            anchorPoint: anchor
        )
    }

    var visibleStopCount: Int {
        currentRoutes.reduce(0) { $0 + $1.stops.count }
    }

    var visibleStandardBossCount: Int {
        currentRoutes.reduce(0) { acc, route in
            acc + route.stops.filter { $0.point.category == .boss || $0.point.category == .bossSpecial }.count
        }
    }

    var visibleCacophonyCount: Int {
        currentRoutes.reduce(0) { acc, route in
            acc + route.stops.filter { $0.point.category.isCacophony }.count
        }
    }

    var visibleBossCount: Int {
        currentRoutes.reduce(0) { $0 + $1.stops.filter { $0.point.category.isBoss }.count }
    }

    var visibleStandardEliteCount: Int {
        currentRoutes.reduce(0) { acc, route in
            acc + route.stops.filter { $0.point.category == .elite }.count
        }
    }

    var visibleEliteCount: Int {
        currentRoutes.reduce(0) { $0 + $1.stops.filter { !$0.point.category.isBoss }.count }
    }

    var clearedVisibleCount: Int {
        currentRoutes.reduce(0) { acc, route in
            acc + route.stops.filter { clearedPointIDs.contains($0.point.id) }.count
        }
    }

    var nextActiveStopID: Int? {
        let routes = currentRoutes
        if let playerRef = matchingTransform?.playerRefPoint,
           let playerZone = routes.first(where: { playerRef.x >= $0.zone.minX - 60 && playerRef.x <= $0.zone.maxX + 60 }),
           let next = playerZone.stops.first(where: { !clearedPointIDs.contains($0.point.id) })
        {
            return next.point.id
        }
        return routes.flatMap(\.stops).first(where: { !clearedPointIDs.contains($0.point.id) })?.point.id
    }

    var shouldShowAlignedPanel: Bool {
        guard showAlignedOverlay, isGameRunning, gameWindowFrame != nil else { return false }
        if autoDetectMapOpen {
            return isMapOpen
        }
        return liveTransform != nil
    }

    var shouldShowDockedHUDPanel: Bool {
        guard showDockedHUD else { return false }
        if previewScreenshot != nil { return true }
        if autoDetectMapOpen {
            return isGameRunning && isMapOpen
        }
        return true
    }

    func toggleCleared(_ pointID: Int) {
        if clearedPointIDs.contains(pointID) {
            clearedPointIDs.remove(pointID)
        } else {
            clearedPointIDs.insert(pointID)
        }
    }

    func resetRun() {
        clearedPointIDs.removeAll()
    }

    func toggleCategory(_ category: EnemyCategory) {
        if enabledCategories.contains(category) {
            if enabledCategories.count > 1 {
                enabledCategories.remove(category)
            }
        } else {
            enabledCategories.insert(category)
        }
    }

    func toggleCategoryGroup(_ categories: [EnemyCategory]) {
        let group = Set(categories)
        let allEnabled = group.isSubset(of: enabledCategories)
        if allEnabled {
            let remaining = enabledCategories.subtracting(group)
            if !remaining.isEmpty {
                enabledCategories = remaining
            }
        } else {
            enabledCategories.formUnion(group)
        }
    }

    func bootstrap() async {
        do {
            let initial = try await repository.loadInitialDataset()
            self.dataset = initial
            self.syncStatus = "Loaded (\(initial.updatedAt.prefix(10)))"
            await loadAllReferenceImages(for: initial)
        } catch {
            self.syncStatus = "Load error: \(error.localizedDescription)"
        }

        await refreshFromGitHub(silent: true)
    }

    func refreshFromGitHub(silent: Bool = false) async {
        guard !isSyncing else { return }
        isSyncing = true
        if !silent { syncStatus = "Syncing GitHub…" }
        defer { isSyncing = false }

        do {
            let fresh = try await repository.refreshDatasetFromRemote()
            self.dataset = fresh
            self.syncStatus = "Synced (\(fresh.updatedAt.prefix(10)))"
            await loadAllReferenceImages(for: fresh)
        } catch {
            if !silent {
                self.syncStatus = "Offline (\(dataset?.updatedAt.prefix(10) ?? "local"))"
            }
        }
    }

    private func loadAllReferenceImages(for dataset: EnigmaDataset) async {
        var loaded = 0
        for map in dataset.maps {
            do {
                let cg = try await repository.loadMapImage(for: map)
                let ns = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
                self.mapImages[map.slug] = ns
                let alignerRef = self.aligner
                let slug = map.slug
                await Task.detached(priority: .utility) {
                    alignerRef.registerReferenceImage(cg, for: slug)
                }.value
                loaded += 1
                self.mapsLoadedCount = loaded
            } catch {
                // Continue loading remaining maps
            }
        }
    }

    func runPreview(onFileURL url: URL) async {
        guard let cg = DataRepository.loadImage(fromFileURL: url) else {
            previewStatus = "Could not load image."
            return
        }
        previewScreenshot = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        previewStatus = "Detecting & aligning…"

        let maps = dataset?.maps ?? []
        let det = detector
        let ali = aligner

        let (detection, transform) = await Task.detached(priority: .userInitiated) {
            let d = det.detect(in: cg, maps: maps, identifyMap: true)
            let t = ali.align(frame: cg, mapHint: d.detectedMap, previousTransform: nil)
            return (d, t)
        }.value

        self.lastOcrMs = detection.durationMs
        if let transform {
            self.selectedMap = transform.mapSlug
            self.previewTransform = transform
            self.lastAlignMs = transform.durationMs
            let playerStr = transform.playerRefPoint != nil ? " · Player located" : ""
            self.previewStatus = String(
                format: "%@ · Lock %.0f%% (OCR %.0f ms, Align %.0f ms)%@",
                transform.mapSlug.displayName,
                transform.confidence * 100,
                detection.durationMs,
                transform.durationMs,
                playerStr
            )
        } else {
            self.previewTransform = nil
            self.previewStatus = "Could not align screenshot (ensure reference maps finished caching)."
        }
    }

    func clearPreview() {
        previewScreenshot = nil
        previewTransform = nil
        previewStatus = ""
    }
}
