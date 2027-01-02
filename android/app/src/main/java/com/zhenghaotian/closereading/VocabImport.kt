package com.zhenghaotian.closereading

import org.json.JSONObject
import java.nio.ByteBuffer
import java.nio.charset.CharacterCodingException
import java.nio.charset.Charset
import java.nio.charset.CodingErrorAction

internal const val MAX_IMPORT_BYTES = 2_000_000

data class VocabImportResult(
    val ok: Boolean,
    val added: Int,
    val skipped: Int,
    val rejected: Int,
    val overflow: Int,
    val message: String,
)

fun parseVocabImport(raw: String): VocabImportResult {
    return try {
        val obj = JSONObject(raw)
        VocabImportResult(
            ok = if (obj.has("ok")) obj.optBoolean("ok") else true,
            added = obj.optInt("added"),
            skipped = obj.optInt("skipped"),
            rejected = obj.optInt("rejected"),
            overflow = obj.optInt("overflow"),
            message = obj.optString("message").ifBlank {
                if (obj.has("ok") && !obj.optBoolean("ok")) "生词本没有更新。" else ""
            },
        )
    } catch (_: Exception) {
        VocabImportResult(false, 0, 0, 0, 0, "导入结果读不出来。")
    }
}

fun decodeImportedWordList(bytes: ByteArray): String {
    if (bytes.size > MAX_IMPORT_BYTES) {
        throw IllegalArgumentException("导入文件太大，请拆成较小的词表再试。")
    }
    val payload = if (bytes.size >= 3 &&
        bytes[0] == 0xEF.toByte() &&
        bytes[1] == 0xBB.toByte() &&
        bytes[2] == 0xBF.toByte()
    ) {
        bytes.copyOfRange(3, bytes.size)
    } else {
        bytes
    }
    return try {
        Charsets.UTF_8.newDecoder()
            .onMalformedInput(CodingErrorAction.REPORT)
            .onUnmappableCharacter(CodingErrorAction.REPORT)
            .decode(ByteBuffer.wrap(payload))
            .toString()
    } catch (_: CharacterCodingException) {
        String(payload, Charset.forName("GBK"))
    }
}
