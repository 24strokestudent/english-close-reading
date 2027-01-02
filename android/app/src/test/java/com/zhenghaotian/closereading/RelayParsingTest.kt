package com.zhenghaotian.closereading

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class RelayParsingTest {
    @Test
    fun parsesBalanceSuccess() {
        val parsed = parseRelayBalance(
            """{"ok":true,"username":"小明","remaining_credits":300,"used_credits":0,"total_credits":300,"enabled":true}""",
        )
        assertTrue(parsed.ok)
        assertEquals("小明", parsed.username)
        assertEquals(300, parsed.remainingCredits)
        assertEquals(0, parsed.usedCredits)
        assertEquals(300, parsed.totalCredits)
        assertTrue(parsed.enabled)
    }

    @Test
    fun parsesBalanceErrorMessage() {
        val parsed = parseRelayBalance(
            """{"ok":false,"error_code":"relay_unauthorized","message":"密钥无效或已停用。请重新登录，或兑换新的充值卡。"}""",
        )
        assertFalse(parsed.ok)
        assertTrue(parsed.message.contains("密钥无效"))
        assertEquals("relay_unauthorized", parsed.errorCode)
    }

    @Test
    fun parsesRegisterAndTopup() {
        val registered = parseRelayRedeem(
            """{"ok":true,"message":"开户成功","remaining_credits":300,"token":"rd_test_token"}""",
        )
        assertTrue(registered.ok)
        assertEquals(300, registered.remainingCredits)
        assertEquals("rd_test_token", registered.token)

        val topped = parseRelayRedeem("""{"ok":true,"message":"充值成功","remaining_credits":600}""")
        assertTrue(topped.ok)
        assertEquals(600, topped.remainingCredits)
        assertEquals("", topped.token)
    }

    @Test
    fun parsesCloseReadQuotaError() {
        val parsed = parseCloseRead(
            """{"ok":false,"error_code":"quota_exhausted","message":"剩余次数不足，请充值或更换兑换码。","mock":false,"sentence_count":0,"paragraphs":[]}""",
        )
        assertFalse(parsed.ok)
        assertEquals("quota_exhausted", parsed.errorCode)
        assertTrue(quotaExhausted(parsed))
    }

    @Test
    fun relayModeUsesBuiltInEndpointWithoutDroppingCustomFields() {
        val settings = AppSettings(
            aiBaseUrl = "https://api.openai.com/v1",
            aiApiKey = "sk-custom",
            aiModel = "gpt-4o-mini",
            apiMode = API_MODE_RELAY,
            relayUsername = "reader",
            relayToken = "rd_live",
        )
        assertEquals(RELAY_BASE_URL, settings.effectiveBaseUrl())
        assertEquals("rd_live", settings.effectiveApiKey())
        assertEquals(RELAY_MODEL, settings.effectiveModel())
        assertTrue(settings.toJson().contains(RELAY_BASE_URL))
        assertTrue(settings.toJson().contains("rd_live"))

        val custom = settings.copy(apiMode = API_MODE_CUSTOM)
        assertEquals("https://api.openai.com/v1", custom.effectiveBaseUrl())
        assertEquals("sk-custom", custom.effectiveApiKey())
        assertEquals("gpt-4o-mini", custom.effectiveModel())
        assertTrue(custom.toJson().contains("sk-custom"))
    }

    @Test
    fun migratesLegacyRelayBaseUrlWithOptionalTrailingSlash() {
        assertEquals("https://reading.24strokestudent.tech/reading/v1", RELAY_BASE_URL)
        assertEquals("https://47-111-75-60.sslip.io/reading/v1", LEGACY_RELAY_BASE_URL)
        assertEquals(RELAY_BASE_URL, migrateLegacyRelayBaseUrl(LEGACY_RELAY_BASE_URL))
        assertEquals(RELAY_BASE_URL, migrateLegacyRelayBaseUrl("$LEGACY_RELAY_BASE_URL/"))
        assertEquals(RELAY_BASE_URL, migrateLegacyRelayBaseUrl("  $LEGACY_RELAY_BASE_URL/  "))
        assertEquals(RELAY_BASE_URL, migrateLegacyRelayBaseUrl(RELAY_BASE_URL))
        assertEquals("https://api.openai.com/v1", migrateLegacyRelayBaseUrl("https://api.openai.com/v1"))

        val custom = AppSettings(
            aiBaseUrl = "$LEGACY_RELAY_BASE_URL/",
            aiApiKey = "rd_saved",
            aiModel = RELAY_MODEL,
            apiMode = API_MODE_CUSTOM,
        )
        assertEquals(RELAY_BASE_URL, custom.effectiveBaseUrl())
        assertTrue(custom.toJson().contains(RELAY_BASE_URL))
        assertFalse(custom.toJson().contains("sslip.io"))
    }

    @Test
    fun parsesMalformedAndFailedRedeemPayloads() {
        val malformedBalance = parseRelayBalance("{")
        assertFalse(malformedBalance.ok)
        assertEquals("relay_bad_response", malformedBalance.errorCode)
        assertTrue(malformedBalance.message.contains("读不出来"))

        val missingEnabled = parseRelayBalance(
            """{"ok":true,"username":"reader","remaining_credits":12,"used_credits":3,"total_credits":15}""",
        )
        assertTrue(missingEnabled.ok)
        assertTrue(missingEnabled.enabled)
        assertEquals(12, missingEnabled.remainingCredits)

        val failedRedeem = parseRelayRedeem(
            """{"ok":false,"error_code":"relay_conflict","message":"这个用户名已被使用。请换一个用户名，或改用续费充值。"}""",
        )
        assertFalse(failedRedeem.ok)
        assertEquals("relay_conflict", failedRedeem.errorCode)
        assertTrue(failedRedeem.message.contains("用户名已被使用"))
        assertEquals("", failedRedeem.token)

        val malformedRedeem = parseRelayRedeem("not-json")
        assertFalse(malformedRedeem.ok)
        assertEquals("relay_bad_response", malformedRedeem.errorCode)
        assertTrue(malformedRedeem.message.contains("读不出来"))
    }

    @Test
    fun quotaExhaustedMatchesTheServerMessageWithoutAnErrorCode() {
        val parsed = parseCloseRead(
            """{"ok":false,"message":"剩余次数不足，请充值或更换兑换码。","mock":false,"sentence_count":0,"paragraphs":[]}""",
        )
        assertFalse(parsed.ok)
        assertEquals("", parsed.errorCode)
        assertTrue(quotaExhausted(parsed))
    }
}
