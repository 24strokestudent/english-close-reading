use close_reading::settings::Settings;
use close_reading::Dictionary;

#[test]
fn dictionary_lemmas_without_ai() {
    let book = Dictionary::from_embedded().expect("lexicon");
    assert!(book.lexicon.len() > 1000);
    let settings = Settings::default();
    for (word, lemma) in [("went", "go"), ("running", "run"), ("studies", "study"), ("better", "good")] {
        let payload = book.lookup(word, &settings);
        assert!(payload.found, "{word}");
        assert_eq!(payload.lemma, lemma);
        assert!(!payload.senses.is_empty(), "{word}");
        assert_eq!(payload.source, "local");
    }
    let missing = book.lookup("<script>alert(1)</script>", &settings);
    assert!(!missing.ok);
    assert!(!missing.message.contains("<script>"));
    let unknown = book.lookup("notawordxyz", &settings);
    assert!(unknown.ok);
    assert!(!unknown.found);
    assert!(unknown.message.contains("本地词库"));
}

#[test]
fn abbreviations_and_sample_words_resolve() {
    let book = Dictionary::from_embedded().expect("lexicon");
    let settings = Settings::default();
    let doctor = book.lookup("Dr.", &settings);
    assert!(doctor.found);
    assert_eq!(doctor.lemma, "dr");
    assert!(doctor.senses.iter().any(|sense| sense.contains("博士") || sense.contains("医生")));

    let us = book.lookup("U.S.", &settings);
    assert!(us.found, "U.S. should resolve via overrides");
    assert!(!us.senses.is_empty());

    let feeling = book.lookup("feeling", &settings);
    assert!(feeling.found);
    assert!(!feeling.example.is_empty() || !feeling.senses.is_empty());

    let hiding = book.lookup("hiding", &settings);
    assert!(hiding.found);
    assert_eq!(hiding.lemma, "hide");

    let liked = book.lookup("liked", &settings);
    assert!(liked.found);
    assert_eq!(liked.lemma, "like");
    assert!(liked.senses.iter().any(|sense| sense.contains("喜欢")));
    assert!(
        !liked.senses.iter().any(|sense| sense.contains("可能")),
        "like/liked should not keep the inaccurate 可能 sense: {:?}",
        liked.senses
    );
}
