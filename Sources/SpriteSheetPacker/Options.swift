import Foundation

/// The options of the command line.
struct Options {
    /// The folder of images to pack.
    var input: URL
    /// The folder to write the sprite sheets to.
    var output: URL
    /// The scales to make, from the smallest to the largest. The images are drawn for the largest one.
    var scales: [Int] = [1]
    /// The format of the image files of the sheets.
    var format = SheetFormat.png
    /// The maximum width and height of a sheet, in pixels.
    var maxSize = 4096

    init(input: URL, output: URL? = nil) {
        self.input = input.standardizedFileURL
        self.output = (output ?? self.input.deletingLastPathComponent()).standardizedFileURL
    }

    /// Reads the arguments of the command line, without the name of the command.
    /// - Returns: The options, or nil if the arguments ask for help.
    init?(arguments: [String]) throws {
        var input: String?
        var output: String?
        var scales = [1]
        var format = SheetFormat.png
        var maxSize = 4096

        var remaining = arguments[...]
        while let argument = remaining.popFirst() {
            func value() throws -> String {
                guard let value = remaining.popFirst() else { throw PackError("\(argument) needs a value") }
                return value
            }

            switch argument {
            case "--help", "-h":
                return nil
            case "--scales":
                let list = try value()
                let numbers = list.split(separator: ",", omittingEmptySubsequences: false).map { Int($0) ?? 0 }
                guard numbers.allSatisfy({ $0 > 0 }) else {
                    throw PackError("--scales needs positive whole numbers separated by commas, not \"\(list)\"")
                }
                scales = Set(numbers).sorted()
            case "--output":
                output = try value()
            case "--format":
                let name = try value()
                guard let value = SheetFormat(rawValue: name) else {
                    let names = SheetFormat.allCases.map(\.rawValue).joined(separator: ", ")
                    throw PackError("--format needs one of \(names), not \"\(name)\"")
                }
                format = value
            case "--max-size":
                let text = try value()
                guard let size = Int(text), size > 0 else {
                    throw PackError("--max-size needs a positive whole number, not \"\(text)\"")
                }
                maxSize = size
            case _ where argument.hasPrefix("-"):
                throw PackError("unknown option \(argument). See --help.")
            case _ where input != nil:
                throw PackError("only one folder can be packed at a time. See --help.")
            default:
                input = argument
            }
        }

        guard let input else { throw PackError("no folder to pack. See --help.") }
        // Checked last, as the format can come after the size.
        guard maxSize <= format.maxSize else {
            throw PackError("--max-size can't be more than \(format.maxSize) for \(format.rawValue) sheets")
        }
        self.init(input: URL(filePath: input), output: output.map { URL(filePath: $0) })
        self.scales = scales
        self.format = format
        self.maxSize = maxSize
    }
}
