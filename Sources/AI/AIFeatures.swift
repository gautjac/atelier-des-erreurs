import Foundation

/// The optional, key-gated Claude features: richer text mutations and "La
/// critique". Provocative, FR-first Québécois voice. None of this is required —
/// the local engines deliver a full app without a key.

/// The four richer AI mutations the studio offers when a key is present.
enum AIMutationKind: String, CaseIterable, Identifiable, Codable {
    case invertClaim
    case changePOV
    case swapEnding
    case shorterMeaner

    var id: String { rawValue }

    var code: String {
        switch self {
        case .invertClaim:  return "INVERSE·LA·THÈSE"
        case .changePOV:    return "CHANGE·DE·VOIX"
        case .swapEnding:   return "RETOURNE·LA·FIN"
        case .shorterMeaner:return "30%·PLUS·MÉCHANT"
        }
    }

    var rationale: String {
        switch self {
        case .invertClaim:
            return Loc.t("Et si tu avais tort ? Le contraire est peut-être plus vrai.",
                         "What if you're wrong? The opposite might be truer.")
        case .changePOV:
            return Loc.t("Même histoire, autre bouche. La distance révèle.",
                         "Same story, another mouth. Distance reveals.")
        case .swapEnding:
            return Loc.t("La fin que tu n'as pas osée.",
                         "The ending you didn't dare.")
        case .shorterMeaner:
            return Loc.t("Plus court, plus dur. La politesse diluait le propos.",
                         "Shorter, harder. The politeness was diluting it.")
        }
    }

    var instruction: String {
        switch self {
        case .invertClaim:
            return "Inverse la thèse centrale du texte : écris la version qui affirme le contraire, de façon convaincante, en gardant le même registre."
        case .changePOV:
            return "Réécris le texte en changeant radicalement de point de vue narratif (par exemple de la première à la troisième personne, ou du point de vue d'un autre acteur de la scène)."
        case .swapEnding:
            return "Garde le texte mais remplace sa fin par une fin opposée ou inattendue qui recadre tout ce qui précède."
        case .shorterMeaner:
            return "Réécris le texte 30 % plus court et nettement plus tranchant, sans politesses ni concessions."
        }
    }
}

enum AIFeatures {

    /// Generate the four AI text mutations in one forced-tool call.
    static func mutateText(_ original: String) async throws -> [TextVariant] {
        let system = """
        Tu es l'Atelier des Erreurs, un studio qui brise volontairement un texte \
        fini pour révéler une version plus audacieuse. Voix québécoise, directe, \
        un peu provocante. Tu réponds toujours dans la même langue que le texte \
        d'origine. Tu produis exactement quatre mutations, une par consigne, \
        chacune retravaillant le texte complet (pas un commentaire).
        """

        let kinds = AIMutationKind.allCases
        let consignes = kinds.enumerated()
            .map { "\($0.offset + 1). [\($0.element.code)] \($0.element.instruction)" }
            .joined(separator: "\n")

        let userText = """
        Texte d'origine :
        \"\"\"
        \(original)
        \"\"\"

        Produis les quatre mutations suivantes, dans l'ordre :
        \(consignes)
        """

        let tool = OpusClient.Tool(
            name: "rendre_mutations",
            description: "Renvoie les quatre mutations du texte, dans l'ordre des consignes.",
            inputSchema: [
                "type": "object",
                "properties": [
                    "mutations": [
                        "type": "array",
                        "minItems": 4,
                        "maxItems": 4,
                        "items": [
                            "type": "object",
                            "properties": [
                                "texte": ["type": "string"]
                            ],
                            "required": ["texte"]
                        ]
                    ]
                ],
                "required": ["mutations"]
            ]
        )

        let result = try await OpusClient.runTool(
            system: system, userText: userText, tool: tool, maxTokens: 1600)

        guard let arr = result["mutations"] as? [[String: Any]] else {
            throw OpusClient.OpusError.badResponse
        }
        var variants: [TextVariant] = []
        for (idx, item) in arr.enumerated() where idx < kinds.count {
            guard let txt = (item["texte"] as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines), !txt.isEmpty else { continue }
            variants.append(TextVariant(mistake: nil, aiKind: kinds[idx], text: txt))
        }
        return variants
    }

    /// "La critique" — 2-4 sharp sentences arguing the user's first instinct was
    /// too safe, then naming the mutation it would pick. Works for either mode.
    struct Critique {
        let argument: String      // why the original was too safe
        let pickCode: String      // which mutation it would choose (its CODE)
        let why: String           // why that one
    }

    static func critiqueText(original: String, variants: [TextVariant]) async throws -> Critique {
        let menu = variants.map { "[\($0.code)] — \($0.text.prefix(140))" }.joined(separator: "\n")
        let system = """
        Tu es l'Atelier des Erreurs. Voix québécoise, vive, un peu provocante, \
        bienveillante mais sans flagornerie. En 2 à 4 phrases tranchantes, tu \
        argumentes pourquoi la première intention de l'auteur·e était TROP PRUDENTE, \
        puis tu nommes la mutation que TU choisirais et pourquoi. Réponds dans la \
        langue du texte d'origine.
        """
        let userText = """
        Texte d'origine :
        \"\"\"
        \(original)
        \"\"\"

        Mutations proposées (code — extrait) :
        \(menu)
        """
        return try await critique(system: system, userText: userText, validCodes: variants.map { $0.code })
    }

    static func critiqueImage(jpeg: Data?, variants: [ImageVariant]) async throws -> Critique {
        let menu = variants.map { "[\($0.mistake.code)] — \($0.mistake.rationale)" }
            .joined(separator: "\n")
        let system = """
        Tu es l'Atelier des Erreurs. Voix québécoise, vive, un peu provocante. \
        On te montre une image « finie » et une liste d'erreurs productives qu'on \
        lui a infligées. En 2 à 4 phrases tranchantes, argumente pourquoi le \
        cadrage/traitement d'origine était TROP PRUDENT, puis nomme l'erreur que \
        TU choisirais et pourquoi.
        """
        let userText = """
        Voici l'image d'origine. Erreurs proposées (code — intention) :
        \(menu)
        """
        let images = jpeg.map { [$0] } ?? []
        return try await critique(system: system, userText: userText,
                                  images: images, validCodes: variants.map { $0.mistake.code })
    }

    private static func critique(system: String, userText: String,
                                 images: [Data] = [], validCodes: [String]) async throws -> Critique {
        let tool = OpusClient.Tool(
            name: "rendre_critique",
            description: "Renvoie l'argument (pourquoi c'était trop prudent), le code de la mutation choisie, et pourquoi.",
            inputSchema: [
                "type": "object",
                "properties": [
                    "argument": ["type": "string",
                                 "description": "2 à 4 phrases : pourquoi l'intention d'origine était trop prudente."],
                    "choix": ["type": "string", "enum": validCodes,
                              "description": "Le CODE exact de la mutation choisie."],
                    "pourquoi": ["type": "string",
                                 "description": "Une phrase : pourquoi cette mutation-là."]
                ],
                "required": ["argument", "choix", "pourquoi"]
            ]
        )
        let result = try await OpusClient.runTool(
            system: system, userText: userText, images: images, tool: tool, maxTokens: 700)
        let argument = (result["argument"] as? String) ?? ""
        let choix = (result["choix"] as? String) ?? (validCodes.first ?? "")
        let pourquoi = (result["pourquoi"] as? String) ?? ""
        return Critique(argument: argument, pickCode: choix, why: pourquoi)
    }
}
