package com.zhenghaotian.closereading

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class SettingsStore(context: Context) {
    private val prefs = context.getSharedPreferences("close-reading-settings", Context.MODE_PRIVATE)

    fun load(): AppSettings {
        migratePlaintextKeyIfNeeded()
        val storedBaseUrl = prefs.getString("ai_base_url", "") ?: ""
        val baseUrl = migrateLegacyRelayBaseUrl(storedBaseUrl)
        if (baseUrl != storedBaseUrl && storedBaseUrl.trim().trimEnd('/') == LEGACY_RELAY_BASE_URL) {
            prefs.edit().putString("ai_base_url", baseUrl).apply()
        }
        val apiKey = readSecret(ENC_KEY)
        val model = prefs.getString("ai_model", "") ?: ""
        val storedMode = prefs.getString("api_mode", null)
        val customConfigured = baseUrl.isNotBlank() || model.isNotBlank() || apiKey.isNotBlank()
        return AppSettings(
            aiBaseUrl = baseUrl,
            aiApiKey = apiKey,
            aiModel = model,
            aiTimeout = prefs.getFloat("ai_timeout", 90f).toDouble(),
            aiMock = prefs.getBoolean("ai_mock", false),
            dictOnlineEnabled = prefs.getBoolean("dict_online_enabled", false),
            apiMode = storedMode ?: if (customConfigured) API_MODE_CUSTOM else API_MODE_RELAY,
            relayUsername = prefs.getString("relay_username", "") ?: "",
            relayToken = readSecret(RELAY_ENC_KEY),
        )
    }

    fun save(settings: AppSettings) {
        writeSecret(ENC_KEY, settings.aiApiKey.trim())
        writeSecret(RELAY_ENC_KEY, settings.relayToken.trim())
        prefs.edit()
            .putString("ai_base_url", settings.aiBaseUrl.trim())
            .putString("ai_model", settings.aiModel.trim())
            .putFloat("ai_timeout", settings.aiTimeout.toFloat())
            .putBoolean("ai_mock", settings.aiMock)
            .putBoolean("dict_online_enabled", settings.dictOnlineEnabled)
            .putString("api_mode", if (settings.usingRelay()) API_MODE_RELAY else API_MODE_CUSTOM)
            .putString("relay_username", settings.relayUsername.trim())
            .remove(LEGACY_KEY)
            .apply()
    }

    private fun migratePlaintextKeyIfNeeded() {
        val legacy = prefs.getString(LEGACY_KEY, null) ?: return
        if (!prefs.contains(ENC_KEY)) {
            writeSecret(ENC_KEY, legacy)
        }
        prefs.edit().remove(LEGACY_KEY).apply()
    }

    private fun readSecret(prefKey: String): String {
        val packed = prefs.getString(prefKey, null) ?: return ""
        return try {
            decrypt(packed)
        } catch (_: Exception) {
            ""
        }
    }

    private fun writeSecret(prefKey: String, value: String) {
        if (value.isEmpty()) {
            prefs.edit().remove(prefKey).apply()
            if (prefKey == ENC_KEY) {
                prefs.edit().remove(LEGACY_KEY).apply()
            }
            return
        }
        val editor = prefs.edit().putString(prefKey, encrypt(value))
        if (prefKey == ENC_KEY) {
            editor.remove(LEGACY_KEY)
        }
        editor.apply()
    }

    private fun encrypt(plain: String): String {
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, secretKey())
        val iv = cipher.iv
        val encrypted = cipher.doFinal(plain.toByteArray(Charsets.UTF_8))
        return Base64.encodeToString(iv + encrypted, Base64.NO_WRAP)
    }

    private fun decrypt(packed: String): String {
        val bytes = Base64.decode(packed, Base64.NO_WRAP)
        val iv = bytes.copyOfRange(0, GCM_IV_LENGTH)
        val encrypted = bytes.copyOfRange(GCM_IV_LENGTH, bytes.size)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, secretKey(), GCMParameterSpec(128, iv))
        return String(cipher.doFinal(encrypted), Charsets.UTF_8)
    }

    private fun secretKey(): SecretKey {
        val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        val existing = keyStore.getKey(KEY_ALIAS, null) as? SecretKey
        if (existing != null) return existing
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        generator.init(
            KeyGenParameterSpec.Builder(
                KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build(),
        )
        return generator.generateKey()
    }

    companion object {
        private const val LEGACY_KEY = "ai_api_key"
        private const val ENC_KEY = "ai_api_key_enc"
        private const val RELAY_ENC_KEY = "relay_token_enc"
        private const val ANDROID_KEYSTORE = "AndroidKeyStore"
        private const val KEY_ALIAS = "close-reading-settings-aes"
        private const val TRANSFORMATION = "AES/GCM/NoPadding"
        private const val GCM_IV_LENGTH = 12
    }
}
