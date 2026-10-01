import CoreVideo
import Foundation

nonisolated enum CloudCarError: Error {
    case encoding
    case transport
    case empty
    case decode
}

/// Names a cropped car with Gemini, ChatGPT, or Claude. Used when the device is online
/// so Australian models outside the Cars196 catalogue are not forced onto a lookalike.
nonisolated struct CloudCarClassifier: Sendable {
    var credentials: CloudCarCredentials
    private let session: URLSession

    init(credentials: CloudCarCredentials, session: URLSession = CloudCarClassifier.makeSession()) {
        self.credentials = credentials
        self.session = session
    }

    func classify(pixelBuffer: CVPixelBuffer, visionBox: CGRect) async throws -> IdentificationResult {
        guard let jpeg = VehicleImage.jpeg(pixelBuffer: pixelBuffer, visionBox: visionBox) else {
            throw CloudCarError.encoding
        }
        let text: String
        switch credentials.provider {
        case .gemini:
            text = try await geminiText(jpeg: jpeg)
        case .openai:
            text = try await openAIText(jpeg: jpeg)
        case .claude:
            text = try await claudeText(jpeg: jpeg)
        }
        guard let data = Self.jsonData(from: text) else { throw CloudCarError.decode }
        let reply = try JSONDecoder().decode(CloudCarReply.self, from: data)
        return reply.makeResult(providerName: credentials.provider.displayName)
    }

    private func geminiText(jpeg: Data) async throws -> String {
        var components = URLComponents(
            string: "https://generativelanguage.googleapis.com/v1beta/models/\(credentials.model):generateContent"
        )
        components?.queryItems = [URLQueryItem(name: "key", value: credentials.apiKey)]
        guard let url = components?.url else { throw CloudCarError.transport }

        let body: [String: Any] = [
            "contents": [[
                "parts": [
                    ["text": Self.prompt],
                    ["inlineData": [
                        "mimeType": "image/jpeg",
                        "data": jpeg.base64EncodedString(),
                    ]],
                ],
            ]],
            "generationConfig": [
                "temperature": 0.2,
                "responseMimeType": "application/json",
            ],
        ]
        return try await post(url: url, body: body, headers: [:]).geminiText()
    }

    private func openAIText(jpeg: Data) async throws -> String {
        guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
            throw CloudCarError.transport
        }
        let dataURL = "data:image/jpeg;base64,\(jpeg.base64EncodedString())"
        let body: [String: Any] = [
            "model": credentials.model,
            "temperature": 0.2,
            "response_format": ["type": "json_object"],
            "messages": [[
                "role": "user",
                "content": [
                    ["type": "text", "text": Self.prompt],
                    ["type": "image_url", "image_url": ["url": dataURL]],
                ],
            ]],
        ]
        return try await post(
            url: url,
            body: body,
            headers: ["Authorization": "Bearer \(credentials.apiKey)"]
        ).openAIText()
    }

    private func claudeText(jpeg: Data) async throws -> String {
        guard let url = URL(string: "https://api.anthropic.com/v1/messages") else {
            throw CloudCarError.transport
        }
        let body: [String: Any] = [
            "model": credentials.model,
            "max_tokens": 512,
            "temperature": 0.2,
            "messages": [[
                "role": "user",
                "content": [
                    [
                        "type": "image",
                        "source": [
                            "type": "base64",
                            "media_type": "image/jpeg",
                            "data": jpeg.base64EncodedString(),
                        ],
                    ],
                    ["type": "text", "text": Self.prompt],
                ],
            ]],
        ]
        return try await post(
            url: url,
            body: body,
            headers: [
                "x-api-key": credentials.apiKey,
                "anthropic-version": "2023-06-01",
            ]
        ).claudeText()
    }

    private func post(url: URL, body: [String: Any], headers: [String: String]) async throws -> [String: Any] {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 12
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (field, value) in headers {
            request.setValue(value, forHTTPHeaderField: field)
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw CloudCarError.transport
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CloudCarError.decode
        }
        return json
    }

    private static func makeSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.waitsForConnectivity = false
        return URLSession(configuration: config)
    }

    static func jsonData(from text: String) -> Data? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let data = trimmed.data(using: .utf8),
           (try? JSONSerialization.jsonObject(with: data)) != nil {
            return data
        }
        guard let start = trimmed.firstIndex(of: "{"),
              let end = trimmed.lastIndex(of: "}")
        else { return nil }
        return String(trimmed[start...end]).data(using: .utf8)
    }

    private static let prompt = """
    Identify the car in this photo. It was likely photographed in Australia, so prefer models sold there, \
    including Holden, HSV, Ford Australia, FPV, Toyota, Mazda, Hyundai, Kia, Mitsubishi, Nissan, Subaru, \
    and Volkswagen. Use the local name, such as Holden Commodore, Ford Falcon, or Toyota HiLux. \
    Do not rename an Australian model to a similar American car unless the badge clearly shows that name. \
    If the make or model is unclear, say so. Do not invent a year or trim. \
    Reply with JSON only:
    {"make":"","model":"","generation":null,"yearRange":null,"bodyStyle":null,"confidence":"unknown","verdict":"","alternates":[{"name":"","hint":null}]}
    confidence must be certain, prettySure, bestGuess, or unknown. Use unknown when you cannot tell the model. \
    Include at most two alternates.
    """
}

