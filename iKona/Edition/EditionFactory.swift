import IKonaInfrastructure

@MainActor
enum EditionFactory {
    static func makeGlassRenderer() -> (any IslandGlassRenderer)? { nil }
    static func makeEdition(container: AppContainer) -> any AppEdition { FreeEdition() }
}
