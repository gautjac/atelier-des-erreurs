import Foundation

/// The local, deterministic text "mistakes". Each takes the original paragraph
/// and returns a bolder, possibly-better mutation. No network — these run with
/// no Claude key. The AI mutations live separately in `AIFeatures`.
enum TextMistake: String, CaseIterable, Identifiable, Codable {
    case cutFirstSentence
    case cutLastSentence
    case stripModifiers
    case reverseSentences
    case forcePresentTense
    case lowercaseAll
    case halveOddSentences
    case shoutFragments
    case stripConjunctions
    case oneSentence

    var id: String { rawValue }

    var code: String {
        switch self {
        case .cutFirstSentence: return "COUPE·1RE·PHRASE"
        case .cutLastSentence:  return "COUPE·DERNIÈRE"
        case .stripModifiers:   return "SANS·ADJECTIFS"
        case .reverseSentences: return "ORDRE·INVERSÉ"
        case .forcePresentTense:return "PRÉSENT·FORCÉ"
        case .lowercaseAll:     return "TOUT·MINUSCULE"
        case .halveOddSentences:return "MOITIÉ·IMPAIRE"
        case .shoutFragments:   return "FRAGMENTS·SECS"
        case .stripConjunctions:return "SANS·LIAISONS"
        case .oneSentence:      return "UNE·SEULE·PHRASE"
        }
    }

    var rationale: String {
        switch self {
        case .cutFirstSentence:
            return Loc.t("Ta mise en contexte n'était qu'un raclement de gorge.",
                         "Your setup was just clearing your throat.")
        case .cutLastSentence:
            return Loc.t("La conclusion résumait ce qu'on avait déjà compris.",
                         "The conclusion restated what we already understood.")
        case .stripModifiers:
            return Loc.t("Les adjectifs étaient des béquilles. Les noms tiennent debout.",
                         "The adjectives were crutches. The nouns stand on their own.")
        case .reverseSentences:
            return Loc.t("La fin était plus forte que le début. Commence par là.",
                         "The end was stronger than the start. Open with it.")
        case .forcePresentTense:
            return Loc.t("Au présent, ça arrive maintenant. Plus urgent.",
                         "In present tense it happens now. More urgent.")
        case .lowercaseAll:
            return Loc.t("Sans majuscules, le ton baisse d'un cran et gagne en intimité.",
                         "Lowercase drops the register a notch and gains intimacy.")
        case .halveOddSentences:
            return Loc.t("La moitié du texte portait l'autre moitié. Garde le squelette.",
                         "Half the text carried the other half. Keep the skeleton.")
        case .shoutFragments:
            return Loc.t("Des fragments. Pas de phrases. Du rythme.",
                         "Fragments. No sentences. Rhythm.")
        case .stripConjunctions:
            return Loc.t("Les liaisons lissaient les aspérités. Laisse les heurts.",
                         "Conjunctions smoothed the edges. Leave the jolts.")
        case .oneSentence:
            return Loc.t("Tout en une phrase. Si ça tient, le reste était du remplissage.",
                         "All of it in one sentence. If it holds, the rest was filler.")
        }
    }
}

struct TextVariant: Identifiable {
    let id = UUID()
    let mistake: TextMistake?     // nil for AI mutations
    let aiKind: AIMutationKind?   // set for AI mutations
    let text: String

    var code: String { mistake?.code ?? (aiKind?.code ?? "MUTATION") }
    var rationale: String { mistake?.rationale ?? (aiKind?.rationale ?? "") }
    var isAI: Bool { aiKind != nil }
}

/// Pure-Swift sentence/word surgery. Deterministic.
enum TextMutationEngine {

    static func mutate(_ input: String) -> [TextVariant] {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return TextMistake.allCases.compactMap { mistake in
            let out = apply(mistake, to: trimmed)
            let cleaned = out.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty, cleaned != trimmed else { return nil }
            return TextVariant(mistake: mistake, aiKind: nil, text: cleaned)
        }
    }

    static func apply(_ mistake: TextMistake, to text: String) -> String {
        let sentences = splitSentences(text)
        switch mistake {
        case .cutFirstSentence:
            return sentences.count > 1 ? joined(Array(sentences.dropFirst())) : text
        case .cutLastSentence:
            return sentences.count > 1 ? joined(Array(sentences.dropLast())) : text
        case .stripModifiers:
            return stripModifiers(text)
        case .reverseSentences:
            return joined(sentences.reversed())
        case .forcePresentTense:
            return forcePresent(text)
        case .lowercaseAll:
            return text.lowercased()
        case .halveOddSentences:
            let odd = sentences.enumerated().filter { $0.offset % 2 == 0 }.map { $0.element }
            return joined(odd)
        case .shoutFragments:
            return fragments(text)
        case .stripConjunctions:
            return stripConjunctions(text)
        case .oneSentence:
            return oneSentence(sentences)
        }
    }

    // MARK: - Sentence splitting

