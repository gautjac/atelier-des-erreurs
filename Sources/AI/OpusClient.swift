import Foundation

/// A thin Anthropic Messages-API client built around forced tool use, so every
/// response comes back as a validated JSON object instead of free text. The key
/// is read from the Keychain per call; nothing is cached. Used ONLY for the
/// optional features — the app runs fully without it.
enum OpusClient {
    static let model = "claude-opus-4-8"
    private static let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!

    struct Tool {
        let name: String
        let description: String
        let inputSchema: [String: Any]
    }

    enum OpusError: LocalizedError {
        case noKey
        case http(Int, String)
        case badResponse
        case noToolUse

        var errorDescription: String? {
            switch self {
            case .noKey:
                return Loc.t("Aucune clé Anthropic enregistrée.",
                             "No Anthropic API key set.")
            case .http(let code, let body):
                return "HTTP \(code): \(body)"
            case .badResponse:
                return Loc.t("Réponse inattendue de l'API.",
                             "Unexpected response from the API.")
            case .noToolUse:
                return Loc.t("Le modèle n'a renvoyé aucun résultat structuré.",
                             "The model returned no structured result.")
            }
        }
    }

    /// Run one forced-tool call. `images` are JPEG bytes attached to the user
    /// turn. Returns the tool input as a parsed dictionary.
    static func runTool(system: String, userText: String, images: [Data] = [],
                        tool: Tool, maxTokens: Int = 1200) async throws -> [String: Any] {
        guard let key = Keychain.load() else { throw OpusError.noKey }

        var content: [[String: Any]] = []
        for img in images {
            content.append([
                "type": "image",
                "source": ["type": "base64", "media_type": "image/jpeg",
                           "data": img.base64EncodedString()],
            ])
        }
        content.append(["type": "text", "text": userText])

        let body: [String: Any] = [
            "model": Self.model,
            "max_tokens": maxTokens,
            "system": system,
            "messages": [["role": "user", "content": content]],
            "tools": [[
                "name": tool.name,
                "description": tool.description,
                "input_schema": tool.inputSchema,
            ]],
            "tool_choice": ["type": "tool", "name": tool.name],
        ]

        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.setValue(key, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw OpusError.badResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw OpusError.http(http.statusCode, String(data: data, encoding: .utf8) ?? "")
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let blocks = json["content"] as? [[String: Any]] else { throw OpusError.badResponse }
        for block in blocks where block["type"] as? String == "tool_use" {
            if let input = block["input"] as? [String: Any] { return input }
        }
        throw OpusError.noToolUse
    }
}
