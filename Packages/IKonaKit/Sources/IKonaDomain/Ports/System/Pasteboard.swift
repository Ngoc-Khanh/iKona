/// The system clipboard. Implemented in IKonaInfrastructure.
public protocol Pasteboard: Sendable {
    func copy(_ text: String) async
}
