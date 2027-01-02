package com.zhenghaotian.closereading

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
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
}
