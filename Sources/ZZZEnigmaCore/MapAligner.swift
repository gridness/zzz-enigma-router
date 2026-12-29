import CoreGraphics
import Foundation

/// Compact 1-bit row-packed binary floor mask with O(1) integral area sums.
/// Uses ARM64 hardware POPCNT (`nonzeroBitCount`) to compare 64 floor pixels per instruction.
public struct PackedFloorMask: Sendable {
    public let width: Int
    public let height: Int
    public let wordsPerRow: Int
    public let words: [UInt64]
    /// `(height + 1) * (width + 1)` summed-area table for O(1) popcount in any rectangle.
    public let integral: [Int32]

    public init(width: Int, height: Int, bits: [UInt8]) {
        self.width = width
        self.height = height
        let wpr = (width + 63) / 64
        self.wordsPerRow = wpr
        var words = [UInt64](repeating: 0, count: height * wpr)
        var integral = [Int32](repeating: 0, count: (height + 1) * (width + 1))

        let strideI = width + 1
        for y in 0..<height {
            var rowSum: Int32 = 0
            let rowOff = y * width
            let wRowOff = y * wpr
            let iRowOff = (y + 1) * strideI
            let prevIRowOff = y * strideI
            for x in 0..<width {
                let v = bits[rowOff + x]
                if v != 0 {
                    words[wRowOff + (x >> 6)] |= (1 as UInt64) << (x & 63)
                    rowSum &+= 1
                }
                integral[iRowOff + x + 1] = integral[prevIRowOff + x + 1] &+ rowSum
            }
        }
        self.words = words
        self.integral = integral
    }

    /// Number of set bits in `[x0, x1) x [y0, y1)` in O(1).
    @inline(__always)
    public func rectSum(x0: Int, y0: Int, x1: Int, y1: Int) -> Int {
        let s = width + 1
        let a = integral[y1 * s + x1]
        let b = integral[y0 * s + x1]
        let c = integral[y1 * s + x0]
        let d = integral[y0 * s + x0]
        return Int(a &- b &- c &+ d)
    }

    /// Bitwise popcount of `(self[sx0..<sx1, sy] & other[rx0..<rx1, ry])` where `len = sx1 - sx0`.
    @inline(__always)
    public static func rowIntersectionCount(
        shot: PackedFloorMask,
        shotY: Int,
        shotX0: Int,
        ref: PackedFloorMask,
        refY: Int,
        refX0: Int,
        length: Int
    ) -> Int {
        guard length > 0 else { return 0 }
        let sBase = shotY * shot.wordsPerRow
        let rBase = refY * ref.wordsPerRow
        var remaining = length
        var sx = shotX0
        var rx = refX0
        var count = 0

        while remaining > 0 {
            let sWordIdx = sx >> 6
            let sBit = sx & 63
            let rWordIdx = rx >> 6
            let rBit = rx & 63

            let chunk = min(remaining, 64)
            let sVal: UInt64
            if sBit == 0 {
                sVal = shot.words[sBase + sWordIdx]
            } else {
                let lo = shot.words[sBase + sWordIdx] >> sBit
                let hi = (sWordIdx + 1 < shot.wordsPerRow) ? (shot.words[sBase + sWordIdx + 1] << (64 - sBit)) : 0
                sVal = lo | hi
            }

            let rVal: UInt64
            if rBit == 0 {
                rVal = ref.words[rBase + rWordIdx]
            } else {
                let lo = ref.words[rBase + rWordIdx] >> rBit
                let hi = (rWordIdx + 1 < ref.wordsPerRow) ? (ref.words[rBase + rWordIdx + 1] << (64 - rBit)) : 0
                rVal = lo | hi
            }

            let mask: UInt64 = chunk == 64 ? ~0 : ((1 as UInt64) << chunk) &- 1
            count &+= (sVal & rVal & mask).nonzeroBitCount
            sx &+= chunk
            rx &+= chunk
            remaining &-= chunk
        }
        return count
    }

