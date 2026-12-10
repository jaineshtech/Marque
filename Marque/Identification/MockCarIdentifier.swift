import CoreVideo
import Foundation

/// Ignores pixel content; after ~0.9s emits a canned result (simulator / fallback).
actor MockCarIdentifier: CarIdentifier {
    private var sessionStarted: Date?
    private var emitted: IdentificationResult?
    private var sampleIndex = 0
    private let delay: TimeInterval = 0.9

    func process(frame: CVPixelBuffer) async -> CarIdentifyStep {
        _ = frame
        if let emitted {
            let box = CGRect(x: 0.18, y: 0.32, width: 0.64, height: 0.36)
            return .identified(emitted, box: box)
        }

        if sessionStarted == nil {
            sessionStarted = .now
        }

        let box = CGRect(x: 0.22, y: 0.35, width: 0.56, height: 0.30)

        guard let start = sessionStarted,
              Date.now.timeIntervalSince(start) >= delay
        else {
            return .scanning(box: box)
        }

        let samples = Self.samples
        let result = samples[sampleIndex % samples.count]
        sampleIndex += 1
        emitted = result
        return .identified(result, box: box)
    }

    func reset() async {
        sessionStarted = nil
        emitted = nil
    }

    func setClassificationMode(_ mode: ClassificationMode) async {
        _ = mode
        sessionStarted = nil
        emitted = nil
    }
}

extension MockCarIdentifier {
    static let samples: [IdentificationResult] = [
        IdentificationResult(
            displayName: "Porsche 911 Carrera",
            generation: "996",
            yearRange: "1998–2004",
            bodyStyle: "Two-door coupé",
            confidence: .certain,
            verdict: "Certain — badge and headlights both read",
            facts: [
                FactRow(label: "Engine", value: "3.4 flat-six"),
                FactRow(label: "Power", value: "296 hp"),
            ],
            runnersUp: [
                AlternateCandidate(
                    name: "Porsche 911 Carrera 4S",
                    hint: "Same body, wider rear arches"
                ),
            ],
            coachingHint: nil
        ),
        IdentificationResult(
            displayName: "Volvo 240 estate",
            generation: "200 series",
            yearRange: nil,
            bodyStyle: "Estate",
            confidence: .bestGuess,
            verdict: "Best guess — partial silhouette only",
            facts: [
                FactRow(label: "Engine", value: "2.3 inline-four"),
                FactRow(label: "Power", value: "112 hp"),
            ],
            runnersUp: [
                AlternateCandidate(name: "Volvo 740 estate", hint: "Boxier tail, later lamps"),
                AlternateCandidate(name: "Volvo 940 estate", hint: "Similar wagon, 90s fascia"),
            ],
            coachingHint: "Only the rear three-quarter is in frame. Step around to the badge or grille for a firmer read."
        ),
        IdentificationResult(
            displayName: "Porsche 911 Carrera",
            generation: "996",
            yearRange: "1998–2004",
            bodyStyle: "Two-door coupé",
            confidence: .prettySure,
            verdict: "Pretty sure — shape matches, badge soft",
            facts: [
                FactRow(label: "Engine", value: "3.4 flat-six"),
                FactRow(label: "Power", value: "296 hp"),
            ],
            runnersUp: [
                AlternateCandidate(
                    name: "Porsche 911 Carrera 4S",
                    hint: "Same body, wider rear arches"
                ),
            ],
            coachingHint: nil
        ),
    ]
}
