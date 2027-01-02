import Foundation

struct TokenSpan: Codable, Hashable {
    var text: String
    var word: Bool
}

struct PackedSentence: Codable, Hashable, Identifiable {
    var id: Int
    var text: String
    var translation: String
    var note: String
    var tokens: [TokenSpan]
}

struct PackedParagraph: Codable, Hashable {
    var sentences: [PackedSentence]
}

struct CloseReadResult: Codable {
    var ok: Bool
    var message: String
    var mock: Bool
    var sentenceCount: Int
    var paragraphs: [PackedParagraph]
    var errorCode: String

    enum CodingKeys: String, CodingKey {
        case ok, message, mock, paragraphs
        case sentenceCount = "sentence_count"
        case errorCode = "error_code"
    }

    static let empty = CloseReadResult(ok: false, message: "", mock: false, sentenceCount: 0, paragraphs: [], errorCode: "")

    init(ok: Bool, message: String, mock: Bool, sentenceCount: Int, paragraphs: [PackedParagraph], errorCode: String = "") {
        self.ok = ok
        self.message = message
        self.mock = mock
        self.sentenceCount = sentenceCount
        self.paragraphs = paragraphs
        self.errorCode = errorCode
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ok = try container.decodeIfPresent(Bool.self, forKey: .ok) ?? false
        message = try container.decodeIfPresent(String.self, forKey: .message) ?? ""
        mock = try container.decodeIfPresent(Bool.self, forKey: .mock) ?? false
        sentenceCount = try container.decodeIfPresent(Int.self, forKey: .sentenceCount) ?? 0
        paragraphs = try container.decodeIfPresent([PackedParagraph].self, forKey: .paragraphs) ?? []
        errorCode = try container.decodeIfPresent(String.self, forKey: .errorCode) ?? ""
    }

    var quotaExhausted: Bool {
        errorCode == "quota_exhausted" || message.contains("剩余次数不足")
    }
}

struct LookupResult: Codable {
    var ok: Bool
    var word: String
    var lemma: String
    var found: Bool
    var ipa: String
    var pos: String
    var senses: [String]
    var example: String
    var exampleZh: String
    var source: String
    var message: String

    enum CodingKeys: String, CodingKey {
        case ok, word, lemma, found, ipa, pos, senses, example, source, message
        case exampleZh = "example_zh"
    }

    static func pending(word: String) -> LookupResult {
        LookupResult(ok: true, word: word, lemma: "", found: false, ipa: "", pos: "", senses: [], example: "", exampleZh: "", source: "", message: "正在查询…")
    }

    init(ok: Bool, word: String, lemma: String, found: Bool, ipa: String, pos: String, senses: [String], example: String, exampleZh: String, source: String, message: String) {
        self.ok = ok
        self.word = word
        self.lemma = lemma
        self.found = found
        self.ipa = ipa
        self.pos = pos
        self.senses = senses
        self.example = example
        self.exampleZh = exampleZh
        self.source = source
        self.message = message
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ok = try container.decodeIfPresent(Bool.self, forKey: .ok) ?? false
        word = try container.decodeIfPresent(String.self, forKey: .word) ?? ""
        lemma = try container.decodeIfPresent(String.self, forKey: .lemma) ?? ""
        found = try container.decodeIfPresent(Bool.self, forKey: .found) ?? false
        ipa = try container.decodeIfPresent(String.self, forKey: .ipa) ?? ""
        pos = try container.decodeIfPresent(String.self, forKey: .pos) ?? ""
        senses = try container.decodeIfPresent([String].self, forKey: .senses) ?? []
        example = try container.decodeIfPresent(String.self, forKey: .example) ?? ""
        exampleZh = try container.decodeIfPresent(String.self, forKey: .exampleZh) ?? ""
        source = try container.decodeIfPresent(String.self, forKey: .source) ?? ""
        message = try container.decodeIfPresent(String.self, forKey: .message) ?? ""
    }
}

struct VocabEntry: Codable, Hashable, Identifiable {
    var lemma: String
    var surface: String
    var ipa: String
    var pos: String
    var senses: [String]
    var example: String
    var exampleZh: String

    var id: String { lemma }

    enum CodingKeys: String, CodingKey {
        case lemma, surface, ipa, pos, senses, example, exampleZh
        case exampleZhSnake = "example_zh"
    }