private nonisolated struct CloudCarReply: Decodable {
    var make: String?
    var model: String?
    var generation: String?
    var yearRange: String?
    var bodyStyle: String?
    var confidence: String?
    var verdict: String?
    var alternates: [Alternate]?

    struct Alternate: Decodable {
        var name: String?
        var hint: String?
    }

    func makeResult(providerName: String) -> IdentificationResult {
        let confidence = Self.confidence(from: confidence)
        let displayName = Self.displayName(make: make, model: model, confidence: confidence)
        let resolved = displayName == "Unknown model" ? Confidence.unknown : confidence
        let verdict = Self.blank(verdict) ?? Self.defaultVerdict(resolved)
        let runners = (alternates ?? []).prefix(2).compactMap { alt -> AlternateCandidate? in
            guard let name = Self.blank(alt.name), name.caseInsensitiveCompare(displayName) != .orderedSame else {
                return nil
            }
            return AlternateCandidate(name: name, hint: Self.blank(alt.hint))
        }

        return IdentificationResult(
            displayName: displayName,
            generation: Self.blank(generation),
            yearRange: Self.blank(yearRange),
            bodyStyle: Self.blank(bodyStyle),
            confidence: resolved,
            verdict: verdict,
            facts: [FactRow(label: "Source", value: providerName)],
            runnersUp: Array(runners),
            coachingHint: resolved == .bestGuess || resolved == .unknown
                ? "Step around to the badge or grille if this name looks wrong."
                : nil,
            source: .online(provider: providerName)
        )
    }

    private static func displayName(make: String?, model: String?, confidence: Confidence) -> String {
        let make = blank(make)
        let model = blank(model)
        if confidence == .unknown, make == nil, model == nil { return "Unknown model" }
        switch (make, model) {
        case let (make?, model?):
            if model.lowercased().hasPrefix(make.lowercased()) { return model }
            return "\(make) \(model)"
        case let (make?, nil):
            return make
        case let (nil, model?):
            return model
        case (nil, nil):
            return "Unknown model"
        }
    }

    private static func confidence(from raw: String?) -> Confidence {
        switch raw?.lowercased().replacingOccurrences(of: " ", with: "") {
        case "certain", "high": .certain
        case "prettysure", "pretty_sure", "medium": .prettySure
        case "bestguess", "best_guess", "low": .bestGuess
        default: .unknown
        }
    }

    private static func defaultVerdict(_ confidence: Confidence) -> String {
        switch confidence {
        case .certain: "Certain — online visual match"
        case .prettySure: "Pretty sure — online visual match"
        case .bestGuess: "Best guess — online visual match"
        case .unknown: "Couldn’t name this car from the photo"
        }
    }

    private static func blank(_ value: String?) -> String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmed.isEmpty || trimmed.lowercased() == "null" { return nil }
        return trimmed
    }
}

private extension Dictionary where Key == String, Value == Any {
    func geminiText() throws -> String {
        guard let candidates = self["candidates"] as? [[String: Any]],
              let content = candidates.first?["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]]
        else { throw CloudCarError.empty }
        let text = parts.compactMap { $0["text"] as? String }.joined()
        guard !text.isEmpty else { throw CloudCarError.empty }
        return text
    }

    func openAIText() throws -> String {
        guard let choices = self["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let text = message["content"] as? String,
              !text.isEmpty
        else { throw CloudCarError.empty }
        return text
    }

    func claudeText() throws -> String {
        guard let blocks = self["content"] as? [[String: Any]] else { throw CloudCarError.empty }
        let text = blocks.compactMap { block -> String? in
            guard (block["type"] as? String) == "text" else { return nil }
            return block["text"] as? String
        }.joined()
        guard !text.isEmpty else { throw CloudCarError.empty }
        return text
    }
}
