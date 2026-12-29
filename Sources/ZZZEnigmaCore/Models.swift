import CoreGraphics
import Foundation

public enum MapSlug: String, Codable, CaseIterable, Identifiable, Sendable {
    case janus
    case suburbs
    case darkwater

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .janus: return "Janus Illusion"
        case .suburbs: return "Suburbs Illusion"
        case .darkwater: return "Darkwater Research Center"
        }
    }
}

public enum EnemyCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case boss = "boss"
    case bossCacophony = "boss-cacophony"
    case bossSpecial = "boss-special"
    case elite = "elite"
    case eliteCacophony = "elite-cacophony"

    public var id: String { rawValue }

    public var isBoss: Bool {
        switch self {
        case .boss, .bossCacophony, .bossSpecial: return true
        case .elite, .eliteCacophony: return false
        }
    }

    public var isCacophony: Bool {
        self == .bossCacophony || self == .eliteCacophony
    }

    public var displayName: String {
        switch self {
        case .boss: return "Boss"
        case .bossCacophony: return "Cacophony Boss"
        case .bossSpecial: return "Special Boss"
        case .elite: return "Elite"
        case .eliteCacophony: return "Cacophony Elite"
        }
    }

    public var shortCode: String {
        switch self {
        case .boss: return "B"
        case .bossCacophony: return "CB"
        case .bossSpecial: return "SB"
        case .elite: return "E"
        case .eliteCacophony: return "CE"
        }
    }

    /// Lower number = higher target priority.
    public var priority: Int {
        switch self {
        case .bossSpecial: return 0
        case .boss: return 1
        case .bossCacophony: return 2
        case .elite: return 3
        case .eliteCacophony: return 4
        }
    }
}

public enum EnemyModifier: String, Codable, Sendable {
    case up
    case down

    public var shortSymbol: String {
        switch self {
        case .up: return "↑B"
        case .down: return "↓E"
        }
    }

    public var hint: String {
        switch self {
        case .up: return "May become Boss"
        case .down: return "May drop to Elite"
        }
    }
}

public struct EnemyPoint: Codable, Identifiable, Hashable, Sendable {
    public let id: Int
    public let x: Double
    public let y: Double
    public let category: EnemyCategory
    public let floor: String?
    public let modifier: EnemyModifier?
    public let conditional: Bool
    public let zone: String

    public init(
        id: Int,
        x: Double,
        y: Double,
        category: EnemyCategory,
        floor: String? = nil,
        modifier: EnemyModifier? = nil,
        conditional: Bool = false,
        zone: String = "main"
    ) {
        self.id = id
        self.x = x
        self.y = y
        self.category = category
        self.floor = floor
        self.modifier = modifier
        self.conditional = conditional
        self.zone = zone
    }

    public var floorLabel: String? {
        guard let floor, !floor.isEmpty else { return nil }
        if floor.hasPrefix("-") {
            return "B\(floor.dropFirst())"
        }
        return "F\(floor)"
    }

    public var compactTag: String? {
        var parts: [String] = []
        if let f = floorLabel { parts.append(f) }
        if let m = modifier { parts.append(m.shortSymbol) }
        if conditional { parts.append("?") }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    public var detailSubtitle: String {
        var parts: [String] = [category.displayName]
        if let f = floorLabel { parts.append("Floor \(f)") }
        if let m = modifier { parts.append(m.hint) }
        if conditional { parts.append("Not always there") }
        return parts.joined(separator: " · ")
    }
}

public struct MapZone: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let minX: Double
    public let maxX: Double

    public init(id: String, name: String, minX: Double, maxX: Double) {
        self.id = id
        self.name = name
        self.minX = minX
        self.maxX = maxX
    }
}

public struct MapDefinition: Codable, Identifiable, Hashable, Sendable {
    public let slug: MapSlug
    public let name: String
    public let imageURL: String
    public let width: Double
    public let height: Double
    public let version: String
    public let ocrKeywords: [String]
    public let zones: [MapZone]
    public let points: [EnemyPoint]

    public var id: MapSlug { slug }
}

public struct DatasetSource: Codable, Hashable, Sendable {
    public let name: String
    public let url: String
    public let author: String
    public let album: String
}

public struct EnigmaDataset: Codable, Hashable, Sendable {
    public let schemaVersion: Int
    public let updatedAt: String
    public let source: DatasetSource
    public let maps: [MapDefinition]

    public func map(for slug: MapSlug) -> MapDefinition? {
        maps.first { $0.slug == slug }
    }
}

/// Maps reference map pixel coordinates `(rx, ry)` into normalized `[0, 1]` window coordinates `(u, v)` (top-left origin).
public struct MapTransform: Equatable, Sendable {
    public let mapSlug: MapSlug
    public let originU: Double
    public let originV: Double
    public let scaleU: Double
    public let scaleV: Double
    public let confidence: Double
    public let playerRefPoint: CGPoint?
    public let durationMs: Double

    public init(
        mapSlug: MapSlug,
        originU: Double,
        originV: Double,
        scaleU: Double,
        scaleV: Double,
        confidence: Double,
        playerRefPoint: CGPoint? = nil,
        durationMs: Double = 0
    ) {
        self.mapSlug = mapSlug
        self.originU = originU
        self.originV = originV
        self.scaleU = scaleU
        self.scaleV = scaleV
        self.confidence = confidence
        self.playerRefPoint = playerRefPoint
        self.durationMs = durationMs
    }

    /// Projects a reference map pixel coordinate `(rx, ry)` to normalized `[0, 1]` window coordinates (top-left origin).
    public func projectToNormalized(refX: Double, refY: Double) -> CGPoint {
        CGPoint(
            x: originU + refX * scaleU,
            y: originV + refY * scaleV
        )
    }

    /// Converts a normalized `[0, 1]` window coordinate back into reference map pixel coordinates.
    public func unprojectFromNormalized(u: Double, v: Double) -> CGPoint {
        CGPoint(
            x: (u - originU) / max(scaleU, 1e-9),
            y: (v - originV) / max(scaleV, 1e-9)
        )
    }
}

public struct RouteStop: Identifiable, Hashable, Sendable {
    public let order: Int
    public let point: EnemyPoint
    public let distanceFromPrev: Double

    public var id: Int { point.id }

    public init(order: Int, point: EnemyPoint, distanceFromPrev: Double) {
        self.order = order
        self.point = point
        self.distanceFromPrev = distanceFromPrev
    }
}

public struct ZoneRoute: Identifiable, Hashable, Sendable {
    public let zone: MapZone
    public let stops: [RouteStop]

    public var id: String { zone.id }

    public init(zone: MapZone, stops: [RouteStop]) {
        self.zone = zone
        self.stops = stops
    }
}

public struct MapDetectionResult: Equatable, Sendable {
    public let isMapOpen: Bool
    public let detectedMap: MapSlug?
    public let matchedChromeTokens: [String]
    public let matchedMapTokens: [String]
    public let durationMs: Double

    public init(
        isMapOpen: Bool,
        detectedMap: MapSlug?,
        matchedChromeTokens: [String],
        matchedMapTokens: [String],
        durationMs: Double
    ) {
        self.isMapOpen = isMapOpen
        self.detectedMap = detectedMap
        self.matchedChromeTokens = matchedChromeTokens
        self.matchedMapTokens = matchedMapTokens
        self.durationMs = durationMs
    }
}
