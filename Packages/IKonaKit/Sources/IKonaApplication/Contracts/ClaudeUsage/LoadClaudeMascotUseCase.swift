import IKonaDomain

public struct LoadClaudeMascotResult: Sendable, Equatable {
    public let artwork: ClaudeMascotArtwork

    public init(artwork: ClaudeMascotArtwork) {
        self.artwork = artwork
    }
}

public protocol LoadClaudeMascotUseCase: UseCase<Void, LoadClaudeMascotResult> {}
