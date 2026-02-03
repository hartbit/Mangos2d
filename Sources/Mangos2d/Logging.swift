import SDL

public func logCritical(_ message: String) {
    log(SDL_LOG_PRIORITY_CRITICAL, message)
}

public func logDebug(_ message: String) {
    log(SDL_LOG_PRIORITY_DEBUG, message)
}

public func logError(_ message: String) {
    log(SDL_LOG_PRIORITY_ERROR, message)
}

public func logInfo(_ message: String) {
    log(SDL_LOG_PRIORITY_INFO, message)
}

public func logTrace(_ message: String) {
    log(SDL_LOG_PRIORITY_TRACE, message)
}

public func logVerbose(_ message: String) {
    log(SDL_LOG_PRIORITY_VERBOSE, message)
}

public func logWarn(_ message: String) {
    log(SDL_LOG_PRIORITY_WARN, message)
}

fileprivate func log(_ priority: SDL_LogPriority, _ message: String) {
    message.withCString { messagePtr in
        withVaList([messagePtr]) { vaList in
            SDL_LogMessageV(Int32(SDL_LOG_CATEGORY_APPLICATION.rawValue), priority, "%s", vaList)
        }
    }
}
