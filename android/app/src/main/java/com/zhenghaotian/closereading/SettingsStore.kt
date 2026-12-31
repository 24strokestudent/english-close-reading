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
        return AppSettings(
            aiBaseUrl = prefs.getString("ai_base_url", "") ?: "",
            aiApiKey = readApiKey(),
            aiModel = prefs.getString("ai_model", "") ?: "",
            aiTimeout = prefs.getFloat("ai_timeout", 90f).toDouble(),
            aiMock = prefs.getBoolean("ai_mock", false),
            dictOnlineEnabled = prefs.getBoolean("dict_online_enabled", false),
        )
    }

    fun save(settings: AppSettings) {
        writeApiKey(settings.aiApiKey.trim())
        prefs.edit()
            .putString("ai_base_url", settings.aiBaseUrl.trim())
            .putString("ai_model", settings.aiModel.trim())
            .putFloat("ai_timeout", settings.aiTimeout.toFloat())
            .putBoolean("ai_mock", settings.aiMock)
            .putBoolean("dict_online_enabled", settings.dictOnlineEnabled)
            .remove(LEGACY_KEY)
            .apply()
    }

    private fun migratePlaintextKeyIfNeeded() {
        val legacy = prefs.getString(LEGACY_KEY, null) ?: return
        if (!prefs.contains(ENC_KEY)) {
            writeApiKey(legacy)
        }
        prefs.edit().remove(LEGACY_KEY).apply()
    }

    private fun readApiKey(): String {
        val packed = prefs.getString(ENC_KEY, null) ?: return ""
        return try {
            decrypt(packed)
        } catch (_: Exception) {
            ""
        }
    }

    private fun writeApiKey(value: String) {
        if (value.isEmpty()) {
            prefs.edit().remove(ENC_KEY).remove(LEGACY_KEY).apply()
            return
        }
        prefs.edit().putString(ENC_KEY, encrypt(value)).remove(LEGACY_KEY).apply()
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
        private const val ANDROID_KEYSTORE = "AndroidKeyStore"
        private const val KEY_ALIAS = "close-reading-settings-aes"
        private const val TRANSFORMATION = "AES/GCM/NoPadding"
        private const val GCM_IV_LENGTH = 12
    }
}
