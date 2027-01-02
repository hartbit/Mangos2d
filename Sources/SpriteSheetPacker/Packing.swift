import Foundation

/// An image file of the input folder.
struct SourceImage {
    /// The name of its sprite frame: its path in the folder, without the extension.
    var name: String
    var image: Image
}

/// An image that is ready to be packed.
private struct Sprite {
    var name: String
    /// The image without its transparent borders.
    var image: Image
    /// The part of the original image that `image` contains.
    var visibleRect: PixelRect
    var originalSize: PixelSize
}

/// How many times the edge pixels of a sprite are repeated around it. SDL smooths textures, so drawing the
/// edge of a sprite also reads the pixels next to it.
private let border = 1
/// The space between two sprites, without their borders.
private let gap = 2

private let imageExtensions: Set = ["png", "jpg", "jpeg", "bmp", "gif", "tga", "qoi"]

/// Packs a folder of images into sprite sheets, and writes them.
/// - Parameter log: Called with each message to show.
func packSprites(_ options: Options, log: (String) -> Void) throws {
    let input = options.input.path(percentEncoded: false)
    let output = options.output.path(percentEncoded: false)
    guard !(output.withTrailingSlash).hasPrefix(input.withTrailingSlash) else {
        throw PackError("the sprite sheets can't be written inside the folder of images")
    }

    // Before packing, to fail early if the command is missing.
    let webPEncoder = options.format == .webp ? try WebPEncoder() : nil
    let images = try loadImages(in: options.input, log: log)
    try FileManager.default.createDirectory(at: options.output, withIntermediateDirectories: true)

    for scale in options.scales {
        let sprites = images.map { Sprite($0, scale: scale, sourceScale: options.scales.last!) }
        let groups = groupIdenticalSprites(sprites)
        // Only at the scale that the images are drawn for. Shrinking can make more sprites identical, when they
        // only differ in small details, but those aren't copies.
        if scale == options.scales.last {
            for group in groups where group.count > 1 {
                let names = group.map { "\"\($0.name)\"" }.joined(separator: ", ")
                log("Warning: these sprites are identical, so they share one place in the sheet: \(names)")
            }
        }
        try writeSheets(of: groups, scale: scale, options: options, log: log) { sheet, url in
            switch options.format {
            case .png: try sheet.writePNG(to: url)
            case .png8: try IndexedImage(sheet).writePNG(to: url)
            case .webp: try webPEncoder!.write(sheet, to: url)
            }
        }
    }
}

/// Groups the sprites that have the same pixels without their transparent borders. Most groups have one sprite.
private func groupIdenticalSprites(_ sprites: [Sprite]) -> [[Sprite]] {
    var groups: [[Sprite]] = []
    // Only compares images of the same size, as comparing pixels is slow.
    var groupsBySize: [PixelSize: [Int]] = [:]
    for sprite in sprites {
        let candidates = groupsBySize[sprite.image.size, default: []]
        if let group = candidates.first(where: { groups[$0][0].image == sprite.image }) {
            groups[group].append(sprite)
        } else {
            groupsBySize[sprite.image.size, default: []].append(groups.count)
            groups.append([sprite])
        }
    }
    return groups
}

/// Loads the images of a folder and its subfolders, sorted by name.
func loadImages(in folder: URL, log: (String) -> Void) throws -> [SourceImage] {
    let path = folder.path(percentEncoded: false)
    var isDirectory: ObjCBool = false
    guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue else {
        throw PackError("\(path) isn't a folder")
    }

    var files: [String: String] = [:]
    for file in try FileManager.default.subpathsOfDirectory(atPath: path).sorted() {
        let url = folder.appending(path: file)
        let isHidden = file.split(separator: "/").contains { $0.hasPrefix(".") }
        guard !isHidden, !url.isDirectory else { continue }
        guard imageExtensions.contains(url.pathExtension.lowercased()) else {
            log("Ignored \(file), which isn't a supported image")
            continue
        }
        let name = String(file.dropLast(url.pathExtension.count + 1))
        if let other = files.updateValue(file, forKey: name) {
            throw PackError("\(other) and \(file) would both be named \"\(name)\"")
        }
    }
    guard !files.isEmpty else { throw PackError("\(path) doesn't contain any images") }

    return try files.sorted { $0.key < $1.key }.map { name, file in
        SourceImage(name: name, image: try Image(contentsOf: folder.appending(path: file)))
    }
}

