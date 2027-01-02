package com.zhenghaotian.closereading

import org.json.JSONArray
import org.json.JSONObject

data class TokenSpan(val text: String, val word: Boolean)

data class PackedSentence(
    val id: Int,
    val text: String,
    val translation: String,
    val note: String,
    val tokens: List<TokenSpan>,
)

data class PackedParagraph(val sentences: List<PackedSentence>)

data class CloseReadResult(
    val ok: Boolean,
    val message: String,
    val mock: Boolean,
    val sentenceCount: Int,
    val paragraphs: List<PackedParagraph>,
    val errorCode: String = "",
)

data class LookupResult(
    val ok: Boolean,
    val word: String,
    val lemma: String,
    val found: Boolean,
    val ipa: String,
    val pos: String,
    val senses: List<String>,
    val example: String,
    val exampleZh: String,
    val source: String,
    val message: String,
)

data class VocabEntry(
    val lemma: String,
    val surface: String,
    val ipa: String,
    val pos: String,
    val senses: List<String>,
    val example: String,
    val exampleZh: String,
)

const val RELAY_BASE_URL = "https://reading.24strokestudent.tech/reading/v1"
const val LEGACY_RELAY_BASE_URL = "https://47-111-75-60.sslip.io/reading/v1"
const val RELAY_MODEL = "qwen3.7-flash"
const val RELAY_REDEEM_PAGE = "https://reading.24strokestudent.tech/reading/redeem"

fun migrateLegacyRelayBaseUrl(raw: String): String {
    val trimmed = raw.trim()
    return if (trimmed.trimEnd('/') == LEGACY_RELAY_BASE_URL) RELAY_BASE_URL else trimmed
}
const val API_MODE_RELAY = "relay"
const val API_MODE_CUSTOM = "custom"

data class AppSettings(
    val aiBaseUrl: String = "",
    val aiApiKey: String = "",
    val aiModel: String = "",
    val aiTimeout: Double = 90.0,
    val aiMock: Boolean = false,
    val dictOnlineEnabled: Boolean = false,
    val apiMode: String = API_MODE_RELAY,
    val relayUsername: String = "",
    val relayToken: String = "",
) {
    fun usingRelay(): Boolean = apiMode != API_MODE_CUSTOM

    fun effectiveBaseUrl(): String = if (usingRelay()) RELAY_BASE_URL else migrateLegacyRelayBaseUrl(aiBaseUrl)

    fun effectiveApiKey(): String = if (usingRelay()) relayToken else aiApiKey

    fun effectiveModel(): String = if (usingRelay()) RELAY_MODEL else aiModel

    fun toJson(): String = JSONObject()
        .put("ai_base_url", effectiveBaseUrl())
        .put("ai_api_key", effectiveApiKey())
        .put("ai_model", effectiveModel())
        .put("ai_timeout", aiTimeout)
        .put("ai_mock", aiMock)
        .put("dict_online_enabled", dictOnlineEnabled)
        .toString()
}

data class RelayBalance(
    val ok: Boolean,
    val username: String,
    val remainingCredits: Int,
    val usedCredits: Int,
    val totalCredits: Int,
    val enabled: Boolean,
    val message: String,
    val errorCode: String,
)

data class RelayRedeem(
    val ok: Boolean,
    val message: String,
    val remainingCredits: Int,
    val token: String,
    val errorCode: String,
)

fun parseCloseRead(raw: String): CloseReadResult {
    val obj = JSONObject(raw)
    val paragraphs = mutableListOf<PackedParagraph>()
    val paragraphArray = obj.optJSONArray("paragraphs") ?: JSONArray()
    for (i in 0 until paragraphArray.length()) {
        val paragraph = paragraphArray.optJSONObject(i) ?: continue
        val sentences = mutableListOf<PackedSentence>()
        val sentenceArray = paragraph.optJSONArray("sentences") ?: JSONArray()
        for (j in 0 until sentenceArray.length()) {
            val sentence = sentenceArray.optJSONObject(j) ?: continue
            val tokens = mutableListOf<TokenSpan>()
            val tokenArray = sentence.optJSONArray("tokens") ?: JSONArray()
            for (k in 0 until tokenArray.length()) {
                val token = tokenArray.optJSONObject(k) ?: continue
                tokens += TokenSpan(token.optString("text"), token.optBoolean("word"))
            }
            sentences += PackedSentence(
                id = sentence.optInt("id"),
                text = sentence.optString("text"),
                translation = sentence.optString("translation"),
                note = sentence.optString("note"),
                tokens = tokens,
            )
        }
        paragraphs += PackedParagraph(sentences)
    }
    return CloseReadResult(
        ok = obj.optBoolean("ok"),
        message = obj.optString("message"),
        mock = obj.optBoolean("mock"),
        sentenceCount = obj.optInt("sentence_count"),
        paragraphs = paragraphs,
        errorCode = obj.optString("error_code"),
    )
}

