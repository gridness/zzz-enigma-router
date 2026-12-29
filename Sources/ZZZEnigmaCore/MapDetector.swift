import CoreGraphics
import Foundation
import Vision

/// Fast Vision OCR detector for Zenless Zone Zero's Enigma of the Labyrinth map screen.
public final class MapDetector: Sendable {
    public init() {}

    /// Detects whether the Enigma map overlay is currently open in the ZZZ frame,
    /// and if `identifyMap` is true, also scans map zone labels to determine which map is displayed.
    public func detect(
        in image: CGImage,
        maps: [MapDefinition],
        identifyMap: Bool = true
    ) -> MapDetectionResult {
        let t0 = CFAbsoluteTimeGetCurrent()

        // Stage 1: Fast OCR on top-right UI chrome (Legend pill + Mission/Wishlist panel header).
        // Vision regionOfInterest uses bottom-left normalized coordinates.
        let chromeROI = CGRect(x: 0.68, y: 0.70, width: 0.32, height: 0.30)
        let chromeTokens = recognizeText(in: image, regionOfInterest: chromeROI)
        let chromeLower = chromeTokens.map { $0.lowercased() }

        let hasLegend = chromeLower.contains { $0.contains("legend") }
        let hasMission = chromeLower.contains { $0.contains("mission") }
        let hasWishlist = chromeLower.contains { $0.contains("wish") || $0.contains("shlist") || $0.contains("shllst") }
        let hasRookieOrWeekly = chromeLower.contains { $0.contains("rookie") || $0.contains("rooki") || $0.contains("weekly") }

        var matchedChrome: [String] = []
        if hasLegend { matchedChrome.append("Legend") }
        if hasMission { matchedChrome.append("Mission") }
        if hasWishlist { matchedChrome.append("Wishlist") }
        if hasRookieOrWeekly { matchedChrome.append("MissionList") }

        let isMapOpen = (hasLegend && (hasMission || hasWishlist || hasRookieOrWeekly))
            || (hasMission && hasWishlist)

        guard isMapOpen else {
            let dt = (CFAbsoluteTimeGetCurrent() - t0) * 1000.0
            return MapDetectionResult(
                isMapOpen: false,
                detectedMap: nil,
                matchedChromeTokens: matchedChrome,
                matchedMapTokens: [],
                durationMs: dt
            )
        }

        var detectedMap: MapSlug?
        var matchedMapTokens: [String] = []

        if identifyMap {
            // Stage 2: Scan the map viewport for zone labels (e.g. "Dove Street Construction Site", "Windworn Highway", "Laboratory").
            let viewportROI = CGRect(x: 0.02, y: 0.14, width: 0.72, height: 0.74)
            let vpTokens = recognizeText(in: image, regionOfInterest: viewportROI)
            let combined = vpTokens.joined(separator: " ").lowercased()

            var bestSlug: MapSlug?
            var bestHits: [String] = []
            for map in maps {
                let hits = map.ocrKeywords.filter { combined.contains($0.lowercased()) }
                if hits.count > bestHits.count {
                    bestHits = hits
                    bestSlug = map.slug
                }
            }
            detectedMap = bestSlug
            matchedMapTokens = bestHits
        }

        let dt = (CFAbsoluteTimeGetCurrent() - t0) * 1000.0
        return MapDetectionResult(
            isMapOpen: true,
            detectedMap: detectedMap,
            matchedChromeTokens: matchedChrome,
            matchedMapTokens: matchedMapTokens,
            durationMs: dt
        )
    }

    private func recognizeText(in image: CGImage, regionOfInterest: CGRect) -> [String] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .fast
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        request.minimumTextHeight = 0.012
        request.regionOfInterest = regionOfInterest

        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return []
        }

        return (request.results ?? []).compactMap { obs in
            obs.topCandidates(1).first?.string
        }
    }
}
