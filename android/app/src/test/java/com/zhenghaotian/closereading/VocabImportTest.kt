package com.zhenghaotian.closereading

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import java.nio.charset.Charset

class VocabImportTest {
    @Test
    fun parsesImportCounts() {
        val parsed = parseVocabImport(
            """{"ok":true,"added":12,"skipped":3,"rejected":1,"overflow":0,"message":"已加入 12 个，跳过重复 3 个，无效 1 个。"}""",
        )
        assertTrue(parsed.ok)
        assertEquals(12, parsed.added)
        assertEquals(3, parsed.skipped)
        assertEquals(1, parsed.rejected)
        assertEquals(0, parsed.overflow)
        assertTrue(parsed.message.contains("已加入 12 个"))
    }

    @Test
    fun parsesImportFailure() {
        val parsed = parseVocabImport("""{"ok":false,"message":"生词本文件损坏，已备份为 vocab.json.corrupt。修好或确认后再保存，避免覆盖坏文件。"}""")
        assertFalse(parsed.ok)
        assertTrue(parsed.message.contains("损坏"))
    }

    @Test
    fun decodesUtf8BomAndGbkWordLists() {
        val utf8 = byteArrayOf(0xEF.toByte(), 0xBB.toByte(), 0xBF.toByte()) + "abandon 放弃\n".toByteArray(Charsets.UTF_8)
        assertEquals("abandon 放弃\n", decodeImportedWordList(utf8))

        val gbk = "ability 能力\n".toByteArray(Charset.forName("GBK"))
        assertEquals("ability 能力\n", decodeImportedWordList(gbk))
    }

    @Test
    fun parsesOverflowAndMalformedImportResults() {
        val overflow = parseVocabImport(
            """{"ok":true,"added":1,"skipped":0,"rejected":0,"overflow":2,"message":"已加入 1 个，跳过重复 0 个，无效 0 个。生词本已满，另有 2 个没有加入。"}""",
        )
        assertTrue(overflow.ok)
        assertEquals(2, overflow.overflow)
        assertTrue(overflow.message.contains("生词本已满"))

        val malformed = parseVocabImport("{")
        assertFalse(malformed.ok)
        assertEquals("导入结果读不出来。", malformed.message)

        val missingOk = parseVocabImport("""{"added":4,"message":"已加入 4 个，跳过重复 0 个，无效 0 个。"}""")
        assertTrue(missingOk.ok)
        assertEquals(4, missingOk.added)
    }

    @Test
    fun decodesPlainUtf8AndRejectsOversizedFiles() {
        assertEquals("abandon\nability\n", decodeImportedWordList("abandon\nability\n".toByteArray(Charsets.UTF_8)))
        assertEquals("", decodeImportedWordList(ByteArray(0)))

        try {
            decodeImportedWordList(ByteArray(MAX_IMPORT_BYTES + 1))
            fail("oversized import should be rejected")
        } catch (error: IllegalArgumentException) {
            assertTrue(error.message.orEmpty().contains("太大"))
        }
    }
}
