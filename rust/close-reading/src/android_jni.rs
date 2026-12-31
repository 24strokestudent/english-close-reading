//! JNI bridge used by the Android app. All payloads cross the boundary as JSON text.

use crate::settings::Settings;
use crate::vocab::{self, VocabEntry};
use crate::{close_read, embedded_dictionary, sample_article};
use jni::objects::{JClass, JString};
use jni::sys::jstring;
use jni::JNIEnv;
use std::path::PathBuf;
use std::sync::OnceLock;

static DATA_DIR: OnceLock<PathBuf> = OnceLock::new();

fn data_dir() -> PathBuf {
    DATA_DIR.get().cloned().unwrap_or_else(|| PathBuf::from("."))
}

fn jstring_to_string(env: &mut JNIEnv, value: JString) -> String {
    env.get_string(&value)
        .map(|s| s.into())
        .unwrap_or_default()
}

fn to_jstring(env: &mut JNIEnv, value: String) -> jstring {
    env.new_string(value)
        .map(|s| s.into_raw())
        .unwrap_or(std::ptr::null_mut())
}

fn json_error(message: &str) -> String {
    serde_json::json!({"ok": false, "message": message}).to_string()
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_init(
    mut env: JNIEnv,
    _class: JClass,
    data_dir: JString,
) -> jstring {
    let dir = jstring_to_string(&mut env, data_dir);
    let _ = DATA_DIR.set(PathBuf::from(dir));
    let dict = embedded_dictionary();
    to_jstring(
        &mut env,
        serde_json::json!({
            "ok": true,
            "lexicon_size": dict.lexicon.len(),
            "sample": sample_article(),
        })
        .to_string(),
    )
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_sampleArticle(
    mut env: JNIEnv,
    _class: JClass,
) -> jstring {
    to_jstring(&mut env, sample_article().to_string())
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_closeRead(
    mut env: JNIEnv,
    _class: JClass,
    text: JString,
    settings_json: JString,
) -> jstring {
    let text = jstring_to_string(&mut env, text);
    let settings = Settings::from_json(&jstring_to_string(&mut env, settings_json));
    let result = close_read(&text, &settings, embedded_dictionary());
    to_jstring(
        &mut env,
        serde_json::to_string(&result).unwrap_or_else(|_| json_error("精读结果写不出来。")),
    )
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_lookup(
    mut env: JNIEnv,
    _class: JClass,
    word: JString,
    settings_json: JString,
) -> jstring {
    let word = jstring_to_string(&mut env, word);
    let settings = Settings::from_json(&jstring_to_string(&mut env, settings_json));
    let result = embedded_dictionary().lookup(&word, &settings);
    to_jstring(
        &mut env,
        serde_json::to_string(&result).unwrap_or_else(|_| json_error("查词失败。")),
    )
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_readiness(
    mut env: JNIEnv,
    _class: JClass,
    settings_json: JString,
) -> jstring {
    let settings = Settings::from_json(&jstring_to_string(&mut env, settings_json));
    let ready = settings.readiness_message().is_none();
    to_jstring(
        &mut env,
        serde_json::json!({
            "ok": true,
            "ai_ready": ready,
            "ai_mock": settings.ai_mock,
            "model": settings.ai_model,
            "message": settings.readiness_message().unwrap_or_default(),
            "lexicon_size": embedded_dictionary().lexicon.len(),
        })
        .to_string(),
    )
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_loadVocab(
    mut env: JNIEnv,
    _class: JClass,
) -> jstring {
    let state = vocab::load_vocab_state(&data_dir());
    to_jstring(
        &mut env,
        serde_json::to_string(&state).unwrap_or_else(|_| {
            json_error("生词本读不出来。")
        }),
    )
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_addVocab(
    mut env: JNIEnv,
    _class: JClass,
    entry_json: JString,
) -> jstring {
    let raw = jstring_to_string(&mut env, entry_json);
    let parsed: Result<VocabEntry, _> = serde_json::from_str(&raw);
    match parsed {
        Ok(entry) => match vocab::add_word(&data_dir(), entry) {
            Ok(vocab) => to_jstring(&mut env, serde_json::to_string(&vocab).unwrap_or_else(|_| "[]".into())),
            Err(message) => to_jstring(&mut env, json_error(&message)),
        },
        Err(_) => to_jstring(&mut env, json_error("这个词不能加入生词本。")),
    }
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_removeVocab(
    mut env: JNIEnv,
    _class: JClass,
    lemma: JString,
) -> jstring {
    let lemma = jstring_to_string(&mut env, lemma);
    match vocab::remove_word(&data_dir(), &lemma) {
        Ok(vocab) => to_jstring(&mut env, serde_json::to_string(&vocab).unwrap_or_else(|_| "[]".into())),
        Err(message) => to_jstring(&mut env, json_error(&message)),
    }
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_clearVocab(
    mut env: JNIEnv,
    _class: JClass,
) -> jstring {
    match vocab::clear_vocab(&data_dir()) {
        Ok(vocab) => to_jstring(&mut env, serde_json::to_string(&vocab).unwrap_or_else(|_| "[]".into())),
        Err(message) => to_jstring(&mut env, json_error(&message)),
    }
}
