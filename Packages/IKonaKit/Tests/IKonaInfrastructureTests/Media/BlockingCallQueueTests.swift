import Foundation
@testable import IKonaInfrastructure
import os
import Testing

@Suite("BlockingCallQueue")
struct BlockingCallQueueTests {
    private let queue = BlockingCallQueue(label: "test.blocking-call-queue")

    /// Holds the queue's thread until `release()`, like an Apple Event that never answers.
    private final class Gate: Sendable {
        private let semaphore = DispatchSemaphore(value: 0)
        func wait() { semaphore.wait() }
        func release() { semaphore.signal() }
    }

    @Test("returns what the call returned")
    func value() async {
        #expect(await queue.run { 42 } == 42)
    }

    @Test("a cancelled caller stops waiting while the call is still blocked")
    func cancelWhileBlocked() async {
        let gate = Gate()
        let waiting = Task { await queue.run { gate.wait(); return 1 } }
        try? await Task.sleep(for: .milliseconds(50))
        waiting.cancel()
        #expect(await waiting.value == nil)
        gate.release()
    }

    @Test("a call whose caller was cancelled before it started never runs")
    func skipsCancelledCall() async {
        let gate = Gate()
        let ran = OSAllocatedUnfairLock(initialState: false)
        let blocking = Task { await queue.run { gate.wait(); return 1 } }
        try? await Task.sleep(for: .milliseconds(50))
        let skipped = Task { await queue.run { ran.withLock { $0 = true }; return 2 } }
        try? await Task.sleep(for: .milliseconds(50))
        skipped.cancel()
        #expect(await skipped.value == nil)
        gate.release()
        #expect(await blocking.value == 1)
        // Calls run in order, so the skipped one has been handled once this one returns.
        #expect(await queue.run { 3 } == 3)
        #expect(!ran.withLock { $0 })
    }

    @Test("callers waiting on a blocked call do not hold threads other work needs")
    func doesNotHoldCooperativeThreads() async {
        let gate = Gate()
        let callers = (0..<64).map { index in Task { await queue.run { gate.wait(); return index } } }
        try? await Task.sleep(for: .milliseconds(50))
        // With 64 callers each holding a cooperative thread, this would never get one.
        let other = await Task.detached { 7 }.value
        #expect(other == 7)
        callers.forEach { $0.cancel() }
        for caller in callers { _ = await caller.value }
        gate.release()
    }
}
