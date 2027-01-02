import Foundation

/// The format of the image files of the sheets. The raw value is its name on the command line.
enum SheetFormat: String, CaseIterable {
    /// Keeps every pixel as it is.
    case png
    /// PNG with at most 256 colours for each sheet. It makes smaller files, and uses less memory.
    case png8
    /// Makes much smaller files, with small changes to the colours.
    case webp

    var fileExtension: String {
        switch self {
        case .png, .png8: "png"
        case .webp: "webp"
        }
    }

    /// The maximum width and height that the format supports, in pixels.
    var maxSize: Int {
        switch self {
        case .png, .png8: 16384 // No GPU supports larger textures.
        case .webp: 16383
        }
    }
}

/// Google's `cwebp` command. Neither macOS nor our build of SDL_image can write WebP files.
struct WebPEncoder {
    /// From 0 to 100. At 90, the changes are hard to see.
    private static let quality = 90

    private let command: URL

    /// Finds the command.
    /// - Parameter searchPath: The folders to look in, separated by colons.
    init(searchPath: String = ProcessInfo.processInfo.environment["PATH"] ?? "") throws {
        let commands = searchPath.split(separator: ":").map { URL(filePath: String($0)).appending(path: "cwebp") }
        guard let command = commands.first(where: {
            FileManager.default.isExecutableFile(atPath: $0.path(percentEncoded: false))
        }) else {
            throw PackError("writing WebP files needs the cwebp command. Install it with \"brew install webp\".")
        }
        self.command = command
    }

    func write(_ image: Image, to url: URL) throws {
        #if os(macOS)
        let png = FileManager.default.temporaryDirectory.appending(path: "pack-sprites-\(UUID()).png")
        defer { try? FileManager.default.removeItem(at: png) }
        try image.writePNG(to: png)

        let path = url.path(percentEncoded: false)
        let process = Process()
        let errors = Pipe()
        process.executableURL = command
        // WebP stores colours with less detail than brightness. `-sharp_yuv` makes that less visible in fine details.
        process.arguments = [
            "-quiet", "-q", "\(Self.quality)", "-sharp_yuv", png.path(percentEncoded: false), "-o", path,
        ]
        process.standardError = errors
        try process.run()
        let message = String(decoding: errors.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw PackError("\(path) can't be written: \(message.trimmingCharacters(in: .whitespacesAndNewlines))")
        }
        #else
        // The tests are also built for platforms where an app can't run commands.
        throw PackError("WebP files can only be written on macOS")
        #endif
    }
}