    public static func extract(from image: CGImage, targetWidth: Int, normalizedCrop: CGRect? = nil) -> PackedFloorMask {
        let source: CGImage
        if let crop = normalizedCrop {
            let cx = max(0, Int(floor(crop.minX * CGFloat(image.width))))
            let cy = max(0, Int(floor(crop.minY * CGFloat(image.height))))
            let cw = max(1, min(image.width - cx, Int(round(crop.width * CGFloat(image.width)))))
            let ch = max(1, min(image.height - cy, Int(round(crop.height * CGFloat(image.height)))))
            source = image.cropping(to: CGRect(x: cx, y: cy, width: cw, height: ch)) ?? image
        } else {
            source = image
        }

        let targetHeight = max(1, Int(round(Double(targetWidth) * Double(source.height) / Double(source.width))))
        var bytes = [UInt8](repeating: 0, count: targetWidth * targetHeight * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        if let ctx = CGContext(
            data: &bytes,
            width: targetWidth,
            height: targetHeight,
            bitsPerComponent: 8,
            bytesPerRow: targetWidth * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) {
            ctx.interpolationQuality = .medium
            ctx.draw(source, in: CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))
        }

        // Walkable floor on ZZZ Enigma maps is neutral dark gray (lum 40..138, low chroma < 26).
        var bits = [UInt8](repeating: 0, count: targetWidth * targetHeight)
        let count = targetWidth * targetHeight
        for i in 0..<count {
            let o = i << 2
            let r = Int(bytes[o])
            let g = Int(bytes[o + 1])
            let b = Int(bytes[o + 2])
            let maxC = max(r, max(g, b))
            let minC = min(r, min(g, b))
            if maxC - minC < 26 {
                // Integer approx of 0.299R + 0.587G + 0.114B
                let lum = (77 * r + 150 * g + 29 * b) >> 8
                if lum >= 40 && lum <= 138 {
                    bits[i] = 1
                }
            }
        }
        return PackedFloorMask(width: targetWidth, height: targetHeight, bits: bits)
    }
}

/// Precomputed multi-scale floor-mask pyramid for one reference map.
public final class MapPyramid: @unchecked Sendable {
    public let slug: MapSlug
    public let imageWidth: Double
    public let imageHeight: Double
    private let image: CGImage
    private let coarseMasks: [Int: PackedFloorMask]
    private var fineCache: [Int: PackedFloorMask] = [:]
    private let cacheLock = NSLock()

    public static let coarseShotWidth = 104
    public static let fineShotWidth = 240
    /// Normalized top-left crop covering the live ZZZ map viewport (excluding top bar, zoom bar, right Mission panel).
    public static let viewportCrop = CGRect(x: 0.02, y: 0.14, width: 0.67, height: 0.72)
    public static let coarseScaleWidths: [Int] = Array(stride(from: 64, through: 360, by: 10))

    public init(slug: MapSlug, image: CGImage) {
        self.slug = slug
        self.imageWidth = Double(image.width)
        self.imageHeight = Double(image.height)
        self.image = image

        var built: [Int: PackedFloorMask] = [:]
        for w in Self.coarseScaleWidths {
            built[w] = PackedFloorMask.extract(from: image, targetWidth: w)
        }
        self.coarseMasks = built
    }

    func coarseMask(forWidth w: Int) -> PackedFloorMask? {
        coarseMasks[w]
    }

    func fineMask(forWidth w: Int) -> PackedFloorMask {
        let clamped = max(120, min(900, w))
        cacheLock.lock()
        if let existing = fineCache[clamped] {
            cacheLock.unlock()
            return existing
        }
        cacheLock.unlock()

        let built = PackedFloorMask.extract(from: image, targetWidth: clamped)
        cacheLock.lock()
        if fineCache.count > 96 {
            fineCache.removeAll(keepingCapacity: true)
        }
        fineCache[clamped] = built
        cacheLock.unlock()
        return built
    }
}

