use close_reading::relay::{DEFAULT_RELAY_BASE_URL, LEGACY_RELAY_BASE_URL};
use close_reading::settings::{cleartext_allowed, Settings};

#[test]
fn https_is_allowed_for_public_hosts() {
    assert!(cleartext_allowed("https://api.openai.com/v1"));
}

#[test]
fn http_is_allowed_only_on_local_or_lan_hosts() {
    assert!(cleartext_allowed("http://127.0.0.1:11434/v1"));
    assert!(cleartext_allowed("http://localhost:11434/v1"));
    assert!(cleartext_allowed("http://10.0.2.2:11434/v1"));
    assert!(cleartext_allowed("http://192.168.1.8:11434/v1"));
    assert!(cleartext_allowed("http://172.16.0.4:11434/v1"));
    assert!(!cleartext_allowed("http://api.openai.com/v1"));
    assert!(!cleartext_allowed("http://8.8.8.8/v1"));
}

#[test]
fn public_http_blocks_model_readiness() {
    let settings = Settings {
        ai_base_url: "http://api.openai.com/v1".into(),
        ai_api_key: "sk-test".into(),
        ai_model: "demo".into(),
        ..Settings::default()
    }
    .sanitized();
    let message = settings.readiness_message().expect("public http should be rejected");
    assert!(message.contains("明文") || message.contains("https"));
}

#[test]
fn sanitized_settings_migrate_legacy_relay_base_url() {
    let settings = Settings {
        ai_base_url: format!("{LEGACY_RELAY_BASE_URL}/"),
        ai_api_key: "rd_test".into(),
        ai_model: "qwen3.7-flash".into(),
        ..Settings::default()
    }
    .sanitized();
    assert_eq!(settings.ai_base_url, DEFAULT_RELAY_BASE_URL);
}

#[test]
fn from_json_migrates_legacy_relay_url_and_keeps_the_current_host() {
    let migrated = Settings::from_json(&format!(
        r#"{{"ai_base_url":"{LEGACY_RELAY_BASE_URL}/","ai_api_key":"rd_test","ai_model":"qwen3.7-flash"}}"#
    ));
    assert_eq!(migrated.ai_base_url, DEFAULT_RELAY_BASE_URL);

    let current = Settings::from_json(&format!(
        r#"{{"ai_base_url":"{DEFAULT_RELAY_BASE_URL}","ai_api_key":"rd_test","ai_model":"qwen3.7-flash"}}"#
    ));
    assert_eq!(current.ai_base_url, DEFAULT_RELAY_BASE_URL);

    let custom = Settings::from_json(
        r#"{"ai_base_url":"https://api.openai.com/v1/","ai_api_key":"sk-test","ai_model":"gpt-4o-mini"}"#,
    );
    assert_eq!(custom.ai_base_url, "https://api.openai.com/v1");
}
