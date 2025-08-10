import SDL

@_silgen_name("SDL_Log")
fileprivate func SDL_Log(_ format: UnsafePointer<CChar>?, _ args: CVarArg...)

public func log(_ message: String) {
    message.withCString { messagePtr in
        SDL_Log("%s", messagePtr)
    }
}
