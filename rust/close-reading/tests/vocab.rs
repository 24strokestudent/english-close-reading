use close_reading::vocab::{
    add_word, clear_vocab, corrupt_backup_path, load_vocab, load_vocab_state, save_vocab, vocab_path,
    VocabEntry, MAX_ENTRIES,
};
use std::fs;

fn sample(lemma: &str) -> VocabEntry {
    VocabEntry {
        lemma: lemma.into(),
        surface: lemma.into(),
        ipa: String::new(),
        pos: String::new(),
        senses: vec!["示例".into()],
        example: String::new(),
        example_zh: String::new(),
    }
}

#[test]
fn missing_file_is_an_empty_notebook() {
    let dir = tempfile::tempdir().unwrap();
    let state = load_vocab_state(dir.path());
    assert!(state.entries.is_empty());
    assert!(!state.corrupt);
    assert!(state.warning.is_empty());
}

#[test]
fn corrupt_file_is_backed_up_and_not_silently_replaced() {
    let dir = tempfile::tempdir().unwrap();
    fs::write(vocab_path(dir.path()), "{not-json").unwrap();
    let state = load_vocab_state(dir.path());
    assert!(state.corrupt);
    assert!(state.entries.is_empty());
    assert!(state.warning.contains("损坏"));
    assert_eq!(fs::read_to_string(vocab_path(dir.path())).unwrap(), "{not-json");
    assert_eq!(
        fs::read_to_string(corrupt_backup_path(dir.path())).unwrap(),
        "{not-json"
    );
    let err = add_word(dir.path(), sample("still")).unwrap_err();
    assert!(err.contains("损坏"));
    assert_eq!(fs::read_to_string(vocab_path(dir.path())).unwrap(), "{not-json");
}

#[test]
fn explicit_clear_keeps_corrupt_backup_then_writes_empty_notebook() {
    let dir = tempfile::tempdir().unwrap();
    fs::write(vocab_path(dir.path()), "[]broken").unwrap();
    clear_vocab(dir.path()).unwrap();
    assert_eq!(
        fs::read_to_string(corrupt_backup_path(dir.path())).unwrap(),
        "[]broken"
    );
    assert!(load_vocab(dir.path()).is_empty());
    let parsed: serde_json::Value =
        serde_json::from_str(&fs::read_to_string(vocab_path(dir.path())).unwrap()).unwrap();
    assert!(parsed.as_array().unwrap().is_empty());
}

#[test]
fn invalid_utf8_is_backed_up_as_bytes() {
    let dir = tempfile::tempdir().unwrap();
    let broken = [0xff, 0xfe, b'{', b']'];
    fs::write(vocab_path(dir.path()), broken).unwrap();
    let state = load_vocab_state(dir.path());
    assert!(state.corrupt);
    assert_eq!(fs::read(vocab_path(dir.path())).unwrap(), broken);
    assert_eq!(fs::read(corrupt_backup_path(dir.path())).unwrap(), broken);
    let err = add_word(dir.path(), sample("still")).unwrap_err();
    assert!(err.contains("损坏"));
    assert_eq!(fs::read(vocab_path(dir.path())).unwrap(), broken);
}

#[test]
fn save_is_atomic_and_leaves_no_temp_file() {
    let dir = tempfile::tempdir().unwrap();
    save_vocab(dir.path(), &[sample("still")]).unwrap();
    assert!(vocab_path(dir.path()).exists());
    assert!(!dir.path().join("vocab.json.tmp").exists());
    let loaded = load_vocab(dir.path());
    assert_eq!(loaded.len(), 1);
    assert_eq!(loaded[0].lemma, "still");
}

#[test]
fn notebook_keeps_more_than_the_old_three_hundred_limit() {
    let dir = tempfile::tempdir().unwrap();
    let entries: Vec<VocabEntry> = (0..301).map(|index| sample(&format!("word{index}"))).collect();
    save_vocab(dir.path(), &entries).unwrap();
    let loaded = load_vocab(dir.path());
    assert_eq!(loaded.len(), 301);
    assert_eq!(loaded[0].lemma, "word0");
    assert_eq!(loaded[300].lemma, "word300");
}

#[test]
fn notebook_limit_is_raised_for_a_full_exam_list() {
    assert_eq!(MAX_ENTRIES, 8000);
    let dir = tempfile::tempdir().unwrap();
    let entries: Vec<VocabEntry> = (0..MAX_ENTRIES)
        .map(|index| sample(&format!("limit{index}")))
        .collect();
    save_vocab(dir.path(), &entries).unwrap();
    assert_eq!(load_vocab(dir.path()).len(), MAX_ENTRIES);

    let mut overflow = entries.clone();
    overflow.push(sample("extra"));
    save_vocab(dir.path(), &overflow).unwrap();
    let loaded = load_vocab(dir.path());
    assert_eq!(loaded.len(), MAX_ENTRIES);
    assert!(!loaded.iter().any(|item| item.lemma == "extra"));
}

#[test]
fn load_truncates_a_notebook_saved_above_the_raised_limit() {
    let dir = tempfile::tempdir().unwrap();
    let entries: Vec<VocabEntry> = (0..MAX_ENTRIES + 3)
        .map(|index| sample(&format!("over{index}")))
        .collect();
    let json = serde_json::to_string(&entries).unwrap();
    fs::write(vocab_path(dir.path()), json).unwrap();
    let loaded = load_vocab(dir.path());
    assert_eq!(loaded.len(), MAX_ENTRIES);
    assert_eq!(loaded[0].lemma, "over0");
    assert_eq!(loaded[MAX_ENTRIES - 1].lemma, format!("over{}", MAX_ENTRIES - 1));
    assert!(!loaded.iter().any(|item| item.lemma == format!("over{MAX_ENTRIES}")));
}

#[test]
fn adding_a_word_when_the_notebook_is_full_keeps_the_new_word() {
    let dir = tempfile::tempdir().unwrap();
    let entries: Vec<VocabEntry> = (0..MAX_ENTRIES)
        .map(|index| sample(&format!("full{index}")))
        .collect();
    save_vocab(dir.path(), &entries).unwrap();
    let updated = add_word(dir.path(), sample("newest")).unwrap();
    assert_eq!(updated.len(), MAX_ENTRIES);
    assert_eq!(updated[0].lemma, "newest");
    assert!(updated.iter().any(|item| item.lemma == "full0"));
    assert!(!updated.iter().any(|item| item.lemma == format!("full{}", MAX_ENTRIES - 1)));
}
