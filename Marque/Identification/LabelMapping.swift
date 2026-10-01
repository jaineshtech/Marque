import Foundation

enum LabelMapping {
    /// Minimum top-1 score to accept a named make/model.
    static let minTopForNamed: Float = 0.45
    /// Minimum gap between top-1 and top-2.
    static let minGapForNamed: Float = 0.12

    /// Parse Stanford Cars labels like "Tesla Model S Sedan 2012".
    static func makeResult(
        top: ClassifiedLabel,
        runners: [ClassifiedLabel]
    ) -> IdentificationResult {
        let all = [top] + runners
        guard isAcceptableNamedMatch(labels: all) else {
            return makeUnknownResult(closest: all)
        }

        let parsed = parse(top.identifier)
        let confidence = confidenceLevel(top: top.confidence, second: runners.first?.confidence ?? 0)
        let verdict: String
        switch confidence {
        case .certain:
            verdict = "Certain — strong shape match"
        case .prettySure:
            verdict = "Pretty sure — close visual match"
        case .bestGuess:
            verdict = "Best guess — partial or unusual view"
        case .unknown:
            verdict = "Not in this phone's catalogue"
        }

        let alternates = runners.map(alternate(from:))

        return IdentificationResult(
            displayName: parsed.displayName,
            generation: nil,
            yearRange: parsed.year,
            bodyStyle: parsed.bodyStyle,
            confidence: confidence,
            verdict: verdict,
            facts: [],
            runnersUp: alternates,
            coachingHint: confidence == .bestGuess
                ? "Step around to the badge or grille for a firmer read."
                : nil
        )
    }

    /// Reject flat / weak softmax winners so OOD cars (e.g. Holden Cruze) don't lock as a fake Tesla.
    static func isAcceptableNamedMatch(labels: [ClassifiedLabel]) -> Bool {
        guard let top = labels.first else { return false }
        let second = labels.dropFirst().first?.confidence ?? 0
        let third = labels.dropFirst(2).first?.confidence ?? 0
        let gap = top.confidence - second

        if top.confidence < minTopForNamed { return false }
        if gap < minGapForNamed { return false }

        // Several mid-strength candidates → model is guessing among lookalikes.
        if top.confidence < 0.65, second >= 0.20, gap < 0.18 {
            return false
        }
        if top.confidence < 0.60, third >= 0.15, (second - third) < 0.04 {
            return false
        }
        return true
    }

    static func makeUnknownResult(closest: [ClassifiedLabel]) -> IdentificationResult {
        let alternates = closest.prefix(3).map(alternate(from:))
        return IdentificationResult(
            displayName: "Unknown model",
            generation: nil,
            yearRange: nil,
            bodyStyle: nil,
            confidence: .unknown,
            verdict: "Not in this phone's catalogue",
            facts: [],
            runnersUp: Array(alternates),
            coachingHint: "Car found, but this look isn’t among the 196 models on device. Try the badge or grille — or it may be unsupported."
        )
    }

    static func confidenceLevel(top: Float, second: Float) -> Confidence {
        let gap = top - second
        if top >= 0.70 && gap >= 0.18 {
            return .certain
        }
        if top >= 0.55 && gap >= 0.12 {
            return .prettySure
        }
        // Named match already passed the accept gate; remaining band is a soft best guess.
        return .bestGuess
    }

    struct ParsedLabel: Sendable {
        var displayName: String
        var year: String?
        var bodyStyle: String?
    }

    static func parse(_ raw: String) -> ParsedLabel {
        let bodyTokens: Set<String> = [
            "Sedan", "Coupe", "Convertible", "Hatchback", "Wagon", "SUV",
            "Minivan", "Van", "Crew", "Cab", "Extended", "Regular", "Quad",
            "SuperCab", "Pickup", "Roadster", "Conv.",
        ]

        var tokens = raw.split(separator: " ").map(String.init)
        var year: String?
        if let last = tokens.last, last.count == 4, last.allSatisfy(\.isNumber) {
            year = last
            tokens.removeLast()
        }

        var bodyParts: [String] = []
        while let last = tokens.last, bodyTokens.contains(last) || last.hasSuffix("Cab") {
            bodyParts.insert(last, at: 0)
            tokens.removeLast()
            if last == "Cab" || last == "Van" { continue }
            break
        }
        let bodyStyle = bodyParts.isEmpty ? nil : bodyParts.joined(separator: " ")
        let displayName = tokens.isEmpty ? raw : tokens.joined(separator: " ")
        return ParsedLabel(displayName: displayName, year: year, bodyStyle: bodyStyle)
    }

    private static func alternate(from label: ClassifiedLabel) -> AlternateCandidate {
        let p = parse(label.identifier)
        return AlternateCandidate(
            name: p.displayName,
            hint: p.year.map { "Catalogue · \($0)" }
        )
    }
}
