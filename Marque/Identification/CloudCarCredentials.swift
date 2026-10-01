import Foundation

nonisolated struct CloudCarCredentials: Sendable, Equatable {
    enum Provider: String, Sendable {
        case gemini
        case openai
        case claude

        var displayName: String {
            switch self {
            case .gemini: "Gemini"
            case .openai: "ChatGPT"
            case .claude: "Claude"
            }
        }

        var defaultModel: String {
            switch self {
            case .gemini: "gemini-2.5-flash"
            case .openai: "gpt-4o-mini"
            case .claude: "claude-haiku-4-5"
            }
        }

        static func matching(_ raw: String) -> Provider? {
            switch raw {
            case "gemini": .gemini
            case "openai", "chatgpt": .openai
            case "claude", "anthropic": .claude
            default: nil
            }
        }
    }

    var provider: Provider
    var apiKey: String
    var model: String

    /// Keys from the process environment, then `Secrets.plist` copied from `Secrets.example.plist`.
    static func load() -> CloudCarCredentials? {
        let environment = ProcessInfo.processInfo.environment
        let plist = loadPlist()

        let preferred = (environment["MARQUE_PROVIDER"] ?? plist?["PROVIDER"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        let preferredProvider = preferred.flatMap(Provider.matching)
        let order = Self.providerOrder(preferred: preferredProvider)

        for provider in order {
            guard let resolved = credentials(for: provider, environment: environment, plist: plist) else {
                continue
            }
            return resolved
        }
        return nil
    }

    private static func providerOrder(preferred: Provider?) -> [Provider] {
        let fallback: [Provider] = [.gemini, .openai, .claude]
        guard let preferred else { return fallback }
        return [preferred] + fallback.filter { $0 != preferred }
    }

    private static func credentials(
        for provider: Provider,
        environment: [String: String],
        plist: [String: Any]?
    ) -> CloudCarCredentials? {
        let keyNames: [String]
        let modelNames: [String]
        switch provider {
        case .gemini:
            keyNames = ["GEMINI_API_KEY"]
            modelNames = ["GEMINI_MODEL"]
        case .openai:
            keyNames = ["OPENAI_API_KEY"]
            modelNames = ["OPENAI_MODEL"]
        case .claude:
            keyNames = ["ANTHROPIC_API_KEY", "CLAUDE_API_KEY"]
            modelNames = ["ANTHROPIC_MODEL", "CLAUDE_MODEL"]
        }
        guard let apiKey = firstPresent(keyNames, environment: environment, plist: plist) else { return nil }
        let model = firstPresent(modelNames, environment: environment, plist: plist) ?? provider.defaultModel
        return CloudCarCredentials(provider: provider, apiKey: apiKey, model: model)
    }

    private static func firstPresent(
        _ names: [String],
        environment: [String: String],
        plist: [String: Any]?
    ) -> String? {
        for name in names {
            if let key = firstKey(environment[name], plist?[name] as? String) {
                return key
            }
        }
        return nil
    }

    private static func loadPlist() -> [String: Any]? {
        guard let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else { return nil }
        return dict
    }

    private static func firstKey(_ values: String?...) -> String? {
        for value in values {
            let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !trimmed.isEmpty { return trimmed }
        }
        return nil
    }
}
