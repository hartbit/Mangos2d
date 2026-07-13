#if os(Android)
// A custom main executor that runs `@MainActor` work on SDL's thread.
//
// SDL calls the game callbacks (SDL_AppInit/Iterate/Event) on its own
// "SDLThread", not the process main thread. On Android/Linux, Swift 6.3's
// default main executor is `DispatchMainExecutor`, which enqueues `@MainActor`
// jobs onto libdispatch's *main queue* — a queue only serviced by
// `dispatch_main()` running on the process main thread, which an SDL app never
// calls. Every `@MainActor` async job would therefore be enqueued and never
// run.
//
// The fix is to replace the main executor with one that queues jobs and drains
// them on the SDL thread (driven from `Director.iterate`).
//
// This is Android-only on purpose. On Darwin, SDL already runs its callbacks on
// the real process main thread, whose CFRunLoop drains the main dispatch queue,
// so `@MainActor` scheduling works natively and this must NOT be installed.
// (A future desktop-Linux SDL target would need the same treatment.)
//
// It relies on the experimental `ExecutorFactory` SPI, which can change between
// Swift releases — revisit this file whenever the Swift SDK is bumped. Because
// it is Android-only, that risk never touches the iOS/macOS builds.

@_spi(ExperimentalCustomExecutors) import _Concurrency
import Foundation
import SDL

final class SDLMainExecutor: MainExecutor, @unchecked Sendable {
    private let lock = NSLock()
    private var pending: [UnownedJob] = []
    private let ownerThreadID: SDL_ThreadID

    init() {
        // Captured on the SDL thread, since installation happens there.
        ownerThreadID = SDL_GetCurrentThreadID()
    }

    private var isOnOwnerThread: Bool {
        SDL_GetCurrentThreadID() == ownerThreadID
    }

    // MARK: SerialExecutor

    func enqueue(_ job: consuming ExecutorJob) {
        let unowned = UnownedJob(job)
        lock.lock()
        pending.append(unowned)
        lock.unlock()
    }

    /// Runs every job queued so far. Must be called on the SDL thread.
    func drainPendingJobs() {
        lock.lock()
        let batch = pending
        pending.removeAll(keepingCapacity: true)
        lock.unlock()

        let executor = asUnownedSerialExecutor()
        for job in batch {
            job.runSynchronously(on: executor)
        }
    }

    // Replace the trapping default isolation checks: the main actor lives on the
    // SDL thread, so anything running there is correctly isolated.
    func checkIsolated() {
        precondition(isOnOwnerThread, "MainActor was accessed off the SDL thread")
    }

    func isIsolatingCurrentContext() -> Bool? {
        isOnOwnerThread
    }

    // MARK: RunLoopExecutor

    // SDL owns the run loop, so these are never invoked.
    func run() throws {}
    func stop() {}
}

private enum SDLExecutorFactory: ExecutorFactory {
    nonisolated(unsafe) static var mainInstance: SDLMainExecutor!
    nonisolated(unsafe) static var globalInstance: (any TaskExecutor)!

    static var mainExecutor: any MainExecutor { mainInstance }
    static var defaultExecutor: any TaskExecutor { globalInstance }
}

/// Installs the SDL-thread main executor. Call once, on the SDL thread, before
/// any `@MainActor` async work is scheduled. No-op off Android.
public func installSDLMainExecutor() {
    // Materialise the platform default executors, then keep the (working) global
    // one and swap only the main executor for ours. Reading `Task.defaultExecutor`
    // triggers default creation; capturing the instance (rather than re-reading
    // the getter inside the factory) avoids re-entrantly clobbering our main
    // executor when `_createExecutors` sets both.
    SDLExecutorFactory.globalInstance = Task.defaultExecutor
    SDLExecutorFactory.mainInstance = SDLMainExecutor()
    _createExecutors(factory: SDLExecutorFactory.self)
}

/// Drains queued `@MainActor` jobs on the calling (SDL) thread. No-op off Android.
public func drainSDLMainExecutor() {
    SDLExecutorFactory.mainInstance?.drainPendingJobs()
}
#else
/// Installs the SDL-thread main executor. No-op on non-Android platforms.
public func installSDLMainExecutor() {}

/// Drains queued `@MainActor` jobs. No-op on non-Android platforms.
public func drainSDLMainExecutor() {}
#endif
