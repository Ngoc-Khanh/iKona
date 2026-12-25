@MainActor
enum EditionFactory {
    static func makeEdition() -> any AppEdition { FreeEdition() }
}
