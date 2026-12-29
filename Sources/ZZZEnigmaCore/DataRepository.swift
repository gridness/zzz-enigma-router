import CoreGraphics
import Foundation
import ImageIO

public enum DataRepositoryError: Error, LocalizedError {
    case bundledDatasetMissing
    case invalidImageData(URL)
    case httpError(Int, URL)

    public var errorDescription: String? {
        switch self {
        case .bundledDatasetMissing:
            return "Bundled enigma-points.json was not found."
        case .invalidImageData(let url):
            return "Could not decode map image from \(url.absoluteString)."
        case .httpError(let code, let url):
            return "HTTP \(code) while fetching \(url.absoluteString)."
        }
    }
}

public actor DataRepository {
    public static let defaultRemoteDatasetURL = URL(
        string: "https://raw.githubusercontent.com/gridness/zzz-enigma-router/main/data/enigma-points.json"
    )!

    public let remoteDatasetURL: URL
    public let cacheDirectory: URL
    private let session: URLSession
    private var memoryImageCache: [MapSlug: CGImage] = [:]

    public init(
        remoteDatasetURL: URL = DataRepository.defaultRemoteDatasetURL,
        cacheDirectory: URL? = nil,
        session: URLSession = .shared
    ) {
        self.remoteDatasetURL = remoteDatasetURL
        self.session = session
        if let cacheDirectory {
            self.cacheDirectory = cacheDirectory
        } else {
            let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.cacheDirectory = base.appendingPathComponent("ZZZEnigmaRouter", isDirectory: true)
        }
    }

    private var cachedDatasetURL: URL {
        cacheDirectory.appendingPathComponent("enigma-points.json")
    }

    private var mapsCacheDirectory: URL {
        cacheDirectory.appendingPathComponent("maps", isDirectory: true)
    }

    public func loadInitialDataset() throws -> EnigmaDataset {
        let bundled = try loadBundledDataset()
        if let cachedData = try? Data(contentsOf: cachedDatasetURL),
           let cached = try? JSONDecoder().decode(EnigmaDataset.self, from: cachedData),
           cached.schemaVersion == bundled.schemaVersion,
           cached.updatedAt >= bundled.updatedAt
        {
            return cached
        }
        return bundled
    }

    public func loadBundledDataset() throws -> EnigmaDataset {
        if let mainURL = Bundle.main.url(forResource: "enigma-points", withExtension: "json"),
           let data = try? Data(contentsOf: mainURL),
           let decoded = try? JSONDecoder().decode(EnigmaDataset.self, from: data)
        {
            return decoded
        }

        let moduleCandidates: [URL?] = [
            Bundle.module.url(forResource: "enigma-points", withExtension: "json"),
            Bundle.module.url(forResource: "enigma-points", withExtension: "json", subdirectory: "Resources")
        ]
        for url in moduleCandidates.compactMap({ $0 }) {
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode(EnigmaDataset.self, from: data)
            {
                return decoded
            }
        }
        throw DataRepositoryError.bundledDatasetMissing
    }

    public func refreshDatasetFromRemote() async throws -> EnigmaDataset {
        var req = URLRequest(url: remoteDatasetURL)
        req.timeoutInterval = 12
        req.cachePolicy = .reloadIgnoringLocalCacheData
        req.setValue("ZZZEnigmaRouter/1.0", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: req)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw DataRepositoryError.httpError(http.statusCode, remoteDatasetURL)
        }
        let decoded = try JSONDecoder().decode(EnigmaDataset.self, from: data)
        try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        try data.write(to: cachedDatasetURL, options: .atomic)
        return decoded
    }

    public func cachedImageFileURL(for slug: MapSlug) -> URL {
        mapsCacheDirectory.appendingPathComponent("\(slug.rawValue).webp")
    }

    public func loadMapImage(for map: MapDefinition, forceRefresh: Bool = false) async throws -> CGImage {
        if !forceRefresh, let mem = memoryImageCache[map.slug] {
            return mem
        }

        let localURL = cachedImageFileURL(for: map.slug)
        if !forceRefresh, let localData = try? Data(contentsOf: localURL), let cg = Self.decodeImage(localData) {
            memoryImageCache[map.slug] = cg
            return cg
        }

        guard let url = URL(string: map.imageURL) else {
            throw DataRepositoryError.invalidImageData(localURL)
        }

        var req = URLRequest(url: url)
        req.timeoutInterval = 20
        req.setValue("ZZZEnigmaRouter/1.0", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: req)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw DataRepositoryError.httpError(http.statusCode, url)
        }
        guard let cg = Self.decodeImage(data) else {
            throw DataRepositoryError.invalidImageData(url)
        }

        try? FileManager.default.createDirectory(at: mapsCacheDirectory, withIntermediateDirectories: true)
        try? data.write(to: localURL, options: .atomic)
        memoryImageCache[map.slug] = cg
        return cg
    }

    public func preloadLocalImage(_ image: CGImage, for slug: MapSlug) {
        memoryImageCache[slug] = image
    }

    public static func decodeImage(_ data: Data) -> CGImage? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(src, 0, nil)
    }

    public static func loadImage(fromFileURL url: URL) -> CGImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(src, 0, nil)
    }
}
