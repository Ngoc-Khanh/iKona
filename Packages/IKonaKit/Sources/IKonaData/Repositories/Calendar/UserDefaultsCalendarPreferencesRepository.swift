import Foundation
import IKonaDomain

public actor UserDefaultsCalendarPreferencesRepository: CalendarPreferencesRepository {
    private static let key = "calendar.preferences"
    private let defaults: UserDefaults
    private let mapper = CalendarPreferencesMapper()
    private var continuations: [Int: AsyncStream<CalendarPreferences>.Continuation] = [:]
    private var nextID = 0

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func load() -> CalendarPreferences {
        mapper.preferences(from: defaults.dictionary(forKey: Self.key))
    }

    public func save(_ preferences: CalendarPreferences) {
        let value = mapper.preferences(from: mapper.dictionary(from: preferences))
        defaults.set(mapper.dictionary(from: value), forKey: Self.key)
        continuations.values.forEach { $0.yield(value) }
    }

    public func changes() -> AsyncStream<CalendarPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: CalendarPreferences.self)
        let id = nextID
        nextID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in Task { await self?.remove(id) } }
        continuation.yield(load())
        return stream
    }

    private func remove(_ id: Int) {
        continuations[id] = nil
    }
}
