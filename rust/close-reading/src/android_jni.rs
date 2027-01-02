//! JNI bridge used by the Android app. All payloads cross the boundary as JSON text.
//! HarmonyOS and iOS use the separate C ABI in `c_ffi.rs`, not these JNI symbols.

use crate::bridge;
use jni::objects::{JClass, JString};
use jni::sys::jstring;
use jni::JNIEnv;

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

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_init(
    mut env: JNIEnv,
    _class: JClass,
    data_dir: JString,
) -> jstring {
    let dir = jstring_to_string(&mut env, data_dir);
    to_jstring(&mut env, bridge::init(&dir))
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_sampleArticle(
    mut env: JNIEnv,
    _class: JClass,
) -> jstring {
    to_jstring(&mut env, bridge::sample_article_text())
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_closeRead(
    mut env: JNIEnv,
    _class: JClass,
    text: JString,
    settings_json: JString,
) -> jstring {
    let text = jstring_to_string(&mut env, text);
    let settings_json = jstring_to_string(&mut env, settings_json);
    to_jstring(&mut env, bridge::close_read_json(&text, &settings_json))
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_lookup(
    mut env: JNIEnv,
    _class: JClass,
    word: JString,
    settings_json: JString,
) -> jstring {
    let word = jstring_to_string(&mut env, word);
    let settings_json = jstring_to_string(&mut env, settings_json);
    to_jstring(&mut env, bridge::lookup_json(&word, &settings_json))
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_readiness(
    mut env: JNIEnv,
    _class: JClass,
    settings_json: JString,
) -> jstring {
    let settings_json = jstring_to_string(&mut env, settings_json);
    to_jstring(&mut env, bridge::readiness_json(&settings_json))
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_loadVocab(
    mut env: JNIEnv,
    _class: JClass,
) -> jstring {
    to_jstring(&mut env, bridge::load_vocab_json())
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_addVocab(
    mut env: JNIEnv,
    _class: JClass,
    entry_json: JString,
) -> jstring {
    let raw = jstring_to_string(&mut env, entry_json);
    to_jstring(&mut env, bridge::add_vocab_json(&raw))
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_removeVocab(
    mut env: JNIEnv,
    _class: JClass,
    lemma: JString,
) -> jstring {
    let lemma = jstring_to_string(&mut env, lemma);
    to_jstring(&mut env, bridge::remove_vocab_json(&lemma))
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_clearVocab(
    mut env: JNIEnv,
    _class: JClass,
) -> jstring {
    to_jstring(&mut env, bridge::clear_vocab_json())
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_importVocab(
    mut env: JNIEnv,
    _class: JClass,
    text: JString,
) -> jstring {
    let text = jstring_to_string(&mut env, text);
    to_jstring(&mut env, bridge::import_vocab_json(&text))
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_relayBalance(
    mut env: JNIEnv,
    _class: JClass,
    token: JString,
    base_url: JString,
) -> jstring {
    let token = jstring_to_string(&mut env, token);
    let base_url = jstring_to_string(&mut env, base_url);
    to_jstring(&mut env, bridge::relay_balance_json(&token, &base_url))
}

#[no_mangle]
pub extern "system" fn Java_com_zhenghaotian_closereading_NativeBridge_relayRedeem(
    mut env: JNIEnv,
    _class: JClass,
    payload: JString,
) -> jstring {
    let payload = jstring_to_string(&mut env, payload);
    to_jstring(&mut env, bridge::relay_redeem_json(&payload))
}
