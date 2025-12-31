import SDL

@_silgen_name("SDL_LogCritical")
fileprivate func SDL_LogCritical(_ category: SDL_LogCategory, _ format: UnsafePointer<CChar>?, _ args: CVarArg...)

@_silgen_name("SDL_LogDebug")
fileprivate func SDL_LogDebug(_ category: SDL_LogCategory, _ format: UnsafePointer<CChar>?, _ args: CVarArg...)

@_silgen_name("SDL_LogError")
fileprivate func SDL_LogError(_ category: SDL_LogCategory, _ format: UnsafePointer<CChar>?, _ args: CVarArg...)

@_silgen_name("SDL_LogInfo")
fileprivate func SDL_LogInfo(_ category: SDL_LogCategory, _ format: UnsafePointer<CChar>?, _ args: CVarArg...)

@_silgen_name("SDL_LogTrace")
fileprivate func SDL_LogTrace(_ category: SDL_LogCategory, _ format: UnsafePointer<CChar>?, _ args: CVarArg...)

@_silgen_name("SDL_LogVerbose")
fileprivate func SDL_LogVerbose(_ category: SDL_LogCategory, _ format: UnsafePointer<CChar>?, _ args: CVarArg...)

@_silgen_name("SDL_LogWarn")
fileprivate func SDL_LogWarn(_ category: SDL_LogCategory, _ format: UnsafePointer<CChar>?, _ args: CVarArg...)

public func logCritical(_ message: String) {
    message.withCString { messagePtr in
        SDL_LogCritical(SDL_LOG_CATEGORY_APPLICATION, "%s", messagePtr)
    }
}

public func logDebug(_ message: String) {
    message.withCString { messagePtr in
        SDL_LogDebug(SDL_LOG_CATEGORY_APPLICATION, "%s", messagePtr)
    }
}

public func logError(_ message: String) {
    message.withCString { messagePtr in
        SDL_LogError(SDL_LOG_CATEGORY_APPLICATION, "%s", messagePtr)
    }
}

public func logInfo(_ message: String) {
    message.withCString { messagePtr in
        SDL_LogInfo(SDL_LOG_CATEGORY_APPLICATION, "%s", messagePtr)
    }
}

public func logTrace(_ message: String) {
    message.withCString { messagePtr in
        SDL_LogTrace(SDL_LOG_CATEGORY_APPLICATION, "%s", messagePtr)
    }
}

public func logVerbose(_ message: String) {
    message.withCString { messagePtr in
        SDL_LogVerbose(SDL_LOG_CATEGORY_APPLICATION, "%s", messagePtr)
    }
}

public func logWarn(_ message: String) {
    message.withCString { messagePtr in
        SDL_LogWarn(SDL_LOG_CATEGORY_APPLICATION, "%s", messagePtr)
    }
}
