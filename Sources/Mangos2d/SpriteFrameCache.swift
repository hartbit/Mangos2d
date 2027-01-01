import SystemPackage
import Foundation

/// A main-actor cache for managing sprite frame resources in the Mangos2d engine.
///
/// `SpriteFrameCache` provides centralized sprite frame management with strong references
/// to keep sprite frame metadata alive. This enables reliable preloading and management
/// of sprite sheets without requiring immediate sprite creation.
///
/// The cache uses strong references to stored sprite frames, meaning sprite frames will
/// remain available until explicitly removed from the cache.
///
/// ## Usage
/// ```swift
/// // Load and cache sprite frames from a sprite sheet
/// let spriteSheet = SpriteFrameCache.shared.addSpriteFrames(fromSheetAtPath: "characters.json")
///
/// // Retrieve a cached sprite frame
/// if let spriteFrame = SpriteFrameCache.shared.spriteFrame(forKey: "player_idle") {
///     let sprite = SpriteNode(spriteFrame: spriteFrame)
/// }
///
/// // Add a sprite frame with a custom key
/// SpriteFrameCache.shared.addSpriteFrame(mySpriteFrame, forKey: "custom_key")
///
/// // Remove sprite frames when done
/// SpriteFrameCache.shared.removeSpriteFrames(fromSheet: spriteSheet)
/// ```
@MainActor
public final class SpriteFrameCache {
    /// The shared singleton instance of the sprite frame cache.
    public static let shared = SpriteFrameCache()

    private var spriteFrames: [String: SpriteFrameEntry] = [:]
    private var loadedSpriteSheets: [String: [String]] = [:]

    private init() {}
}

public extension SpriteFrameCache {
    /// Adds an existing `SpriteFrame` to the cache with the specified `name`. If a sprite is already cached
    /// with the name, it will be replaced.
    /// - Parameters:
    ///   - spriteFrame: The sprite frame to cache.
    ///   - name: The unique identifier for the cached sprite frame.
    func addSpriteFrame(_ spriteFrame: SpriteFrame, withName name: String) {
        spriteFrames[name] = SpriteFrameEntry(spriteFrame: spriteFrame, spriteSheetPath: nil)
    }

    /// Retrieves a cached `SpriteFrame` by its name.
    /// - Parameter name: The name of the requested `SpriteFrame`.
    /// - Returns: The cached `SpriteFrame`, or `nil` if none is found.
    func spriteFrame(named name: String) -> SpriteFrame? {
        return spriteFrames[name]?.spriteFrame
    }

    /// Removes a specific a `SpriteFrame` from the cache by its name.
    /// - Parameter name: The name of the `SpriteFrame` to remove.
    /// - Returns: The `SpriteFrame` that was removed, or `nil` if the name was not present in the cache.
    @discardableResult func removeSpriteFrame(named name: String) -> SpriteFrame? {
        guard let entry = spriteFrames.removeValue(forKey: name) else {
            return nil
        }

        // If we remove even one frame loaded by a sprite sheet, we must register the sheet as unloaded.
        if let spriteSheetPath = entry.spriteSheetPath {
            loadedSpriteSheets.removeValue(forKey: spriteSheetPath)
        }

        return entry.spriteFrame
    }

    #if DEBUG
    /// Returns the name of a sprite frame in the cache by matching its texture and frame rect.
    func name(of spriteFrame: SpriteFrame) -> String? {
        for (name, entry) in spriteFrames {
            let cached = entry.spriteFrame
            if cached.texture === spriteFrame.texture && cached.frame == spriteFrame.frame {
                return name
            }
        }
        return nil
    }
    #endif

    /// Removes all sprite frames from the cache.
    func removeAllSpriteFrames() {
        spriteFrames.removeAll()
        loadedSpriteSheets.removeAll()
    }

