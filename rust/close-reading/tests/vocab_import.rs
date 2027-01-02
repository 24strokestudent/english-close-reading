use close_reading::vocab::{add_word, load_vocab, save_vocab, vocab_path, VocabEntry, MAX_ENTRIES};
use close_reading::vocab_import::{import_words, parse_word_list, MAX_IMPORT_CHARS};
use close_reading::Dictionary;
use std::fs;

fn dict() -> Dictionary {
    Dictionary::from_embedded().expect("lexicon")
}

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
fn parses_one_word_per_line() {
    let parsed = parse_word_list("abandon\nability\n\n# comment\nabsorb\n");
    let words: Vec<_> = parsed.items.iter().map(|item| item.word.as_str()).collect();
    assert_eq!(words, vec!["abandon", "ability", "absorb"]);
    assert_eq!(parsed.rejected, 0);
}

#[test]
fn parses_comma_lists_and_meanings() {
    let parsed = parse_word_list(
        "abandon, ability, absorb\nzeal 热情\nkeen\t敏锐的\n1. persist 坚持；持续\ngive up\n!!!\n",
    );
    assert_eq!(
        parsed
            .items
            .iter()
            .map(|item| (item.word.as_str(), item.meaning.as_str()))
            .collect::<Vec<_>>(),
        vec![
            ("abandon", ""),
            ("ability", ""),
            ("absorb", ""),
            ("zeal", "热情"),
            ("keen", "敏锐的"),
            ("persist", "坚持；持续"),
        ]
    );
    assert_eq!(parsed.rejected, 2);

    let mixed = parse_word_list("abandon, 放弃\nability，能力\n");
    assert_eq!(mixed.items[0].meaning, "放弃");
    assert_eq!(mixed.items[1].word, "ability");
    assert_eq!(mixed.items[1].meaning, "能力");
}

#[test]
fn import_fills_lexicon_fields_and_keeps_given_meaning() {
    let dir = tempfile::tempdir().unwrap();
    let report = import_words(
        dir.path(),
        "abandon\nnotarealwordxyz 自造词\nability n. 本领\n",
        &dict(),
    )
    .unwrap();
    assert_eq!(report.added, 3);
    assert_eq!(report.skipped, 0);
    assert_eq!(report.rejected, 0);

    let loaded = load_vocab(dir.path());
    let abandon = loaded.iter().find(|item| item.lemma == "abandon").unwrap();
    assert!(!abandon.ipa.is_empty());
    assert!(!abandon.senses.is_empty());
    assert_eq!(abandon.surface, "abandon");

    let custom = loaded
        .iter()
        .find(|item| item.lemma == "notarealwordxyz")
        .unwrap();
    assert_eq!(custom.senses, vec!["自造词"]);
    assert!(custom.ipa.is_empty());

    let ability = loaded.iter().find(|item| item.lemma == "ability").unwrap();
    assert_eq!(ability.senses, vec!["n. 本领"]);
    assert!(!ability.ipa.is_empty());
}

#[test]
fn import_skips_notebook_and_batch_duplicates() {
    let dir = tempfile::tempdir().unwrap();
    add_word(dir.path(), sample("abandon")).unwrap();
    let report = import_words(
        dir.path(),
        "abandon\nAbility\nability\nliked\nlike\n",
        &dict(),
    )
    .unwrap();
    assert_eq!(report.added, 2);
    assert_eq!(report.skipped, 3);
    let loaded = load_vocab(dir.path());
    let lemmas: Vec<_> = loaded.iter().map(|item| item.lemma.as_str()).collect();
    assert!(lemmas.contains(&"abandon"));
    assert!(lemmas.contains(&"ability"));
    assert!(lemmas.contains(&"like"));
    assert_eq!(loaded.len(), 3);
}

#[test]
fn import_respects_raised_limit_without_dropping_saved_words() {
    let dir = tempfile::tempdir().unwrap();
    let existing: Vec<VocabEntry> = (0..MAX_ENTRIES - 1)
        .map(|index| sample(&format!("kept{index}")))
        .collect();
    save_vocab(dir.path(), &existing).unwrap();
    let report = import_words(dir.path(), "abandon\nability\n", &dict()).unwrap();
    assert_eq!(report.added, 1);
    assert_eq!(report.overflow, 1);
    let loaded = load_vocab(dir.path());
    assert_eq!(loaded.len(), MAX_ENTRIES);
    assert!(loaded.iter().any(|item| item.lemma == "kept0"));
    assert!(loaded.iter().any(|item| item.lemma == "abandon"));
    assert!(!loaded.iter().any(|item| item.lemma == "ability"));
}

