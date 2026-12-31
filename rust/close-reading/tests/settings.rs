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