    init(lemma: String, surface: String, ipa: String, pos: String, senses: [String], example: String, exampleZh: String) {
        self.lemma = lemma
        self.surface = surface
        self.ipa = ipa
        self.pos = pos
        self.senses = senses
        self.example = example
        self.exampleZh = exampleZh
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        lemma = try container.decodeIfPresent(String.self, forKey: .lemma) ?? ""
        surface = try container.decodeIfPresent(String.self, forKey: .surface) ?? ""
        ipa = try container.decodeIfPresent(String.self, forKey: .ipa) ?? ""
        pos = try container.decodeIfPresent(String.self, forKey: .pos) ?? ""
        senses = try container.decodeIfPresent([String].self, forKey: .senses) ?? []
        example = try container.decodeIfPresent(String.self, forKey: .example) ?? ""
        let camel = try container.decodeIfPresent(String.self, forKey: .exampleZh) ?? ""
        let snake = try container.decodeIfPresent(String.self, forKey: .exampleZhSnake) ?? ""
        exampleZh = camel.isEmpty ? snake : camel
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(lemma, forKey: .lemma)
        try container.encode(surface, forKey: .surface)
        try container.encode(ipa, forKey: .ipa)
        try container.encode(pos, forKey: .pos)
        try container.encode(senses, forKey: .senses)
        try container.encode(example, forKey: .example)
        try container.encode(exampleZh, forKey: .exampleZh)
    }
}

struct VocabLoad: Codable {
    var entries: [VocabEntry]
    var warning: String
    var corrupt: Bool

    init(entries: [VocabEntry], warning: String, corrupt: Bool) {
        self.entries = entries
        self.warning = warning
        self.corrupt = corrupt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        entries = try container.decodeIfPresent([VocabEntry].self, forKey: .entries) ?? []
        warning = try container.decodeIfPresent(String.self, forKey: .warning) ?? ""
        corrupt = try container.decodeIfPresent(Bool.self, forKey: .corrupt) ?? false
    }
}

enum RelayDefaults {
    static let baseUrl = "https://reading.24strokestudent.tech/reading/v1"
    static let legacyBaseUrl = "https://47-111-75-60.sslip.io/reading/v1"
    static let model = "qwen3.7-flash"
    static let redeemPage = "https://reading.24strokestudent.tech/reading/redeem"
    static let modeRelay = "relay"
    static let modeCustom = "custom"

    static func migrateLegacyBaseUrl(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var withoutSlash = trimmed
        while withoutSlash.hasSuffix("/") {
            withoutSlash.removeLast()
        }
        return withoutSlash == legacyBaseUrl ? baseUrl : trimmed
    }
}

struct RelayBalance {
    var ok: Bool
    var username: String
    var remainingCredits: Int
    var usedCredits: Int
    var totalCredits: Int
    var enabled: Bool
    var message: String
}

struct RelayRedeem {
    var ok: Bool
    var message: String
    var remainingCredits: Int
    var token: String
}

struct AppSettings: Equatable {
    var aiBaseUrl: String = ""
    var aiApiKey: String = ""
    var aiModel: String = ""
    var aiTimeout: Double = 90
    var aiMock: Bool = false
    var dictOnlineEnabled: Bool = false
    var apiMode: String = RelayDefaults.modeRelay
    var relayUsername: String = ""
    var relayToken: String = ""

    var usingRelay: Bool { apiMode != RelayDefaults.modeCustom }

    func jsonString() -> String {
        let payload: [String: Any] = [
            "ai_base_url": usingRelay ? RelayDefaults.baseUrl : RelayDefaults.migrateLegacyBaseUrl(aiBaseUrl),
            "ai_api_key": usingRelay ? relayToken : aiApiKey,
            "ai_model": usingRelay ? RelayDefaults.model : aiModel,
            "ai_timeout": aiTimeout,
            "ai_mock": aiMock,
            "dict_online_enabled": dictOnlineEnabled
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let text = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return text
    }
}

struct Readiness {
    var aiReady: Bool
    var aiMock: Bool
    var model: String
    var message: String
}

enum JSONCodec {
    static let decoder = JSONDecoder()
    static let encoder = JSONEncoder()

    static func closeRead(_ raw: String) -> CloseReadResult {
        decode(raw, as: CloseReadResult.self) ?? CloseReadResult(ok: false, message: "精读结果读不出来。", mock: false, sentenceCount: 0, paragraphs: [], errorCode: "")
    }

    static func relayBalance(_ raw: String) -> RelayBalance {
        struct Payload: Codable {
            var ok: Bool?
            var username: String?
            var remaining_credits: Int?
            var used_credits: Int?
            var total_credits: Int?
            var enabled: Bool?
            var message: String?
        }
        let payload = decode(raw, as: Payload.self)
        return RelayBalance(
            ok: payload?.ok ?? false,
            username: payload?.username ?? "",
            remainingCredits: payload?.remaining_credits ?? 0,
            usedCredits: payload?.used_credits ?? 0,
            totalCredits: payload?.total_credits ?? 0,
            enabled: payload?.enabled ?? true,
            message: payload?.message ?? "余额结果读不出来。"
        )
    }

