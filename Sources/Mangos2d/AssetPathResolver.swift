import SystemPackage

@MainActor
internal func resolveAssetPath(_ path: String) -> (path: String, scaleFactor: Int) {
    let filePath = FilePath(path)
    guard let stem = filePath.stem, let ext = filePath.extension else { return (path, 1) }
    let directory = filePath.removingLastComponent()
    let displayScale = Int(Director.shared.displayScale)

    for scale in stride(from: displayScale, through: 2, by: -1) {
        let scaledPath = directory.appending("\(stem)@\(scale)x.\(ext)").string
        if sdl.getPathInfo(at: scaledPath) != nil {
            return (scaledPath, scale)
        }
    }
    return (path, 1)
}