fun parseRelayBalance(raw: String): RelayBalance {
    return try {
        val obj = JSONObject(raw)
        RelayBalance(
            ok = obj.optBoolean("ok"),
            username = obj.optString("username"),
            remainingCredits = obj.optInt("remaining_credits"),
            usedCredits = obj.optInt("used_credits"),
            totalCredits = obj.optInt("total_credits"),
            enabled = if (obj.has("enabled")) obj.optBoolean("enabled") else true,
            message = obj.optString("message"),
            errorCode = obj.optString("error_code"),
        )
    } catch (_: Exception) {
        RelayBalance(false, "", 0, 0, 0, false, "余额结果读不出来。", "relay_bad_response")
    }
}

fun parseRelayRedeem(raw: String): RelayRedeem {
    return try {
        val obj = JSONObject(raw)
        RelayRedeem(
            ok = obj.optBoolean("ok"),
            message = obj.optString("message"),
            remainingCredits = obj.optInt("remaining_credits"),
            token = obj.optString("token"),
            errorCode = obj.optString("error_code"),
        )
    } catch (_: Exception) {
        RelayRedeem(false, "兑换结果读不出来。", 0, "", "relay_bad_response")
    }
}

fun quotaExhausted(result: CloseReadResult): Boolean {
    return result.errorCode == "quota_exhausted" || result.message.contains("剩余次数不足")
}

fun parseLookup(raw: String): LookupResult {
    val obj = JSONObject(raw)
    return LookupResult(
        ok = obj.optBoolean("ok"),
        word = obj.optString("word"),
        lemma = obj.optString("lemma"),
        found = obj.optBoolean("found"),
        ipa = obj.optString("ipa"),
        pos = obj.optString("pos"),
        senses = jsonStrings(obj.optJSONArray("senses")),
        example = obj.optString("example"),
        exampleZh = obj.optString("example_zh"),
        source = obj.optString("source"),
        message = obj.optString("message"),
    )
}

data class VocabLoad(
    val entries: List<VocabEntry>,
    val warning: String,
    val corrupt: Boolean,
)

fun parseVocabState(raw: String): VocabLoad {
    return try {
        val obj = JSONObject(raw)
        VocabLoad(
            entries = parseVocabArray(obj.optJSONArray("entries") ?: JSONArray()),
            warning = obj.optString("warning"),
            corrupt = obj.optBoolean("corrupt"),
        )
    } catch (_: Exception) {
        VocabLoad(parseVocab(raw), "", false)
    }
}

fun parseVocab(raw: String): List<VocabEntry> {
    val array = try {
        JSONArray(raw)
    } catch (_: Exception) {
        return emptyList()
    }
    return parseVocabArray(array)
}

private fun parseVocabArray(array: JSONArray): List<VocabEntry> {
    val items = mutableListOf<VocabEntry>()
    for (i in 0 until array.length()) {
        val obj = array.optJSONObject(i) ?: continue
        val lemma = obj.optString("lemma")
        if (lemma.isBlank()) continue
        items += VocabEntry(
            lemma = lemma,
            surface = obj.optString("surface"),
            ipa = obj.optString("ipa"),
            pos = obj.optString("pos"),
            senses = jsonStrings(obj.optJSONArray("senses")),
            example = obj.optString("example"),
            exampleZh = obj.optString("exampleZh").ifBlank { obj.optString("example_zh") },
        )
    }
    return items
}

fun vocabToJson(entry: VocabEntry): String = JSONObject()
    .put("lemma", entry.lemma)
    .put("surface", entry.surface)
    .put("ipa", entry.ipa)
    .put("pos", entry.pos)
    .put("senses", JSONArray(entry.senses))
    .put("example", entry.example)
    .put("exampleZh", entry.exampleZh)
    .toString()

private fun jsonStrings(array: JSONArray?): List<String> {
    if (array == null) return emptyList()
    val items = mutableListOf<String>()
    for (i in 0 until array.length()) {
        val value = array.optString(i)
        if (value.isNotBlank()) items += value
    }
    return items
}
