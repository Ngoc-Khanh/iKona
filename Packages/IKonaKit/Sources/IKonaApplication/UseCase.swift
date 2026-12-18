/// One application operation, triggered by the UI or by another feature.
///
/// Every use case has its own contract that refines this protocol with concrete types and a `Default…` implementation. See docs/CONVENTIONS.md §Use cases.
public protocol UseCase<Command, Result>: Sendable {
    associatedtype Command: Sendable
    associatedtype Result: Sendable

    func execute(_ command: Command) async throws -> Result
}

extension UseCase where Command == Void {
    /// Runs a use case that takes no input.
    public func execute() async throws -> Result {
        try await execute(())
    }
}
