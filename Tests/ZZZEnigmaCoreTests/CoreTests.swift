import CoreGraphics
import Foundation
import Testing
@testable import ZZZEnigmaCore

@Suite("ZZZEnigmaCore Tests")
struct CoreTests {
    @Test("Bundled dataset loads all 3 maps with only Boss & Elite categories")
    func bundledDatasetLoadsAllMapsAndOnlyBossesElites() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let repo = DataRepository(cacheDirectory: tmp)
        let dataset = try await repo.loadBundledDataset()

        #expect(dataset.schemaVersion == 1)
        #expect(Set(dataset.maps.map(\.slug)) == Set(MapSlug.allCases))

        let janus = try #require(dataset.map(for: .janus))
        let suburbs = try #require(dataset.map(for: .suburbs))
        let darkwater = try #require(dataset.map(for: .darkwater))

        #expect(janus.points.count >= 20)
        #expect(suburbs.points.count >= 15)
        #expect(darkwater.points.count >= 20)
        #expect(darkwater.zones.count == 3)

        for map in dataset.maps {
            for pt in map.points {
                #expect(EnemyCategory.allCases.contains(pt.category))
            }
        }
    }

    @Test("RoutePlanner splits Darkwater by floor zones and respects Bosses Only filter")
    func routePlannerBuildsCleanZoneAwareRoutes() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let repo = DataRepository(cacheDirectory: tmp)
        let dataset = try await repo.loadBundledDataset()

        let darkwater = try #require(dataset.map(for: .darkwater))
        let dwRoutes = RoutePlanner.buildRoutes(
            for: darkwater,
            enabledCategories: Set(EnemyCategory.allCases)
        )
        #expect(dwRoutes.count == 3)
        let totalStops = dwRoutes.reduce(0) { $0 + $1.stops.count }
        #expect(totalStops == darkwater.points.count)

        let janus = try #require(dataset.map(for: .janus))
        let bossRoutes = RoutePlanner.buildRoutes(
            for: janus,
            enabledCategories: Set(EnemyCategory.allCases),
            bossesOnly: true,
            anchorPoint: CGPoint(x: 1180, y: 400)
        )
        #expect(bossRoutes.count == 1)
        #expect(bossRoutes[0].stops.allSatisfy { $0.point.category.isBoss })
        #expect(bossRoutes[0].stops.count >= 10)
    }

    @Test("PackedFloorMask bit-packed popcount and integral rectSum match scalar ground truth")
    func packedFloorMaskBitwiseIntersectionMatchesScalar() {
        let w = 137
        let h = 25
        var bitsA = [UInt8](repeating: 0, count: w * h)
        var bitsB = [UInt8](repeating: 0, count: w * h)
        for i in 0..<(w * h) {
            bitsA[i] = (i % 3 == 0 || i % 7 == 0) ? 1 : 0
            bitsB[i] = (i % 5 == 0 || i % 3 == 0) ? 1 : 0
        }
        let maskA = PackedFloorMask(width: w, height: h, bits: bitsA)
        let maskB = PackedFloorMask(width: w, height: h, bits: bitsB)

        var expectedSum = 0
        for y in 4..<19 {
            for x in 11..<129 {
                expectedSum += Int(bitsA[y * w + x])
            }
        }
        #expect(maskA.rectSum(x0: 11, y0: 4, x1: 129, y1: 19) == expectedSum)

        for y in 0..<5 {
            var expectedInter = 0
            let len = 95
            for k in 0..<len {
                if bitsA[y * w + (17 + k)] == 1 && bitsB[(y + 2) * w + (29 + k)] == 1 {
                    expectedInter += 1
                }
            }
            let got = PackedFloorMask.rowIntersectionCount(
                shot: maskA, shotY: y, shotX0: 17,
                ref: maskB, refY: y + 2, refX0: 29,
                length: len
            )
            #expect(got == expectedInter)
        }
    }

    @Test("Optional calibration against real ZZZ PlayCover screenshot")
    func optionalLocalCalibrationScreenshot() async throws {
        guard let shotPath = ProcessInfo.processInfo.environment["ZZZ_TEST_SCREENSHOT"],
              let refDir = ProcessInfo.processInfo.environment["ZZZ_TEST_REF_DIR"]
        else {
            return
        }

        let shot = try #require(DataRepository.loadImage(fromFileURL: URL(fileURLWithPath: shotPath)))
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let repo = DataRepository(cacheDirectory: tmp)
        let dataset = try await repo.loadBundledDataset()

        let detector = MapDetector()
        let detection = detector.detect(in: shot, maps: dataset.maps, identifyMap: true)
        print("[Calibration] OCR: open=\(detection.isMapOpen) map=\(String(describing: detection.detectedMap)) chrome=\(detection.matchedChromeTokens) mapTokens=\(detection.matchedMapTokens) ms=\(String(format: "%.1f", detection.durationMs))")
        #expect(detection.isMapOpen)
        #expect(detection.detectedMap == .janus)

        let aligner = MapAligner()
        for slug in MapSlug.allCases {
            let url = URL(fileURLWithPath: refDir).appendingPathComponent("\(slug.rawValue).webp")
            if let img = DataRepository.loadImage(fromFileURL: url) {
                aligner.registerReferenceImage(img, for: slug)
            }
        }

        // Cold search across ALL 3 maps WITHOUT mapHint
        let coldAll = try #require(aligner.align(frame: shot, mapHint: nil, previousTransform: nil))
        print("[Calibration] Cold (all 3 maps): map=\(coldAll.mapSlug) conf=\(String(format: "%.4f", coldAll.confidence)) ms=\(String(format: "%.1f", coldAll.durationMs)) player=\(String(describing: coldAll.playerRefPoint))")
        #expect(coldAll.mapSlug == .janus)
        #expect(coldAll.confidence > 0.70)

        // Warm track
        let warm = try #require(aligner.align(frame: shot, mapHint: .janus, previousTransform: coldAll))
        print("[Calibration] Warm track: map=\(warm.mapSlug) conf=\(String(format: "%.4f", warm.confidence)) ms=\(String(format: "%.1f", warm.durationMs))")
        #expect(warm.mapSlug == .janus)
        #expect(warm.confidence > 0.70)
    }
}
