//! C ABI shared by the HarmonyOS NAPI wrapper and the iOS Swift bridge.
//! This is not the Android JNI layer.
//! Returned strings are owned by the caller and must be released with `cr_free_string`.

use crate::bridge;
use std::ffi::{CStr, CString};
use std::os::raw::c_char;

fn read_cstr(ptr: *const c_char) -> String {
    if ptr.is_null() {
        return String::new();
    }
    unsafe { CStr::from_ptr(ptr) }
        .to_string_lossy()
        .into_owned()
}

fn write_cstr(value: String) -> *mut c_char {
    let cleaned = value.replace('\0', "");
    CString::new(cleaned)
        .unwrap_or_else(|_| CString::new("").expect("empty string has no interior nul"))
        .into_raw()
}

#[no_mangle]
pub extern "C" fn cr_init(data_dir: *const c_char) -> *mut c_char {
    write_cstr(bridge::init(&read_cstr(data_dir)))
}

#[no_mangle]
pub extern "C" fn cr_sample_article() -> *mut c_char {
    write_cstr(bridge::sample_article_text())
}

#[no_mangle]
pub extern "C" fn cr_close_read(text: *const c_char, settings_json: *const c_char) -> *mut c_char {
    write_cstr(bridge::close_read_json(
        &read_cstr(text),
        &read_cstr(settings_json),
    ))
}

#[no_mangle]
pub extern "C" fn cr_lookup(word: *const c_char, settings_json: *const c_char) -> *mut c_char {
    write_cstr(bridge::lookup_json(
        &read_cstr(word),
        &read_cstr(settings_json),
    ))
}

#[no_mangle]
pub extern "C" fn cr_readiness(settings_json: *const c_char) -> *mut c_char {
    write_cstr(bridge::readiness_json(&read_cstr(settings_json)))
}

#[no_mangle]
pub extern "C" fn cr_load_vocab() -> *mut c_char {
    write_cstr(bridge::load_vocab_json())
}

#[no_mangle]
pub extern "C" fn cr_add_vocab(entry_json: *const c_char) -> *mut c_char {
    write_cstr(bridge::add_vocab_json(&read_cstr(entry_json)))
}

#[no_mangle]
pub extern "C" fn cr_remove_vocab(lemma: *const c_char) -> *mut c_char {
    write_cstr(bridge::remove_vocab_json(&read_cstr(lemma)))
}

#[no_mangle]
pub extern "C" fn cr_clear_vocab() -> *mut c_char {
    write_cstr(bridge::clear_vocab_json())
}

#[no_mangle]
pub extern "C" fn cr_free_string(ptr: *mut c_char) {
    if ptr.is_null() {
        return;
    }
    unsafe {
        drop(CString::from_raw(ptr));
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::ffi::CString;

    fn take(ptr: *mut c_char) -> String {
        assert!(!ptr.is_null());
        let text = unsafe { CString::from_raw(ptr) }
            .into_string()
            .expect("utf-8");
        text
    }

    #[test]
    fn c_abi_sample_and_split_without_model() {
        let sample = take(cr_sample_article());
        assert!(sample.contains("close reading"));

        let settings = CString::new("{}").unwrap();
        let text = CString::new("The lake is quiet. Birds stay near the water.").unwrap();
        let raw = take(cr_close_read(text.as_ptr(), settings.as_ptr()));
        let value: serde_json::Value = serde_json::from_str(&raw).expect("json");
        assert_eq!(value["ok"], false);
        assert!(value["sentence_count"].as_u64().unwrap_or(0) >= 2);
        assert!(value["paragraphs"].as_array().map(|rows| !rows.is_empty()).unwrap_or(false));

        let word = CString::new("liked").unwrap();
        let lookup = take(cr_lookup(word.as_ptr(), settings.as_ptr()));
        let lookup_value: serde_json::Value = serde_json::from_str(&lookup).expect("lookup json");
        assert_eq!(lookup_value["found"], true);
    }
}