#[test]
fn imported_inflected_form_uses_lexicon_lemma() {
    let dir = tempfile::tempdir().unwrap();
    let report = import_words(dir.path(), "liked\n", &dict()).unwrap();
    assert_eq!(report.added, 1);
    let loaded = load_vocab(dir.path());
    assert_eq!(loaded[0].lemma, "like");
    assert_eq!(loaded[0].surface, "liked");
    assert!(!loaded[0].senses.is_empty());
}

#[test]
fn parses_semicolon_lists_bom_and_pos_only_remainders() {
    let parsed = parse_word_list("\u{feff}abandon; ability；absorb\nkeen n.\n");
    assert_eq!(
        parsed
            .items
            .iter()
            .map(|item| (item.word.as_str(), item.meaning.as_str()))
            .collect::<Vec<_>>(),
        vec![
            ("abandon", ""),
            ("ability", ""),
            ("absorb", ""),
            ("keen", ""),
        ]
    );
    assert_eq!(parsed.rejected, 0);
}

#[test]
fn empty_import_reports_that_no_words_were_read() {
    let dir = tempfile::tempdir().unwrap();
    let report = import_words(dir.path(), "# only a comment\n\n!!!\n", &dict()).unwrap();
    assert!(report.ok);
    assert_eq!(report.added, 0);
    assert_eq!(report.rejected, 1);
    assert!(report.message.contains("无效 1 个"));
    assert!(load_vocab(dir.path()).is_empty());

    let blank = import_words(dir.path(), "   \n# comment\n", &dict()).unwrap();
    assert_eq!(blank.added, 0);
    assert_eq!(blank.rejected, 0);
    assert_eq!(blank.message, "没有读到可以导入的单词。");
}

#[test]
fn import_refuses_a_corrupt_notebook_and_keeps_the_file() {
    let dir = tempfile::tempdir().unwrap();
    fs::write(vocab_path(dir.path()), "{not-json").unwrap();
    let err = import_words(dir.path(), "abandon\n", &dict()).unwrap_err();
    assert!(err.contains("损坏"));
    assert_eq!(fs::read_to_string(vocab_path(dir.path())).unwrap(), "{not-json");
}

#[test]
fn import_rejects_an_oversized_word_list() {
    let dir = tempfile::tempdir().unwrap();
    let raw = "a".repeat(MAX_IMPORT_CHARS + 1);
    let err = import_words(dir.path(), &raw, &dict()).unwrap_err();
    assert!(err.contains("太长"));
    assert!(load_vocab(dir.path()).is_empty());
}

#[test]
fn overflow_import_keeps_saved_words_and_explains_the_limit() {
    let dir = tempfile::tempdir().unwrap();
    let existing: Vec<VocabEntry> = (0..MAX_ENTRIES)
        .map(|index| sample(&format!("kept{index}")))
        .collect();
    save_vocab(dir.path(), &existing).unwrap();
    let report = import_words(dir.path(), "abandon\nability\n", &dict()).unwrap();
    assert_eq!(report.added, 0);
    assert_eq!(report.overflow, 2);
    assert!(report.message.contains("生词本已满"));
    assert!(report.message.contains("2 个没有加入"));
    let loaded = load_vocab(dir.path());
    assert_eq!(loaded.len(), MAX_ENTRIES);
    assert!(loaded.iter().any(|item| item.lemma == "kept0"));
    assert!(!loaded.iter().any(|item| item.lemma == "abandon"));
}

#[test]
fn unknown_imported_word_without_a_meaning_is_still_saved() {
    let dir = tempfile::tempdir().unwrap();
    let report = import_words(dir.path(), "notarealwordxyz\n", &dict()).unwrap();
    assert_eq!(report.added, 1);
    let loaded = load_vocab(dir.path());
    assert_eq!(loaded[0].lemma, "notarealwordxyz");
    assert!(loaded[0].senses.is_empty());
    assert!(loaded[0].ipa.is_empty());
}
