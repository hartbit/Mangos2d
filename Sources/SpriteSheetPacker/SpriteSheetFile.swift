import Foundation

/// The JSON file that describes a sprite sheet, in the "JSON Hash" format that `SpriteFrameCache` reads.
struct SpriteSheetFile: Codable {
    struct Size: Codable, Equatable {
        var w: Int
        var h: Int
    }

    struct Rect: Codable, Equatable {
        var x: Int
        var y: Int
        var w: Int
        var h: Int
    }

    struct Frame: Codable {
        /// The place in the sheet. Its width and height are those of the sprite before its rotation.
        var frame: Rect
        /// Whether the sprite is rotated by 90 degrees clockwise in the sheet.
        var rotated: Bool
        var trimmed: Bool
        /// The part of the original image that is in the sheet.
        var spriteSourceSize: Rect
        /// The size of the original image.
        var sourceSize: Size
    }

    struct Metadata: Codable {
        var image: String
        var size: Size
        var scale: String
        /// The file names of the other sheets, when the sprites don't fit in one. Only in the first.
        var relatedMultiPacks: [String]?

        enum CodingKeys: String, CodingKey {
            case image, size, scale
            case relatedMultiPacks = "related_multi_packs"
        }
    }

    var frames: [String: Frame]
    var meta: Metadata

    func write(to url: URL) throws {
        let encoder = JSONEncoder()
        // Sorted, so that packing the same images twice gives the same file.
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(self).write(to: url, options: .atomic)
    }
}