    /// Split on sentence-terminating punctuation, keeping the terminator.
    static func splitSentences(_ text: String) -> [String] {
        var out: [String] = []
        var current = ""
        let terminators: Set<Character> = [".", "!", "?", "…"]
        for ch in text {
            current.append(ch)
            if terminators.contains(ch) {
                let t = current.trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty { out.append(t) }
                current = ""
            }
        }
        let tail = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !tail.isEmpty { out.append(tail) }
        return out
    }

    private static func joined(_ sentences: [String]) -> String {
        sentences.joined(separator: " ")
    }

    // MARK: - Word-level surgery

    /// FR + EN adjective/adverb suffix heuristics + a small explicit set. No NLP
    /// dependency; intentionally blunt, which suits a "bold mistake".
    private static let modifierSuffixes = ["ment", "eux", "euse", "able", "ible",
                                           "ly", "ful", "ous", "ive", "al"]
    private static let explicitModifiers: Set<String> = [
        "très", "vraiment", "assez", "plutôt", "beaucoup", "trop", "si", "tout",
        "grand", "grande", "petit", "petite", "beau", "belle", "joli", "jolie",
        "very", "really", "quite", "rather", "just", "so", "much", "great",
        "small", "big", "nice", "beautiful", "good", "bad", "many", "actually"
    ]

    private static func stripModifiers(_ text: String) -> String {
        mapWords(text) { word in
            let core = word.lowercased().trimmingCharacters(
                in: CharacterSet(charactersIn: ".,;:!?…\"'()«»"))
            if explicitModifiers.contains(core) { return nil }
            if core.count > 4, modifierSuffixes.contains(where: { core.hasSuffix($0) }) {
                return nil
            }
            return word
        }
    }

    private static let conjunctions: Set<String> = [
        "et", "mais", "ou", "donc", "or", "ni", "car", "puis", "ensuite", "alors",
        "and", "but", "or", "so", "then", "yet", "nor", "for", "also", "however"
    ]

    private static func stripConjunctions(_ text: String) -> String {
        mapWords(text) { word in
            let core = word.lowercased().trimmingCharacters(
                in: CharacterSet(charactersIn: ".,;:!?…\"'()«»"))
            return conjunctions.contains(core) ? nil : word
        }
    }

    /// Very small FR/EN present-tense forcing: collapses common past auxiliaries
    /// and "-ait/-ed" endings toward a present feel. Blunt by design.
    private static func forcePresent(_ text: String) -> String {
        var t = text
        let replacements: [(String, String)] = [
            ("avait ", "a "), ("était ", "est "), ("avaient ", "ont "),
            ("étaient ", "sont "), ("allait ", "va "), ("voulait ", "veut "),
            ("pouvait ", "peut "), ("faisait ", "fait "), ("disait ", "dit "),
            ("was ", "is "), ("were ", "are "), ("had ", "has "),
            ("could ", "can "), ("would ", "will "), ("went ", "goes ")
        ]
        for (a, b) in replacements {
            t = t.replacingOccurrences(of: a, with: b)
            t = t.replacingOccurrences(of: a.capitalized, with: b.capitalized)
        }
        return t
    }

    /// Break the text into clipped fragments at clause boundaries.
    private static func fragments(_ text: String) -> String {
        let parts = text
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: ";", with: ".")
            .replacingOccurrences(of: " — ", with: ". ")
        let pieces = splitSentences(parts).map { piece -> String in
            var p = piece.trimmingCharacters(in: .whitespaces)
            // Strip a leading conjunction for punch.
            let words = p.split(separator: " ")
            if let first = words.first,
               conjunctions.contains(first.lowercased()) {
                p = words.dropFirst().joined(separator: " ")
            }
            if let last = p.last, !".!?…".contains(last) { p += "." }
            return p.prefix(1).capitalized + p.dropFirst()
        }
        return pieces.joined(separator: " ")
    }

    /// Fuse every sentence into one, swapping terminators for connectors.
    private static func oneSentence(_ sentences: [String]) -> String {
        guard sentences.count > 1 else { return sentences.first ?? "" }
        let bodies = sentences.enumerated().map { idx, s -> String in
            var s = s.trimmingCharacters(in: .whitespaces)
            if let last = s.last, ".!?…".contains(last) { s.removeLast() }
            if idx > 0 { s = s.prefix(1).lowercased() + s.dropFirst() }
            return s
        }
        let joiner = Loc.t(", et ", ", and ")
        return bodies.joined(separator: joiner) + "."
    }

    // MARK: - Helpers

    /// Map over whitespace-separated tokens, dropping any where `transform` is nil.
    private static func mapWords(_ text: String, _ transform: (String) -> String?) -> String {
        text
            .split(separator: " ", omittingEmptySubsequences: true)
            .compactMap { transform(String($0)) }
            .joined(separator: " ")
            // Tidy doubled spaces / stranded punctuation.
            .replacingOccurrences(of: "  ", with: " ")
            .replacingOccurrences(of: " ,", with: ",")
            .replacingOccurrences(of: " .", with: ".")
    }
}