/// Fast coarse-to-fine bit-packed Dice aligner + warm frame-to-frame tracker + player marker detector.
public final class MapAligner: @unchecked Sendable {
    private var pyramids: [MapSlug: MapPyramid] = [:]
    private let lock = NSLock()

    public init() {}

    public func registerReferenceImage(_ image: CGImage, for slug: MapSlug) {
        let pyramid = MapPyramid(slug: slug, image: image)
        lock.lock()
        pyramids[slug] = pyramid
        lock.unlock()
    }

    public func hasReferenceImage(for slug: MapSlug) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return pyramids[slug] != nil
    }

    private func pyramid(for slug: MapSlug) -> MapPyramid? {
        lock.lock()
        defer { lock.unlock() }
        return pyramids[slug]
    }

    private func allPyramids() -> [MapPyramid] {
        lock.lock()
        defer { lock.unlock() }
        return Array(pyramids.values)
    }

    /// Aligns a captured ZZZ window frame against a known map (or identifies the best map if `hint` is nil).
    /// When `previousTransform` is supplied for the same map, performs an ultra-fast (< 5 ms) local warm track first.
    public func align(
        frame: CGImage,
        mapHint: MapSlug?,
        previousTransform: MapTransform? = nil
    ) -> MapTransform? {
        let t0 = CFAbsoluteTimeGetCurrent()
        let vp = MapPyramid.viewportCrop

        // Fast warm tracking path if we already have a confident lock on the same map.
        if let prev = previousTransform,
           (mapHint == nil || mapHint == prev.mapSlug),
           let pyr = pyramid(for: prev.mapSlug)
        {
            if let warm = warmTrack(frame: frame, pyramid: pyr, previous: prev, startTime: t0),
               warm.confidence >= 0.48
            {
                return warm
            }
        }

        let shotCoarse = PackedFloorMask.extract(
            from: frame,
            targetWidth: MapPyramid.coarseShotWidth,
            normalizedCrop: vp
        )

        let candidates: [MapPyramid]
        if let mapHint, let pyr = pyramid(for: mapHint) {
            candidates = [pyr]
        } else {
            candidates = allPyramids()
        }
        guard !candidates.isEmpty else { return nil }

        struct CoarsePeak {
            let pyramid: MapPyramid
            let scaleW: Int
            let dx: Int
            let dy: Int
            let score: Double
        }

        var topPeaks: [CoarsePeak] = []
        for pyr in candidates {
            if let peak = coarseSearch(shot: shotCoarse, pyramid: pyr) {
                topPeaks.append(CoarsePeak(pyramid: pyr, scaleW: peak.scaleW, dx: peak.dx, dy: peak.dy, score: peak.score))
            }
        }
        topPeaks.sort { $0.score > $1.score }
        guard let bestCoarse = topPeaks.first, bestCoarse.score >= 0.25 else { return nil }

        // Fine refinement at 240px width around the best peak (and runner-up if close).
        let shotFine = PackedFloorMask.extract(
            from: frame,
            targetWidth: MapPyramid.fineShotWidth,
            normalizedCrop: vp
        )
        let ratioToFine = Double(MapPyramid.fineShotWidth) / Double(MapPyramid.coarseShotWidth)

        let peaksToRefine = topPeaks.prefix(2).filter { $0.score >= bestCoarse.score - 0.08 }
        var bestFine: (pyramid: MapPyramid, scaleW: Int, dx: Double, dy: Double, score: Double)?

        for peak in peaksToRefine {
            let estFineW = Int(round(Double(peak.scaleW) * ratioToFine))
            let estFineDx = Int(round(Double(peak.dx) * ratioToFine))
            let estFineDy = Int(round(Double(peak.dy) * ratioToFine))

            if let refined = fineRefine(
                shot: shotFine,
                pyramid: peak.pyramid,
                centerScaleW: estFineW,
                centerDx: estFineDx,
                centerDy: estFineDy,
                scaleSpan: 24,
                scaleStep: 4,
                xyRadius: 10
            ) {
                if bestFine == nil || refined.score > bestFine!.score {
                    bestFine = (peak.pyramid, refined.scaleW, refined.dx, refined.dy, refined.score)
                }
            }
        }

        guard let final = bestFine, final.score >= 0.35 else { return nil }
        return buildTransform(
            frame: frame,
            shotFine: shotFine,
            pyramid: final.pyramid,
            fineScaleW: final.scaleW,
            fineDx: final.dx,
            fineDy: final.dy,
            confidence: final.score,
            startTime: t0
        )
    }

    private func warmTrack(
        frame: CGImage,
        pyramid: MapPyramid,
        previous: MapTransform,
        startTime: CFAbsoluteTime
    ) -> MapTransform? {
        let vp = MapPyramid.viewportCrop
        let shotFine = PackedFloorMask.extract(
            from: frame,
            targetWidth: MapPyramid.fineShotWidth,
            normalizedCrop: vp
        )

        // Invert previous normalized transform into fine mask coordinates.
        let estFineW = Int(round(previous.scaleU * pyramid.imageWidth * Double(shotFine.width) / Double(vp.width)))
        let estFineDx = Int(round((Double(vp.minX) - previous.originU) * Double(shotFine.width) / Double(vp.width)))
        let estFineDy = Int(round((Double(vp.minY) - previous.originV) * Double(shotFine.height) / Double(vp.height)))

        // Step 1: fast translation check at same scale (handles smooth panning in ~1.5 ms)
        if let quick = fineRefine(
            shot: shotFine,
            pyramid: pyramid,
            centerScaleW: estFineW,
            centerDx: estFineDx,
            centerDy: estFineDy,
            scaleSpan: 0,
            scaleStep: 4,
            xyRadius: 18
        ), quick.score >= previous.confidence - 0.05 {
            return buildTransform(
                frame: frame,
                shotFine: shotFine,
                pyramid: pyramid,
                fineScaleW: quick.scaleW,
                fineDx: quick.dx,
                fineDy: quick.dy,
                confidence: quick.score,
                startTime: startTime
            )
        }

        // Step 2: small scale + wider translation window (handles zooming + panning)
        guard let tracked = fineRefine(
            shot: shotFine,
            pyramid: pyramid,
            centerScaleW: estFineW,
            centerDx: estFineDx,
            centerDy: estFineDy,
            scaleSpan: 28,
            scaleStep: 4,
            xyRadius: 22
        ) else {
            return nil
        }

        return buildTransform(
            frame: frame,
            shotFine: shotFine,
            pyramid: pyramid,
            fineScaleW: tracked.scaleW,
            fineDx: tracked.dx,
            fineDy: tracked.dy,
            confidence: tracked.score,
            startTime: startTime
        )
    }

    private func coarseSearch(
        shot: PackedFloorMask,
        pyramid: MapPyramid
    ) -> (scaleW: Int, dx: Int, dy: Int, score: Double)? {
        let sw = shot.width
        let sh = shot.height
        let minOverlapW = sw / 3
        let minOverlapH = sh / 3

        var bestScore = -1.0
        var bestW = 0
        var bestDx = 0
        var bestDy = 0

        for rw in MapPyramid.coarseScaleWidths {
            guard let ref = pyramid.coarseMask(forWidth: rw) else { continue }
            let rh = ref.height
            let minDx = -sw / 2
            let maxDx = rw - sw / 2
            let minDy = -sh / 2
            let maxDy = rh - sh / 2

            var dy = minDy
            while dy <= maxDy {
                let y0 = max(0, -dy)
                let y1 = min(sh, rh - dy)
                if y1 - y0 >= minOverlapH {
                    var dx = minDx
                    while dx <= maxDx {
                        let x0 = max(0, -dx)
                        let x1 = min(sw, rw - dx)
                        let ovW = x1 - x0
                        if ovW >= minOverlapW {
                            let sArea = shot.rectSum(x0: x0, y0: y0, x1: x1, y1: y1)
                            let rArea = ref.rectSum(x0: x0 + dx, y0: y0 + dy, x1: x1 + dx, y1: y1 + dy)
                            if sArea >= 30 && rArea >= 30 {
                                // Upper bound pruning: max possible Dice is 2*min(s,r)/(s+r)
                                let denom = Double(sArea + rArea)
                                let upper = (2.0 * Double(min(sArea, rArea))) / denom
                                if upper > bestScore {
                                    var inter = 0
                                    var y = y0
                                    while y < y1 {
                                        inter &+= PackedFloorMask.rowIntersectionCount(
                                            shot: shot,
                                            shotY: y,
                                            shotX0: x0,
                                            ref: ref,
                                            refY: y + dy,
                                            refX0: x0 + dx,
                                            length: ovW
                                        )
                                        y &+= 2
                                    }
                                    // Compensate for row stride 2
                                    let score = (4.0 * Double(inter)) / denom
                                    if score > bestScore {
                                        bestScore = score
                                        bestW = rw
                                        bestDx = dx
                                        bestDy = dy
                                    }
                                }
                            }
                        }
                        dx &+= 3
                    }
                }
                dy &+= 3
            }
        }

        guard bestScore > 0 else { return nil }
        return (bestW, bestDx, bestDy, min(1.0, bestScore))
    }

    private func fineRefine(
        shot: PackedFloorMask,
        pyramid: MapPyramid,
        centerScaleW: Int,
        centerDx: Int,
        centerDy: Int,
        scaleSpan: Int,
        scaleStep: Int,
        xyRadius: Int
    ) -> (scaleW: Int, dx: Double, dy: Double, score: Double)? {
        let sw = shot.width
        let sh = shot.height
        let minOverlapW = sw / 3
        let minOverlapH = sh / 3

        let scales: [Int]
        if scaleSpan <= 0 {
            scales = [max(120, min(900, centerScaleW))]
        } else {
            let lo = max(120, centerScaleW - scaleSpan)
            let hi = min(900, centerScaleW + scaleSpan)
            scales = Array(stride(from: lo, through: hi, by: max(2, scaleStep)))
        }

        var bestScore = -1.0
        var bestW = centerScaleW
        var bestDx = centerDx
        var bestDy = centerDy

        let baseCenterW = max(1, centerScaleW)

        // Two-pass fine search: stride 2 first, then stride 1 in a 3x3 neighborhood.
        for rw in scales {
            let ref = pyramid.fineMask(forWidth: rw)
            let ratio = Double(rw) / Double(baseCenterW)
            let cDx = Int(round(Double(centerDx) * ratio))
            let cDy = Int(round(Double(centerDy) * ratio))

            var dy = cDy - xyRadius
            while dy <= cDy + xyRadius {
                var dx = cDx - xyRadius
                while dx <= cDx + xyRadius {
                    let s = exactDice(shot: shot, ref: ref, dx: dx, dy: dy, minW: minOverlapW, minH: minOverlapH, rowStep: 2)
                    if s > bestScore {
                        bestScore = s
                        bestW = rw
                        bestDx = dx
                        bestDy = dy
                    }
                    dx &+= 2
                }
                dy &+= 2
            }
        }

        guard bestScore > 0 else { return nil }

        // Exact 1-pixel polish across ±2px and ±2px scale around peak
        var polishScore = -1.0
        var polishW = bestW
        var polishDx = bestDx
        var polishDy = bestDy

        let fineScales = scaleSpan == 0
            ? [bestW]
            : [max(120, bestW - 2), bestW, min(900, bestW + 2)]

        for rw in fineScales {
            let ref = pyramid.fineMask(forWidth: rw)
            let ratio = Double(rw) / Double(max(1, bestW))
            let cDx = Int(round(Double(bestDx) * ratio))
            let cDy = Int(round(Double(bestDy) * ratio))
            for dy in (cDy - 2)...(cDy + 2) {
                for dx in (cDx - 2)...(cDx + 2) {
                    let s = exactDice(shot: shot, ref: ref, dx: dx, dy: dy, minW: minOverlapW, minH: minOverlapH, rowStep: 1)
                    if s > polishScore {
                        polishScore = s
                        polishW = rw
                        polishDx = dx
                        polishDy = dy
                    }
                }
            }
        }

        // Sub-pixel parabolic interpolation on dx and dy
        let ref = pyramid.fineMask(forWidth: polishW)
        let sLeft = exactDice(shot: shot, ref: ref, dx: polishDx - 1, dy: polishDy, minW: minOverlapW, minH: minOverlapH, rowStep: 1)
        let sRight = exactDice(shot: shot, ref: ref, dx: polishDx + 1, dy: polishDy, minW: minOverlapW, minH: minOverlapH, rowStep: 1)
        let sUp = exactDice(shot: shot, ref: ref, dx: polishDx, dy: polishDy - 1, minW: minOverlapW, minH: minOverlapH, rowStep: 1)
        let sDown = exactDice(shot: shot, ref: ref, dx: polishDx, dy: polishDy + 1, minW: minOverlapW, minH: minOverlapH, rowStep: 1)

        let subDx = parabolicOffset(left: sLeft, center: polishScore, right: sRight)
        let subDy = parabolicOffset(left: sUp, center: polishScore, right: sDown)

        return (polishW, Double(polishDx) + subDx, Double(polishDy) + subDy, polishScore)
    }

    @inline(__always)
    private func exactDice(
        shot: PackedFloorMask,
        ref: PackedFloorMask,
        dx: Int,
        dy: Int,
        minW: Int,
        minH: Int,
        rowStep: Int
    ) -> Double {
        let x0 = max(0, -dx)
        let x1 = min(shot.width, ref.width - dx)
        let y0 = max(0, -dy)
        let y1 = min(shot.height, ref.height - dy)
        let ovW = x1 - x0
        guard ovW >= minW, (y1 - y0) >= minH else { return -1 }

        let sArea = shot.rectSum(x0: x0, y0: y0, x1: x1, y1: y1)
        let rArea = ref.rectSum(x0: x0 + dx, y0: y0 + dy, x1: x1 + dx, y1: y1 + dy)
        guard sArea >= 80, rArea >= 80 else { return -1 }

        var inter = 0
        var y = y0
        while y < y1 {
            inter &+= PackedFloorMask.rowIntersectionCount(
                shot: shot,
                shotY: y,
                shotX0: x0,
                ref: ref,
                refY: y + dy,
                refX0: x0 + dx,
                length: ovW
            )
            y &+= rowStep
        }
        return min(1.0, (2.0 * Double(inter * rowStep)) / Double(sArea + rArea))
    }

    @inline(__always)
    private func parabolicOffset(left: Double, center: Double, right: Double) -> Double {
        guard left > 0, right > 0 else { return 0 }
        let denom = left - 2.0 * center + right
        guard abs(denom) > 1e-6 else { return 0 }
        return max(-0.5, min(0.5, 0.5 * (left - right) / denom))
    }

    private func buildTransform(
        frame: CGImage,
        shotFine: PackedFloorMask,
        pyramid: MapPyramid,
        fineScaleW: Int,
        fineDx: Double,
        fineDy: Double,
        confidence: Double,
        startTime: CFAbsoluteTime
    ) -> MapTransform {
        let vp = MapPyramid.viewportCrop
        let refFine = pyramid.fineMask(forWidth: fineScaleW)

        // Normalized [0, 1] scale per 1 reference pixel:
        // rx_fine = rx * (refFine.width / pyramid.imageWidth)
        // sx_fine = rx_fine - fineDx
        // u = vp.minX + (sx_fine / shotFine.width) * vp.width
        let scaleU = (Double(refFine.width) / pyramid.imageWidth) * (Double(vp.width) / Double(shotFine.width))
        let scaleV = (Double(refFine.height) / pyramid.imageHeight) * (Double(vp.height) / Double(shotFine.height))
        let originU = Double(vp.minX) - fineDx * (Double(vp.width) / Double(shotFine.width))
        let originV = Double(vp.minY) - fineDy * (Double(vp.height) / Double(shotFine.height))

        let preliminary = MapTransform(
            mapSlug: pyramid.slug,
            originU: originU,
            originV: originV,
            scaleU: scaleU,
            scaleV: scaleV,
            confidence: confidence,
            playerRefPoint: nil,
            durationMs: 0
        )

        let playerRef = detectPlayerMarker(in: frame, transform: preliminary, pyramid: pyramid)
        let dt = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
        return MapTransform(
            mapSlug: pyramid.slug,
            originU: originU,
            originV: originV,
            scaleU: scaleU,
            scaleV: scaleV,
            confidence: confidence,
            playerRefPoint: playerRef,
            durationMs: dt
        )
    }

    /// Detects the player's warm golden-orange direction cone inside the map viewport
    /// and converts it into reference map coordinates.
    private func detectPlayerMarker(in frame: CGImage, transform: MapTransform, pyramid: MapPyramid) -> CGPoint? {
        let vp = MapPyramid.viewportCrop
        let cx = Int(floor(vp.minX * CGFloat(frame.width)))
        let cy = Int(floor(vp.minY * CGFloat(frame.height)))
        let cw = max(1, Int(round(vp.width * CGFloat(frame.width))))
        let ch = max(1, Int(round(vp.height * CGFloat(frame.height))))
        guard let cropped = frame.cropping(to: CGRect(x: cx, y: cy, width: cw, height: ch)) else { return nil }

        let targetW = 240
        let targetH = max(1, Int(round(Double(targetW) * Double(ch) / Double(cw))))
        var bytes = [UInt8](repeating: 0, count: targetW * targetH * 4)
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &bytes,
            width: targetW,
            height: targetH,
            bitsPerComponent: 8,
            bytesPerRow: targetW * 4,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.interpolationQuality = .low
        ctx.draw(cropped, in: CGRect(x: 0, y: 0, width: targetW, height: targetH))

        var xs: [Double] = []
        var ys: [Double] = []
        for y in 0..<targetH {
            for x in 0..<targetW {
                let o = (y * targetW + x) << 2
                let r = Int(bytes[o])
                let g = Int(bytes[o + 1])
                let b = Int(bytes[o + 2])
                // Warm golden-orange player vision cone: R 180..255, G 110..175, B 20..85, R-G > 35, G-B > 50
                if r >= 180 && g >= 105 && g <= 175 && b <= 85 && (r - g) >= 35 && (g - b) >= 45 {
                    xs.append(Double(x))
                    ys.append(Double(y))
                }
            }
        }

        // Must be a compact cluster (real cone is ~8..120 pixels at 240w)
        guard xs.count >= 6 && xs.count <= 160 else { return nil }
        let meanX = xs.reduce(0, +) / Double(xs.count)
        let meanY = ys.reduce(0, +) / Double(ys.count)
        let maxSpread = zip(xs, ys).map { hypot($0 - meanX, $1 - meanY) }.max() ?? 999
        guard maxSpread < 22 else { return nil }

        let u = Double(vp.minX) + (meanX / Double(targetW)) * Double(vp.width)
        let v = Double(vp.minY) + (meanY / Double(targetH)) * Double(vp.height)
        let refPt = transform.unprojectFromNormalized(u: u, v: v)
        guard refPt.x >= 0 && refPt.x <= pyramid.imageWidth && refPt.y >= 0 && refPt.y <= pyramid.imageHeight else {
            return nil
        }
        return refPt
    }
}
