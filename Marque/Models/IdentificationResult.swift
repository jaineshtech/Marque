import Foundation

enum IdentificationSource: Hashable, Sendable {
    case onDevice
    case online(provider: String)
}

enum Confidence: String, Codable, Hashable, Sendable {
    case certain
    case prettySure
    case bestGuess
    /// Car detected, but no reliable match in the on-device catalogue.
    case unknown

    var label: String {
        switch self {
        case .certain: "Certain"
        case .prettySure: "Pretty sure"
        case .bestGuess: "Best guess"
        case .unknown: "Unknown"
        }
    }

    var isStrong: Bool {
        self == .certain || self == .prettySure
    }

    var isWeakOrUnknown: Bool {
        self == .bestGuess || self == .unknown
    }
}

struct AlternateCandidate: Identifiable, Hashable, Sendable {
    var id: String { name }
    var name: String
    var hint: String?
}

struct FactRow: Hashable, Sendable {
    var label: String
    var value: String
}

struct IdentificationResult: Identifiable, Hashable, Sendable {
    var id: UUID = UUID()
    var displayName: String
    var generation: String?
    var yearRange: String?
    var bodyStyle: String?
    var confidence: Confidence
    var verdict: String
    var facts: [FactRow]
    var runnersUp: [AlternateCandidate]
    var coachingHint: String?
    var source: IdentificationSource = .onDevice

    var subtitleLine: String {
        var parts: [String] = []
        if let generation, let yearRange {
            parts.append("\(generation) generation, \(yearRange)")
        } else if let generation {
            parts.append(generation)
        } else if let yearRange {
            parts.append(yearRange)
        }
        if let bodyStyle {
            parts.append(bodyStyle)
        }
        return parts.joined(separator: " · ")
    }

    var generationDetail: String? {
        if let generation, let yearRange {
            return "\(generation), \(yearRange)"
        }
        return generation ?? yearRange
    }
}
