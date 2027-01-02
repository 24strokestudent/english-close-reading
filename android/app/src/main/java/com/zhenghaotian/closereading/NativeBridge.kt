package com.zhenghaotian.closereading

object NativeBridge {
    init {
        System.loadLibrary("close_reading")
    }

    @JvmStatic external fun init(dataDir: String): String
    @JvmStatic external fun sampleArticle(): String
    @JvmStatic external fun closeRead(text: String, settingsJson: String): String
    @JvmStatic external fun lookup(word: String, settingsJson: String): String
    @JvmStatic external fun readiness(settingsJson: String): String
    @JvmStatic external fun loadVocab(): String
    @JvmStatic external fun addVocab(entryJson: String): String
    @JvmStatic external fun removeVocab(lemma: String): String
    @JvmStatic external fun clearVocab(): String
    @JvmStatic external fun importVocab(text: String): String
    @JvmStatic external fun relayBalance(token: String, baseUrl: String): String
    @JvmStatic external fun relayRedeem(payloadJson: String): String
}