/// - Parameters:
///   - groups: The sprites to pack, grouped by image. Each image is stored once.
///   - writeImage: Writes the image of a sheet to a file.
private func writeSheets(
    of groups: [[Sprite]],
    scale: Int,
    options: Options,
    log: (String) -> Void,
    writeImage: (Image, URL) throws -> Void
) throws {
    let sizes = groups.map { group in
        let size = group[0].image.size
        return PixelSize(width: size.width + 2 * border, height: size.height + 2 * border)
    }
    for (group, size) in zip(groups, sizes) where max(size.width, size.height) > options.maxSize {
        throw PackError("""
            \(group[0].name) is too large at scale \(scale): with its border, it takes \(size.width)x\(size.height) \
            pixels, and the maximum size of a sheet is \(options.maxSize)
            """)
    }

    let layouts = SheetLayout.sheets(for: sizes, gap: gap, maxSize: options.maxSize)
    let names = SheetNames(base: options.input.lastPathComponent, scale: scale)
    let related = (1..<layouts.count).map { names.file(part: $0, extension: "json") }

    // `Game-1` is also what the sheets of a folder with that name are called.
    for part in 1..<layouts.count {
        let folder = options.input.deletingLastPathComponent().appending(path: names.name(part: part))
        if folder.isDirectory {
            throw PackError("""
                \(names.base) needs \(layouts.count) sheets, but one would have the same name as those of the \
                \(names.name(part: part)) folder. Rename that folder.
                """)
        }
    }

    let imageExtension = options.format.fileExtension
    try removeUnusedFiles(
        names: names,
        partCount: layouts.count,
        imageExtension: imageExtension,
        in: options.output
    )

    // The first part goes last, as it refers to the others.
    for (part, layout) in layouts.enumerated().reversed() {
        let imageName = names.file(part: part, extension: imageExtension)
        let (sheet, frames) = draw(layout, groups: groups)
        try writeImage(sheet, options.output.appending(path: imageName))

        let file = SpriteSheetFile(
            frames: frames,
            meta: SpriteSheetFile.Metadata(
                image: imageName,
                size: SpriteSheetFile.Size(w: layout.size.width, h: layout.size.height),
                scale: "\(scale)",
                relatedMultiPacks: part == 0 && !related.isEmpty ? related : nil
            )
        )
        try file.write(to: options.output.appending(path: names.file(part: part, extension: "json")))
    }

    for (part, layout) in layouts.enumerated() {
        let count = layout.placements.reduce(0) { $0 + groups[$1.sprite].count }
        log("""
            \(names.file(part: part, extension: imageExtension)): \(count) \(count == 1 ? "sprite" : "sprites"), \
            \(layout.size.width)x\(layout.size.height)
            """)
    }
}

private func draw(_ layout: SheetLayout, groups: [[Sprite]]) -> (Image, [String: SpriteSheetFile.Frame]) {
    var sheet = Image(size: layout.size)
    var frames: [String: SpriteSheetFile.Frame] = [:]

    for placement in layout.placements {
        let group = groups[placement.sprite]
        let image = group[0].image
        let x = placement.rect.x + border
        let y = placement.rect.y + border
        sheet.draw(placement.rotated ? image.rotatedClockwise() : image, x: x, y: y, border: border)

        let size = image.size
        for sprite in group {
            frames[sprite.name] = SpriteSheetFile.Frame(
                frame: SpriteSheetFile.Rect(x: x, y: y, w: size.width, h: size.height),
                rotated: placement.rotated,
                trimmed: size != sprite.originalSize,
                spriteSourceSize: SpriteSheetFile.Rect(
                    x: sprite.visibleRect.x,
                    y: sprite.visibleRect.y,
                    w: size.width,
                    h: size.height
                ),
                sourceSize: SpriteSheetFile.Size(w: sprite.originalSize.width, h: sprite.originalSize.height)
            )
        }
    }
    return (sheet, frames)
}

/// Deletes the files that an earlier run wrote, and that this one won't replace: the sheets that aren't needed now
/// that there are fewer, and the images with another extension.
private func removeUnusedFiles(names: SheetNames, partCount: Int, imageExtension: String, in folder: URL) throws {
    let first = folder.appending(path: names.file(part: 0, extension: "json"))
    guard let data = try? Data(contentsOf: first),
          let previous = try? JSONDecoder().decode(SpriteSheetFile.self, from: data)
    else { return }

    let previousExtension = SheetFormat.allCases.map(\.fileExtension).first {
        previous.meta.image == names.file(part: 0, extension: $0)
    }
    let previousParts = previous.meta.relatedMultiPacks ?? []
    for part in 0...previousParts.count
    where part == 0 || previousParts.contains(names.file(part: part, extension: "json")) {
        var unused: [String] = []
        if part >= partCount {
            unused.append("json")
        }
        if let previousExtension, part >= partCount || previousExtension != imageExtension {
            unused.append(previousExtension)
        }
        for fileExtension in unused {
            let file = folder.appending(path: names.file(part: part, extension: fileExtension))
            if FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) {
                try FileManager.default.removeItem(at: file)
            }
        }
    }
}

/// Names the files of a sprite sheet: `Game@2x.json`, then `Game-1@2x.json` and so on for the other parts.
private struct SheetNames {
    let base: String
    let scale: Int

    func name(part: Int) -> String {
        return part == 0 ? base : "\(base)-\(part)"
    }

    func file(part: Int, extension fileExtension: String) -> String {
        return name(part: part) + (scale == 1 ? "" : "@\(scale)x") + "." + fileExtension
    }
}

private extension Sprite {
    init(_ source: SourceImage, scale: Int, sourceScale: Int) {
        func scaled(_ length: Int) -> Int {
            // Rounds to the nearest pixel.
            return max(1, (length * scale * 2 + sourceScale) / (sourceScale * 2))
        }

        let size = source.image.size
        let image = source.image.shrunk(to: PixelSize(width: scaled(size.width), height: scaled(size.height)))
        name = source.name
        originalSize = image.size
        visibleRect = image.visibleRect
        self.image = image.cropped(to: visibleRect)
    }
}

private extension URL {
    var isDirectory: Bool {
        return (try? resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
    }
}

private extension String {
    var withTrailingSlash: String { hasSuffix("/") ? self : self + "/" }
}
