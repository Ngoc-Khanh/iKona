import IKonaDomain

extension MusicAccessory {
    /// The accessories Settings offers and the player shows. Repeat is held back while it does not work
    /// the same in every player (Spotify cannot repeat one track without Premium); a stored repeat shows
    /// no button.
    static let offered: [MusicAccessory] = [.none, .shuffle]
}
