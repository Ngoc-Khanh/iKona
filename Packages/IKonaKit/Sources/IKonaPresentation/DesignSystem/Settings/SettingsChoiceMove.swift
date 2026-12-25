/// Which option an arrow key chooses in a row of picture cards.
nonisolated enum SettingsChoiceMove {
    /// The option beside the chosen one, or `nil` at the end of the row. With nothing chosen it is the end the
    /// key comes from.
    static func neighbour<Value: Equatable>(of selection: Value?, in options: [Value], forward: Bool) -> Value? {
        guard let selection, let index = options.firstIndex(of: selection) else {
            return forward ? options.first : options.last
        }
        let next = index + (forward ? 1 : -1)
        return options.indices.contains(next) ? options[next] : nil
    }
}
