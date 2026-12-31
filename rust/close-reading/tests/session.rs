use close_reading::ai::parse_alignment;
use close_reading::session::close_read;
use close_reading::settings::Settings;
use close_reading::vocab::{add_word, load_vocab, remove_word, VocabEntry};
use close_reading::Dictionary;

#[test]
fn unconfigured_ai_keeps_sentences_for_lookup() {
    let book = Dictionary::from_embedded().unwrap();
    let settings = Settings::default();
    let result = close_read("Dr. Ward nodded. She smiled.", &settings, &book);
    assert!(!result.ok);
    assert!(result.message.contains("Ollama") || result.message.contains("模型"));
    let sentences = &result.paragraphs[0].sentences;
    assert_eq!(
        sentences.iter().map(|item| item.text.as_str()).collect::<Vec<_>>(),
        vec!["Dr. Ward nodded.", "She smiled."]
    );
    assert_eq!(sentences[0].translation, "");
    assert_eq!(sentences.iter().map(|item| item.id).collect::<Vec<_>>(), vec![0, 1]);
    assert!(sentences[0].tokens.iter().any(|token| token.word && token.text == "Dr"));
}

#[test]
fn mock_alignment() {
    let book = Dictionary::from_embedded().unwrap();
    let mut settings = Settings::default();
    settings.ai_mock = true;
    let result = close_read("Hello there. Is it true?", &settings, &book);
    assert!(result.ok);
    assert!(result.mock);
    let rows = &result.paragraphs[0].sentences;
    assert_eq!(rows.iter().map(|item| item.id).collect::<Vec<_>>(), vec![0, 1]);
    assert!(rows[0].translation.contains("演练"));
}

#[test]
fn limits_reject_long_articles() {
    let book = Dictionary::from_embedded().unwrap();
    let settings = Settings::default();
    let too_long = "word ".repeat(4000);
    let result = close_read(&too_long, &settings, &book);
    assert!(!result.ok);
    assert!(result.message.contains("太长"));
}

#[test]
fn alignment_reorders_by_id() {
    let raw = r#"{"sentences":[{"id":1,"translation":"第二句。","note":"简单句。"},{"id":0,"translation":"第一句。","note":"简单句。"}]}"#;
    let rows = parse_alignment(raw, 2).unwrap();
    assert_eq!(rows[0].translation, "第一句。");
    assert_eq!(rows[1].translation, "第二句。");
}

#[test]
fn alignment_rejects_wrong_count() {
    let raw = r#"{"sentences":[{"id":1,"translation":"错了","note":"错了"}]}"#;
    assert!(parse_alignment(raw, 2).is_err());
}

#[test]
fn vocab_round_trip() {
    let dir = tempfile::tempdir().unwrap();
    let entry = VocabEntry {
        lemma: "still".into(),
        surface: "still".into(),
        ipa: "/stɪl/".into(),
        pos: "adj.".into(),
        senses: vec!["静止的".into()],
        example: "The water was still.".into(),
        example_zh: "水面静着。".into(),
    };
    add_word(dir.path(), entry).unwrap();
    let loaded = load_vocab(dir.path());
    assert_eq!(loaded.len(), 1);
    assert_eq!(loaded[0].lemma, "still");
    remove_word(dir.path(), "still").unwrap();
    assert!(load_vocab(dir.path()).is_empty());
    assert!(!dir.path().join("vocab.json.tmp").exists());
}
