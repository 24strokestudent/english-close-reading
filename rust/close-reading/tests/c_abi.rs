//! Shared C ABI used by HarmonyOS NAPI and the iOS Swift bridge.
#![cfg(any(feature = "ohos", feature = "ios"))]

use close_reading::c_ffi::{
    cr_add_vocab, cr_clear_vocab, cr_close_read, cr_free_string, cr_init, cr_load_vocab, cr_lookup,
    cr_readiness, cr_remove_vocab, cr_sample_article,
};
use serde_json::Value;
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::path::Path;
use std::sync::OnceLock;
use tempfile::TempDir;

fn take(ptr: *mut c_char) -> String {
    assert!(!ptr.is_null(), "C ABI returned a null string");
    let text = unsafe { CStr::from_ptr(ptr) }
        .to_string_lossy()
        .into_owned();
    cr_free_string(ptr);
    text
}

fn json(ptr: *mut c_char) -> Value {
    serde_json::from_str(&take(ptr)).expect("C ABI should return JSON")
}

fn cstr(value: &str) -> CString {
    CString::new(value).expect("test strings have no interior nul")
}

fn data_dir() -> &'static Path {
    static DIR: OnceLock<TempDir> = OnceLock::new();
    DIR.get_or_init(|| {
        let dir = tempfile::tempdir().expect("temp dir");
        let path = cstr(dir.path().to_str().expect("utf-8 path"));
        let init = json(cr_init(path.as_ptr()));
        assert_eq!(init["ok"], true);
        dir
    })
    .path()
}

#[test]
fn c_abi_init_and_sample_article() {
    let dir = data_dir();
    let path = cstr(dir.to_str().unwrap());
    let init = json(cr_init(path.as_ptr()));
    assert_eq!(init["ok"], true);
    assert!(init["lexicon_size"].as_u64().unwrap() > 1000);
    assert!(init["sample"].as_str().unwrap_or("").contains("Helen"));

    let sample = take(cr_sample_article());
    assert!(sample.contains("close reading"));
    assert!(sample.contains("liked"));
}

#[test]
fn c_abi_close_read_splits_offline_without_model() {
    let settings = cstr("{}");
    let text = cstr("The lake is quiet. Birds stay near the water.");
    let result = json(cr_close_read(text.as_ptr(), settings.as_ptr()));
    assert_eq!(result["ok"], false);
    assert!(result["sentence_count"].as_u64().unwrap_or(0) >= 2);
    let paragraphs = result["paragraphs"].as_array().expect("paragraphs");
    assert!(!paragraphs.is_empty());
    let first = &paragraphs[0]["sentences"][0];
    assert!(first["text"].as_str().unwrap_or("").contains("lake"));
    assert!(first["tokens"].as_array().map(|rows| !rows.is_empty()).unwrap_or(false));
    let message = result["message"].as_str().unwrap_or("");
    assert!(message.contains("设置") || message.contains("模型"));
}

#[test]
fn c_abi_lookup_liked_uses_override() {
    let settings = cstr("{}");
    let word = cstr("liked");
    let lookup = json(cr_lookup(word.as_ptr(), settings.as_ptr()));
    assert_eq!(lookup["ok"], true);
    assert_eq!(lookup["found"], true);
    assert_eq!(lookup["lemma"], "like");
    let senses = lookup["senses"].as_array().expect("senses");
    assert!(senses.iter().any(|sense| sense.as_str().unwrap_or("").contains("喜欢")));
    assert!(
        senses.iter().all(|sense| !sense.as_str().unwrap_or("").contains("可能")),
        "like/liked should not keep the inaccurate 可能 sense: {senses:?}"
    );
    assert_eq!(lookup["source"], "local");
}

#[test]
fn c_abi_vocab_add_list_remove_persists() {
    let dir = data_dir();
    let cleared = json(cr_clear_vocab());
    assert!(cleared.as_array().unwrap().is_empty());

    let entry = cstr(
        r#"{"lemma":"like","surface":"liked","ipa":"/laɪk/","pos":"v.","senses":["喜欢"],"example":"Most students like to read slowly.","exampleZh":"大多数学生喜欢慢慢读。"}"#,
    );
    let added = json(cr_add_vocab(entry.as_ptr()));
    assert!(added
        .as_array()
        .unwrap()
        .iter()
        .any(|item| item["lemma"] == "like" && item["surface"] == "liked"));

    let loaded = json(cr_load_vocab());
    assert_eq!(loaded["corrupt"], false);
    assert_eq!(loaded["entries"][0]["lemma"], "like");
    assert!(dir.join("vocab.json").exists());

    let lemma = cstr("like");
    let removed = json(cr_remove_vocab(lemma.as_ptr()));
    assert!(removed.as_array().unwrap().is_empty());

    let empty = json(cr_load_vocab());
    assert!(empty["entries"].as_array().unwrap().is_empty());
}

#[test]
fn c_abi_rejects_public_cleartext_and_allows_local_http() {
    let public = json(cr_readiness(
        cstr(r#"{"ai_base_url":"http://example.com/v1","ai_api_key":"secret","ai_model":"demo"}"#).as_ptr(),
    ));
    assert_eq!(public["ai_ready"], false);
    assert!(public["message"].as_str().unwrap_or("").contains("https://"));

    let local = json(cr_readiness(
        cstr(r#"{"ai_base_url":"http://127.0.0.1:11434/v1","ai_api_key":"ollama","ai_model":"qwen2.5:7b"}"#)
            .as_ptr(),
    ));
    assert_eq!(local["ai_ready"], true);

    let lan = json(cr_readiness(
        cstr(r#"{"ai_base_url":"http://192.168.1.8:11434/v1","ai_api_key":"ollama","ai_model":"qwen2.5:7b"}"#)
            .as_ptr(),
    ));
    assert_eq!(lan["ai_ready"], true);

    let https = json(cr_readiness(
        cstr(r#"{"ai_base_url":"https://api.openai.com/v1","ai_api_key":"sk-test","ai_model":"gpt-4o-mini"}"#)
            .as_ptr(),
    ));
    assert_eq!(https["ai_ready"], true);
}

#[test]
fn c_abi_null_and_invalid_inputs_do_not_crash() {
    let _ = data_dir();
    cr_free_string(std::ptr::null_mut());

    let init = json(cr_init(std::ptr::null()));
    assert_eq!(init["ok"], true);

    let empty_read = json(cr_close_read(std::ptr::null(), std::ptr::null()));
    assert_eq!(empty_read["ok"], false);
    assert!(empty_read["message"].as_str().unwrap_or("").contains("空"));

    let empty_lookup = json(cr_lookup(std::ptr::null(), std::ptr::null()));
    assert_eq!(empty_lookup["ok"], false);

    let bad_vocab = json(cr_add_vocab(std::ptr::null()));
    assert_eq!(bad_vocab["ok"], false);

    let invalid_entry = cstr("{not-json");
    let rejected = json(cr_add_vocab(invalid_entry.as_ptr()));
    assert_eq!(rejected["ok"], false);

    let readiness = json(cr_readiness(std::ptr::null()));
    assert_eq!(readiness["ok"], true);
    assert_eq!(readiness["ai_ready"], false);

    let lost = cstr("notawordxyz");
    let missing = json(cr_lookup(lost.as_ptr(), cstr("{}").as_ptr()));
    assert_eq!(missing["ok"], true);
    assert_eq!(missing["found"], false);
}
