import CoreGraphics
import Foundation

public enum RoutePlanner {
    /// Computes clean, uncrossed Boss & Elite sweep routes grouped by map zone.
    /// If `anchorPoint` is provided (e.g. player marker in ref coords), the zone containing it starts near that anchor.
    public static func buildRoutes(
        for map: MapDefinition,
        enabledCategories: Set<EnemyCategory>,
        bossesOnly: Bool = false,
        anchorPoint: CGPoint? = nil
    ) -> [ZoneRoute] {
        let filtered = map.points.filter { point in
            if bossesOnly && !point.category.isBoss { return false }
            return enabledCategories.contains(point.category)
        }

        return map.zones.compactMap { zone in
            let zonePoints = filtered.filter { $0.zone == zone.id }
            guard !zonePoints.isEmpty else { return nil }

            let zoneAnchor: CGPoint? = {
                guard let anchorPoint else { return nil }
                if anchorPoint.x >= zone.minX - 60 && anchorPoint.x <= zone.maxX + 60 {
                    return anchorPoint
                }
                return nil
            }()

            let ordered = optimizeOpenPath(points: zonePoints, anchor: zoneAnchor)
            var stops: [RouteStop] = []
            stops.reserveCapacity(ordered.count)
            for (idx, pt) in ordered.enumerated() {
                let prevDist: Double
                if idx == 0 {
                    prevDist = zoneAnchor.map { dist(pt, $0) } ?? 0
                } else {
                    prevDist = dist(ordered[idx - 1], pt)
                }
                stops.append(RouteStop(order: idx + 1, point: pt, distanceFromPrev: prevDist))
            }
            return ZoneRoute(zone: zone, stops: stops)
        }
    }

    private static func optimizeOpenPath(points: [EnemyPoint], anchor: CGPoint?) -> [EnemyPoint] {
        guard points.count > 2 else {
            if let anchor, points.count == 2 {
                return dist(points[0], anchor) <= dist(points[1], anchor) ? points : [points[1], points[0]]
            }
            return points.sorted { ($0.y, $0.x) < ($1.y, $1.x) }
        }

        let startIndices: [Int]
        if let anchor {
            // Start from the closest enemy to the player (or top 2 closest for better global 2-opt)
            let ranked = points.indices.sorted { dist(points[$0], anchor) < dist(points[$1], anchor) }
            startIndices = Array(ranked.prefix(min(3, ranked.count)))
        } else {
            // Try every starting node (n <= 32, so trivially fast < 0.2 ms)
            startIndices = Array(points.indices)
        }

        var bestPath: [Int] = []
        var bestCost = Double.infinity

        for start in startIndices {
            var path = nearestNeighbor(points: points, startIndex: start)
            twoOptImprove(points: points, path: &path, keepStartFixed: anchor != nil)
            let cost = pathCost(points: points, path: path, anchor: anchor)
            if cost < bestCost {
                bestCost = cost
                bestPath = path
            }
        }

        // Consistent orientation when unanchored: start from northernmost endpoint (smaller y)
        if anchor == nil, let first = bestPath.first, let last = bestPath.last {
            if points[first].y > points[last].y {
                bestPath.reverse()
            }
        }

        return bestPath.map { points[$0] }
    }

    private static func nearestNeighbor(points: [EnemyPoint], startIndex: Int) -> [Int] {
        var visited = [Bool](repeating: false, count: points.count)
        var order: [Int] = [startIndex]
        order.reserveCapacity(points.count)
        visited[startIndex] = true

        while order.count < points.count {
            let current = order[order.count - 1]
            var nextIdx = -1
            var bestScore = Double.infinity
            for i in 0..<points.count where !visited[i] {
                var d = dist(points[current], points[i])
                // Slight tie-breaker preference for bosses when equidistant
                if points[i].category.isBoss {
                    d *= 0.96
                }
                if d < bestScore {
                    bestScore = d
                    nextIdx = i
                }
            }
            visited[nextIdx] = true
            order.append(nextIdx)
        }
        return order
    }

    private static func twoOptImprove(points: [EnemyPoint], path: inout [Int], keepStartFixed: Bool) {
        let n = path.count
        guard n >= 4 else { return }
        let minI = keepStartFixed ? 1 : 0
        var improved = true
        var passes = 0

        while improved && passes < 40 {
            improved = false
            passes += 1
            for i in minI..<(n - 2) {
                for j in (i + 1)..<(n - 1) {
                    let delta: Double
                    if i == 0 {
                        // Reversing prefix [0...j] connects 0 to j+1
                        let oldEdge = dist(points[path[j]], points[path[j + 1]])
                        let newEdge = dist(points[path[0]], points[path[j + 1]])
                        delta = newEdge - oldEdge
                    } else {
                        let a = points[path[i - 1]]
                        let b = points[path[i]]
                        let c = points[path[j]]
                        let d = points[path[j + 1]]
                        delta = (dist(a, c) + dist(b, d)) - (dist(a, b) + dist(c, d))
                    }
                    if delta < -1e-6 {
                        path[i...j].reverse()
                        improved = true
                    }
                }
                // Also test reversing suffix [i...(n-1)]
                if i > 0 {
                    let a = points[path[i - 1]]
                    let b = points[path[i]]
                    let last = points[path[n - 1]]
                    if dist(a, last) < dist(a, b) - 1e-6 {
                        path[i..<n].reverse()
                        improved = true
                    }
                }
            }
        }
    }

    private static func pathCost(points: [EnemyPoint], path: [Int], anchor: CGPoint?) -> Double {
        guard !path.isEmpty else { return 0 }
        var total = anchor.map { dist(points[path[0]], $0) } ?? 0
        for i in 1..<path.count {
            total += dist(points[path[i - 1]], points[path[i]])
        }
        return total
    }

    private static func dist(_ a: EnemyPoint, _ b: EnemyPoint) -> Double {
        hypot(a.x - b.x, a.y - b.y)
    }

    private static func dist(_ a: EnemyPoint, _ b: CGPoint) -> Double {
        hypot(a.x - b.x, a.y - b.y)
    }
}
