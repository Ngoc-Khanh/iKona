import Foundation
import os

/// Runs blocking system calls one at a time on a thread of its own, so a call that never returns does not
/// hold one of Swift's cooperative threads. Checking Automation permission can hang for minutes; on the
/// cooperative pool each such call took a thread, until no async work in the app could run.
///
/// A caller that is cancelled stops waiting at once, and its call is skipped if it has not started.
public nonisolated final class BlockingCallQueue: Sendable {
    private let queue: DispatchQueue

    public init(label: String) {
        queue = DispatchQueue(label: label, qos: .userInitiated)
    }

    /// The call's result, or `nil` when the caller was cancelled first.
    public func run<Value: Sendable>(_ call: @escaping @Sendable () -> Value) async -> Value? {
        let waiter = OSAllocatedUnfairLock(initialState: Waiter<Value>())
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                let isCancelled = waiter.withLock { state in
                    if !state.isCancelled { state.continuation = continuation }
                    return state.isCancelled
                }
                guard !isCancelled else { return continuation.resume(returning: nil) }
                queue.async {
                    let isWaiting = waiter.withLock { $0.continuation != nil }
                    let value = isWaiting ? call() : nil
                    waiter.withLock { $0.takeContinuation() }?.resume(returning: value)
                }
            }
        } onCancel: {
            waiter.withLock { state in
                state.isCancelled = true
                return state.takeContinuation()
            }?.resume(returning: nil)
        }
    }
}

/// Whoever comes first, the call or the cancellation, resumes the caller.
private nonisolated struct Waiter<Value: Sendable>: Sendable {
    var continuation: CheckedContinuation<Value?, Never>?
    var isCancelled = false

    mutating func takeContinuation() -> CheckedContinuation<Value?, Never>? {
        defer { continuation = nil }
        return continuation
    }
}
