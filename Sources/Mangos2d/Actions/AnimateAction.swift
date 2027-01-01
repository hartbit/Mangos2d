import Foundation

private struct AnimateContext: ActionContext {
    var elapsedTime: TimeInterval
    var currentFrameIndex: Int

    // Saved so restore: true and resize: false can reset the node to its original state.
    let originalSpriteFrame: SpriteFrame?
    let originalTexture: Texture?
    let originalOffset: Point
}

@MainActor
private struct AnimateAction: TypedAction {
    typealias ContextType = AnimateContext

    let frames: [SpriteFrame]
    let timePerFrame: TimeInterval
    let resize: Bool
    let restore: Bool

    func start(with node: Node) -> AnimateContext {
        let sprite = node as? SpriteNode
        let rc = sprite?.renderComponents[0]

        let ctx = AnimateContext(
            elapsedTime: 0,
            currentFrameIndex: -1,
            originalSpriteFrame: rc?.spriteFrame,
            originalTexture: rc?.spriteFrame == nil ? rc?.texture : nil,
            originalOffset: rc?.offset ?? .zero
        )

        // Show the first frame immediately so there is no visible blank frame
        // before the first update call.
        if let sprite, !frames.isEmpty {
            apply(frame: frames[0], to: sprite, originalOffset: ctx.originalOffset)
        }

        return ctx
    }

    func update(node: Node, context: inout AnimateContext, deltaTime: TimeInterval) {
        guard let sprite = node as? SpriteNode, !frames.isEmpty else { return }

        context.elapsedTime += deltaTime
        let totalDuration = TimeInterval(frames.count) * timePerFrame
        let isComplete = context.elapsedTime >= totalDuration

        if isComplete && restore {
            restoreOriginal(sprite: sprite, context: context)
            return
        }

        let frameIndex = isComplete
            ? frames.count - 1
            : frameIndex(at: context.elapsedTime)

        if frameIndex != context.currentFrameIndex {
            apply(frame: frames[frameIndex], to: sprite, originalOffset: context.originalOffset)
            context.currentFrameIndex = frameIndex
        }
    }

    // MARK: - Helpers

    /// Timing functions such as "back" can start with a negative time, which shows the first frame.
    private func frameIndex(at time: TimeInterval) -> Int {
        let position = time / timePerFrame
        return position > 0 ? Int(min(position, Double(frames.count - 1))) : 0
    }

    private func apply(frame: SpriteFrame, to sprite: SpriteNode, originalOffset: Point) {
        sprite.spriteFrame = frame
        let rc = sprite.renderComponents[0]
        if resize {
            // Recalculate offset for the frame's own originalSize.
            rc.setSizeRelativeOffset(offset: -sprite.anchorPoint)
        } else {
            // Keep the node's bounding box fixed at its pre-animation size.
            rc.offset = originalOffset
        }
    }

    private func restoreOriginal(sprite: SpriteNode, context: AnimateContext) {
        if let frame = context.originalSpriteFrame {
            sprite.spriteFrame = frame
        } else if let texture = context.originalTexture {
            sprite.texture = texture
        }
        sprite.renderComponents[0].offset = context.originalOffset
    }
}

// MARK: - Public API

extension Action {
    /// Creates an action that animates a `SpriteNode` through a sequence of sprite frames.
    ///
    /// Each frame is displayed for `timePerFrame` seconds. The node is not resized and the
    /// original sprite frame is not restored when the action completes.
    ///
    /// - Parameters:
    ///   - frames: The sprite frames to display in order. Must not be empty.
    ///   - timePerFrame: The duration, in seconds, that each frame is displayed.
    /// - Returns: An action with a total duration of `frames.count × timePerFrame`.
    public static func animate(with frames: [SpriteFrame], timePerFrame: TimeInterval) -> Action {
        animate(with: frames, timePerFrame: timePerFrame, resize: false, restore: false)
    }

    /// Creates an action that animates a `SpriteNode` through a sequence of sprite frames.
    ///
    /// - Parameters:
    ///   - frames: The sprite frames to display in order. Must not be empty.
    ///   - timePerFrame: The duration, in seconds, that each frame is displayed.
    ///   - resize: When `true`, the node is resized to each frame's `originalSize` as the
    ///     animation progresses. When `false`, the node retains its pre-animation size.
    ///   - restore: When `true`, the node's original sprite frame (or texture) and size are
    ///     restored after the action completes. When `false`, the last frame remains.
    /// - Returns: An action with a total duration of `frames.count × timePerFrame`.
    public static func animate(
        with frames: [SpriteFrame],
        timePerFrame: TimeInterval,
        resize: Bool,
        restore: Bool
    ) -> Action {
        let duration = Double(frames.count) * timePerFrame
        return Action(
            AnimateAction(frames: frames, timePerFrame: timePerFrame, resize: resize, restore: restore),
            duration: duration
        )
    }
}
