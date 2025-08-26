actor AsyncLock {
    private var locked = false
    private var waiters = [CheckedContinuation<Void, Never>]()

    /// Wait until the actor will be unlocked and lock it.
    func lock() async {
        while locked {
            await withCheckedContinuation { continuation in
                waiters.append(continuation)
            }
        }
        locked = true
    }

    /// Unlock the actor and notify first waiter to continue
    func unlock() {
        assert(locked)
        locked = false
        if waiters.count > 0 {
            let item = waiters.remove(at: 0)
            item.resume(returning: ())
        }
    }
}

extension AsyncLock {
    func withLock(_ callback: () async throws -> Void) async rethrows {
        await lock()
        defer { unlock() }
        try await callback()
    }
}
