//! Platform-neutral JSON bridge shared by Android JNI, HarmonyOS NAPI, and iOS.
//! Android JNI symbols stay in `android_jni.rs`. HarmonyOS and iOS call the C ABI instead.

use crate::settings::Settings;
use crate::vocab::{self, VocabEntry};
use crate::{close_read, embedded_dictionary, sample_article};
use std::path::PathBuf;
use std::sync::OnceLock;

static DATA_DIR: OnceLock<PathBuf> = OnceLock::new();

fn data_dir() -> PathBuf {
    DATA_DIR.get().cloned().unwrap_or_else(|| PathBuf::from("."))
}

pub fn json_error(message: &str) -> String {
    serde_json::json!({"ok": false, "message": message}).to_string()
}

pub fn init(data_dir: &str) -> String {
    let _ = DATA_DIR.set(PathBuf::from(data_dir));
    let dict = embedded_dictionary();
    serde_json::json!({
        "ok": true,
        "lexicon_size": dict.lexicon.len(),
        "sample": sample_article(),
    })
    .to_string()
}

pub fn sample_article_text() -> String {
    sample_article().to_string()
}

pub fn close_read_json(text: &str, settings_json: &str) -> String {
    let settings = Settings::from_json(settings_json);
    let result = close_read(text, &settings, embedded_dictionary());
    serde_json::to_string(&result).unwrap_or_else(|_| json_error("精读结果写不出来。"))
}

pub fn lookup_json(word: &str, settings_json: &str) -> String {
    let settings = Settings::from_json(settings_json);
    let result = embedded_dictionary().lookup(word, &settings);
    serde_json::to_string(&result).unwrap_or_else(|_| json_error("查词失败。"))
}

pub fn readiness_json(settings_json: &str) -> String {
    let settings = Settings::from_json(settings_json);
    let ready = settings.readiness_message().is_none();
    serde_json::json!({
        "ok": true,
        "ai_ready": ready,
        "ai_mock": settings.ai_mock,
        "model": settings.ai_model,
        "message": settings.readiness_message().unwrap_or_default(),
        "lexicon_size": embedded_dictionary().lexicon.len(),
    })
    .to_string()
}

pub fn load_vocab_json() -> String {
    let state = vocab::load_vocab_state(&data_dir());
    serde_json::to_string(&state).unwrap_or_else(|_| json_error("生词本读不出来。"))
}

pub fn add_vocab_json(entry_json: &str) -> String {
    let parsed: Result<VocabEntry, _> = serde_json::from_str(entry_json);
    match parsed {
        Ok(entry) => match vocab::add_word(&data_dir(), entry) {
            Ok(vocab) => serde_json::to_string(&vocab).unwrap_or_else(|_| "[]".into()),
            Err(message) => json_error(&message),
        },
        Err(_) => json_error("这个词不能加入生词本。"),
    }
}

pub fn remove_vocab_json(lemma: &str) -> String {
    match vocab::remove_word(&data_dir(), lemma) {
        Ok(vocab) => serde_json::to_string(&vocab).unwrap_or_else(|_| "[]".into()),
        Err(message) => json_error(&message),
    }
}

pub fn clear_vocab_json() -> String {
    match vocab::clear_vocab(&data_dir()) {
        Ok(vocab) => serde_json::to_string(&vocab).unwrap_or_else(|_| "[]".into()),
        Err(message) => json_error(&message),
    }
}

pub fn import_vocab_json(text: &str) -> String {
    match crate::vocab_import::import_words(&data_dir(), text, embedded_dictionary()) {
        Ok(report) => serde_json::to_string(&report).unwrap_or_else(|_| json_error("生词本没有更新。")),
        Err(message) => json_error(&message),
    }
}

pub fn relay_balance_json(token: &str, base_url: &str) -> String {
    crate::relay::fetch_balance_json(token, base_url)
}

pub fn relay_redeem_json(payload: &str) -> String {
    crate::relay::redeem_json(payload)
}
