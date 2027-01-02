import Foundation

@main
struct PackSprites {
    static let usage = """
        Packs a folder of image files into sprite sheets that Mangos2d can load.

        Usage: pack-sprites <folder> [options]

        Options:
          --scales <list>    The scales to make, such as "2,3" for @2x and @3x. The images must be drawn for
                             the largest one: the others are shrunk from it. Default: 1.
          --output <folder>  Where to write the sprite sheets. Default: next to the folder of images.
          --format <format>  The format of the sheets. Default: png.
                             png keeps every pixel as it is.
                             png8 makes smaller files, with at most 256 colours for each sheet.
                             webp makes smaller files, with small changes to the colours. It needs the cwebp
                             command, and more libraries in Android games: see Docs/WEBP.md.
          --max-size <size>  The maximum width and height of a sheet, in pixels. Default: 4096.
          --help             Show this message.
        """

    static func main() {
        do {
            guard let options = try Options(arguments: Array(CommandLine.arguments.dropFirst())) else {
                print(usage)
                return
            }
            try packSprites(options) { print($0) }
        } catch {
            FileHandle.standardError.write(Data("Error: \(error)\n".utf8))
            exit(1)
        }
    }
}

/// An error to show to the person who runs the tool.
struct PackError: Error, Equatable, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}
