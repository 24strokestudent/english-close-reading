use close_reading::bridge;
use serde_json::Value;
use tempfile::tempdir;

#[test]
fn bridge_init_lookup_and_vocab_round_trip() {
    let dir = tempdir().expect("temp dir");
    let init: Value = serde_json::from_str(&bridge::init(dir.path().to_str().unwrap())).unwrap();
    assert_eq!(init["ok"], true);
    assert!(init["lexicon_size"].as_u64().unwrap() > 1000);
    assert!(bridge::sample_article_text().contains("Helen"));

    let lookup: Value = serde_json::from_str(&bridge::lookup_json("liked", "{}")).unwrap();
    assert_eq!(lookup["ok"], true);
    assert_eq!(lookup["found"], true);
    assert_eq!(lookup["lemma"], "like");

    let added: Value = serde_json::from_str(&bridge::add_vocab_json(
        r#"{"lemma":"like","surface":"liked","ipa":"","pos":"","senses":["喜欢"],"example":"","exampleZh":""}"#,
    ))
    .unwrap();
    assert!(added.as_array().unwrap().iter().any(|item| item["lemma"] == "like"));

    let loaded: Value = serde_json::from_str(&bridge::load_vocab_json()).unwrap();
    assert_eq!(loaded["corrupt"], false);
    assert_eq!(loaded["entries"][0]["lemma"], "like");

    let removed: Value = serde_json::from_str(&bridge::remove_vocab_json("like")).unwrap();
    assert!(removed.as_array().unwrap().is_empty());

    let imported: Value =
        serde_json::from_str(&bridge::import_vocab_json("abandon\nabandon\n!!!\n")).unwrap();
    assert_eq!(imported["ok"], true);
    assert_eq!(imported["added"], 1);
    assert_eq!(imported["skipped"], 1);
    assert_eq!(imported["rejected"], 1);

    let empty: Value = serde_json::from_str(&bridge::import_vocab_json("")).unwrap();
    assert_eq!(empty["ok"], true);
    assert_eq!(empty["added"], 0);
    assert!(empty["message"].as_str().unwrap_or("").contains("没有读到"));
}

#[test]
fn bridge_rejects_public_cleartext_http() {
    let readiness: Value = serde_json::from_str(&bridge::readiness_json(
        r#"{"ai_base_url":"http://example.com/v1","ai_api_key":"secret","ai_model":"demo"}"#,
    ))
    .unwrap();
    assert_eq!(readiness["ai_ready"], false);
    let message = readiness["message"].as_str().unwrap_or("");
    assert!(message.contains("https://"));
}