    /// Loads a sprite sheet from its path and adds all its frames to the cache.
    ///
    /// Multi-pack sheets (TexturePacker's `--multipack`) are loaded from the path of their first part:
    /// its `related_multi_packs` metadata lists the other parts, which are loaded along with it. All
    /// the parts' frames are registered under `path`, so they are unloaded together by
    /// `removeSpriteFrames(fromSheetAtPath:all:)`.
    /// - Parameters:
    ///     - path: The path to the sprite sheet definition file (the first part of a multi-pack sheet).
    ///     - force: Whether to force loading of the sheet if it was already previous loaded. This can
    ///     be useful in cases where a frame with the same name overwrote a frame from the sheet.
    /// - Throws: An ``AssetError`` if a file of the sheet is missing or invalid, in which case no frame is added.
    func addSpriteFrames(fromSheetAtPath path: String, force: Bool = false) throws {
        guard force || loadedSpriteSheets[path] == nil else {
            return
        }

        let resolved = resolveAssetPath(path)
        let directory = FilePath(resolved.path).removingLastComponent()

        let definition = try loadSpriteSheet(at: resolved.path)
        // The related parts are listed by file name, already resolved for the same scale variant.
        let relatedDefinitions = try (definition.meta.relatedMultiPacks ?? []).map {
            try loadSpriteSheet(at: directory.appending($0).string)
        }

        loadedSpriteSheets[path] = ([definition] + relatedDefinitions).flatMap {
            registerSpriteFrames(from: $0, in: directory, scaleFactor: resolved.scaleFactor, sheetPath: path)
        }
    }

    /// Removes all sprite frames that were previously added from the specified sprite sheet.
    /// - Parameters:
    ///     - path: The path to the sprite sheet definition file.
    ///     - all: Whether to remove sprites that share a name with a sprite from the sheet,
    ///     even if they come from another sheet or were added manually.
    func removeSpriteFrames(fromSheetAtPath path: String, all: Bool = false) {
        guard let names = loadedSpriteSheets[path] else {
            return
        }

        for name in names {
            if let entry = spriteFrames[name], all || entry.spriteSheetPath == path {
                spriteFrames.removeValue(forKey: name)
            }
        }

        loadedSpriteSheets.removeValue(forKey: path)
    }
}

private extension SpriteFrameCache {
    /// Loads a single sprite sheet file, and checks that its image exists.
    func loadSpriteSheet(at path: String) throws -> SpriteSheet {
        return try loadingAsset(at: path) {
            let definition = try decoder.decode(SpriteSheet.self, from: sdl.loadFile(at: path))
            // The image is only loaded once a frame is used, which is too late to handle an error.
            let imagePath = FilePath(path).removingLastComponent().appending(definition.meta.image).string
            guard sdl.getPathInfo(at: imagePath) != nil else {
                throw AssetError(path: path, reason: "the image \(imagePath) doesn't exist")
            }
            return definition
        }
    }

    /// Adds the frames of a single sprite sheet file (one texture) to the cache and returns their names.
    func registerSpriteFrames(
        from definition: SpriteSheet,
        in directory: FilePath,
        scaleFactor: Int,
        sheetPath: String
    ) -> [String] {
        let texturePath = directory.appending(definition.meta.image).string

        for (name, sprite) in definition.frames {
            // TexturePacker stores frame dimensions in original (unrotated) space.
            // For rotated sprites, swap width/height to get actual atlas coordinates.
            let frame = sprite.rotated
                ? Rect(x: sprite.frame.x, y: sprite.frame.y, width: sprite.frame.height, height: sprite.frame.width)
                : sprite.frame

            let spriteFrame = SpriteFrame(
                texturePath: texturePath,
                frame: frame,
                rotated: sprite.rotated,
                offset: Point(x: sprite.spriteSourceSize.x, y: sprite.spriteSourceSize.y),
                originalSize: sprite.sourceSize,
                contentScaleFactor: scaleFactor
            )
            spriteFrames[name] = SpriteFrameEntry(spriteFrame: spriteFrame, spriteSheetPath: sheetPath)
        }

        return Array(definition.frames.keys)
    }
}

private let decoder = JSONDecoder()

private struct SpriteSheet: Decodable {
    struct Metadata: Decodable {
        let image: String
        let scale: String
        /// The file names of the other parts of a multi-pack sheet, listed in its first part.
        let relatedMultiPacks: [String]?

        enum CodingKeys: String, CodingKey {
            case image
            case scale
            case relatedMultiPacks = "related_multi_packs"
        }
    }

    struct Sprite: Decodable {
        let frame: Rect
        let rotated: Bool
        let spriteSourceSize: Point
        let sourceSize: Size
    }

    let meta: Metadata
    let frames: [String: Sprite]
}

private struct SpriteFrameEntry {
    let spriteFrame: SpriteFrame
    let spriteSheetPath: String?
}
