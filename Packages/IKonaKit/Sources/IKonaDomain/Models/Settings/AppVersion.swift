/// A semantic version such as `1.0.0` or `1.0.0-beta.2`, as used by iKona's release tags.
public struct AppVersion: Sendable, Hashable, Comparable, CustomStringConvertible {
    public let major: Int
    public let minor: Int
    public let patch: Int
    /// The part after `-`, such as `beta.2`; `nil` for a final release.
    public let prerelease: String?

    public init(major: Int, minor: Int, patch: Int, prerelease: String? = nil) {
        self.major = major
        self.minor = minor
        self.patch = patch
        self.prerelease = prerelease
    }

    /// Reads `1`, `1.2`, `1.2.3` with an optional leading `v` and `-prerelease` suffix; `nil` otherwise.
    public init?(_ text: String) {
        var body = Substring(text)
        if body.first == "v" || body.first == "V" { body = body.dropFirst() }
        let parts = body.split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
        guard let core = parts.first else { return nil }
        let numbers = core.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(numbers.count) else { return nil }
        var values: [Int] = []
        for number in numbers {
            guard !number.isEmpty, number.allSatisfy(\.isASCIIDigit), let value = Int(number) else { return nil }
            values.append(value)
        }
        while values.count < 3 { values.append(0) }
        var prerelease: String?
        if parts.count == 2 {
            let identifier = parts[1]
            let identifiers = identifier.split(separator: ".", omittingEmptySubsequences: false)
            guard !identifiers.contains(where: \.isEmpty), identifier.allSatisfy(\.isASCIIVersionIdentifierCharacter),
                  !identifiers.contains(where: \.hasNumericLeadingZero) else { return nil }
            prerelease = String(identifier)
        }
        self.init(major: values[0], minor: values[1], patch: values[2], prerelease: prerelease)
    }

    public var isPrerelease: Bool { prerelease != nil }

    /// This version with `-identifier` added, or unchanged when it already has a prerelease.
    public func markedAsPrerelease(_ identifier: String) -> AppVersion {
        isPrerelease ? self : AppVersion(major: major, minor: minor, patch: patch, prerelease: identifier)
    }

    public var description: String {
        "\(major).\(minor).\(patch)" + (prerelease.map { "-\($0)" } ?? "")
    }

    public static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        let left = [lhs.major, lhs.minor, lhs.patch]
        let right = [rhs.major, rhs.minor, rhs.patch]
        if left != right { return left.lexicographicallyPrecedes(right) }
        switch (lhs.prerelease, rhs.prerelease) {
        case (nil, _): return false
        case (_?, nil): return true
        case let (left?, right?): return prereleasePrecedes(left, right)
        }
    }

    private static func numericIdentifierPrecedes(_ left: Substring, _ right: Substring) -> Bool {
        if left.count != right.count {
            return left.count < right.count
        }
        return left.lexicographicallyPrecedes(right)
    }

    private static func prereleasePrecedes(_ left: String, _ right: String) -> Bool {
        let leftParts = left.split(separator: ".")
        let rightParts = right.split(separator: ".")
        for (leftPart, rightPart) in zip(leftParts, rightParts) where leftPart != rightPart {
            switch (leftPart.allSatisfy(\.isASCIIDigit), rightPart.allSatisfy(\.isASCIIDigit)) {
            case (true, true): return numericIdentifierPrecedes(leftPart, rightPart)
            case (true, false): return true
            case (false, true): return false
            case (false, false): return leftPart < rightPart
            }
        }
        return leftParts.count < rightParts.count
    }
}

private extension Substring {
    var hasNumericLeadingZero: Bool {
        allSatisfy(\.isASCIIDigit) && count > 1 && first == "0"
    }
}

private extension Character {
    var isASCIIDigit: Bool { ("0"..."9").contains(self) }
    var isASCIIVersionIdentifierCharacter: Bool {
        isASCIIDigit || ("a"..."z").contains(self) || ("A"..."Z").contains(self) || self == "-" || self == "."
    }
}
