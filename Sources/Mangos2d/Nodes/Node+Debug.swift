#if DEBUG

extension Node {
    /// Prints the scene tree hierarchy with compact debug info for each node.
    ///
    /// Format per line:
    /// ```
    /// Type "name" pos:(x,y) z:local[world] frame:(x,y,w,h)[(ax,ay,aw,ah)] alpha:a[inherited] @hidden order:N
    /// ```
    /// - `alpha` is omitted when both own and inherited are 1
    /// - `@hidden` only appears when isHidden or hasInheritedHidden is true
    /// - `order` only appears for renderable nodes
    ///
    /// Example usage:
    /// ```swift
    /// Director.shared.scene?.debugPrintTree()
    /// ```
    public func debugPrintTree() {
        let renderOrder = renderQueue?.renderOrderMap() ?? [:]
        var lines: [String] = []
        buildDebugTree(indent: "", isLast: true, renderOrder: renderOrder, lines: &lines)
        print(lines.joined(separator: "\n"))
    }

    private func buildDebugTree(
        indent: String,
        isLast: Bool,
        renderOrder: [ObjectIdentifier: Int],
        lines: inout [String]
    ) {
        let connector = isLast ? "└── " : "├── "
        let typeName = String(describing: type(of: self))
        let displayName: String
        if let name {
            displayName = "\(typeName) \"\(name)\""
        } else if let sprite = self as? SpriteNode,
                  let spriteFrame = sprite.spriteFrame,
                  let frameName = SpriteFrameCache.shared.name(of: spriteFrame) {
            displayName = "\(typeName) (\(frameName))"
        } else {
            displayName = typeName
        }

        let f = frame
        let af = calculateAccumulatedFrame()

        var parts: [String] = ["\(indent)\(connector)\(displayName)"]
        parts.append("pos:(\(fmt(position.x)),\(fmt(position.y)))")
        parts.append("z:\(fmt(zPosition))[\(fmt(worldZPosition))]")
        parts.append("frame:(\(fmt(f.origin.x)),\(fmt(f.origin.y)),\(fmt(f.size.width)),\(fmt(f.size.height)))[(\(fmt(af.origin.x)),\(fmt(af.origin.y)),\(fmt(af.size.width)),\(fmt(af.size.height)))]")

        if alpha != 1 || inheritedAlpha != 1 {
            parts.append("alpha:\(fmt(alpha))[\(fmt(inheritedAlpha))]")
        }

        if hasInheritedHidden {
            parts.append("@hidden")
        } else if isHidden {
            parts.append("@hidden")
        }

        if let idx = renderOrder[ObjectIdentifier(self)] {
            parts.append("order:\(idx)")
        }

        lines.append(parts.joined(separator: " "))

        let childIndent = indent + (isLast ? "    " : "│   ")
        for (i, child) in children.enumerated() {
            child.buildDebugTree(
                indent: childIndent,
                isLast: i == children.count - 1,
                renderOrder: renderOrder,
                lines: &lines
            )
        }
    }

    /// Formats a Double, dropping `.0` for whole numbers.
    private func fmt(_ value: Double) -> String {
        value == value.rounded(.towardZero) && !value.isNaN && !value.isInfinite
            ? String(format: "%.0f", value)
            : String(describing: value)
    }
}

#endif