    static func relayRedeem(_ raw: String) -> RelayRedeem {
        struct Payload: Codable {
            var ok: Bool?
            var message: String?
            var remaining_credits: Int?
            var token: String?
        }
        let payload = decode(raw, as: Payload.self)
        return RelayRedeem(
            ok: payload?.ok ?? false,
            message: payload?.message ?? "兑换结果读不出来。",
            remainingCredits: payload?.remaining_credits ?? 0,
            token: payload?.token ?? ""
        )
    }

    static func lookup(_ raw: String) -> LookupResult {
        decode(raw, as: LookupResult.self) ?? LookupResult(ok: false, word: "", lemma: "", found: false, ipa: "", pos: "", senses: [], example: "", exampleZh: "", source: "", message: "查词结果读不出来。")
    }

    static func vocabState(_ raw: String) -> VocabLoad {
        if let state = decode(raw, as: VocabLoad.self) {
            return state
        }
        if let entries = decode(raw, as: [VocabEntry].self) {
            return VocabLoad(entries: entries, warning: "", corrupt: false)
        }
        if let failure = decode(raw, as: Failure.self), failure.ok == false {
            return VocabLoad(entries: [], warning: failure.message ?? "生词本读不出来。", corrupt: false)
        }
        return VocabLoad(entries: [], warning: "生词本读不出来。", corrupt: false)
    }

    static func readiness(_ raw: String) -> Readiness {
        struct Payload: Codable {
            var ai_ready: Bool?
            var ai_mock: Bool?
            var model: String?
            var message: String?
        }
        let payload = decode(raw, as: Payload.self)
        return Readiness(
            aiReady: payload?.ai_ready ?? false,
            aiMock: payload?.ai_mock ?? false,
            model: payload?.model ?? "",
            message: payload?.message ?? ""
        )
    }

    static func failureMessage(_ raw: String) -> String? {
        if decode(raw, as: [VocabEntry].self) != nil {
            return nil
        }
        if let failure = decode(raw, as: Failure.self), failure.ok == false {
            let message = failure.message ?? ""
            return message.isEmpty ? "生词本没有更新。" : message
        }
        return nil
    }

    static func vocabJSON(_ entry: VocabEntry) -> String {
        (try? String(data: encoder.encode(entry), encoding: .utf8)) ?? "{}"
    }

    private static func decode<T: Decodable>(_ raw: String, as type: T.Type) -> T? {
        guard let data = raw.data(using: .utf8) else { return nil }
        return try? decoder.decode(type, from: data)
    }

    private struct Failure: Codable {
        var ok: Bool?
        var message: String?
    }
}

enum WordMatch {
    static func sameWord(_ token: String, _ lemma: String) -> Bool {
        normalize(token) == lemma.lowercased()
    }

    static func tokenMatches(_ token: String, entry: VocabEntry) -> Bool {
        sameWord(token, entry.surface) || sameWord(token, entry.lemma)
    }

    private static func normalize(_ token: String) -> String {
        token.lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "‘", with: "'")
            .trimmingCharacters(in: CharacterSet(charactersIn: ".").union(.whitespacesAndNewlines))
    }
}

enum CleartextGuard {
    static func problem(for url: String) -> String? {
        let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        if !trimmed.lowercased().hasPrefix("http://") { return nil }
        let host = host(from: trimmed)
        if isLocalOrLan(host) { return nil }
        return "明文 HTTP 只允许本机或局域网地址。公网接口请使用 https://，避免把密钥发到明文连接。"
    }

    private static func host(from url: String) -> String {
        let rest = url.components(separatedBy: "://").dropFirst().joined(separator: "://")
        let authority = rest.split(separator: "/").first?.split(separator: "?").first.map(String.init) ?? ""
        if authority.hasPrefix("["), let end = authority.firstIndex(of: "]") {
            return String(authority[authority.index(after: authority.startIndex)..<end])
        }
        return authority.split(separator: ":").first.map(String.init) ?? ""
    }

    private static func isLocalOrLan(_ host: String) -> Bool {
        let value = host.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        if value == "localhost" || value.hasSuffix(".localhost") || value.hasSuffix(".local") {
            return true
        }
        let parts = value.split(separator: ".")
        if parts.count == 4, parts.allSatisfy({ Int($0) != nil }) {
            let nums = parts.compactMap { Int($0) }
            if nums.contains(where: { $0 < 0 || $0 > 255 }) { return false }
            return nums[0] == 10 || nums[0] == 127
                || (nums[0] == 192 && nums[1] == 168)
                || (nums[0] == 172 && (16...31).contains(nums[1]))
                || (nums[0] == 169 && nums[1] == 254)
        }
        if value == "::1" { return true }
        let first = value.split(separator: ":").first.map(String.init) ?? ""
        return first.hasPrefix("fc") || first.hasPrefix("fd") || value.hasPrefix("fe80:")
    }
}
