use close_reading::lemmatizer::{lemmatize, suffix_lemma};
use close_reading::Dictionary;
use std::collections::HashSet;

#[test]
fn suffix_rules_only_when_the_lemma_exists() {
    let words: HashSet<String> = ["run", "study", "happy", "stop", "make", "big", "die", "the", "thing"]
        .into_iter()
        .map(str::to_string)
        .collect();
    assert_eq!(suffix_lemma("running", &words).as_deref(), Some("run"));
    assert_eq!(suffix_lemma("studies", &words).as_deref(), Some("study"));
    assert_eq!(suffix_lemma("happier", &words).as_deref(), Some("happy"));
    assert_eq!(suffix_lemma("stopped", &words).as_deref(), Some("stop"));
    assert_eq!(suffix_lemma("making", &words).as_deref(), Some("make"));
    assert_eq!(suffix_lemma("bigger", &words).as_deref(), Some("big"));
    assert_eq!(suffix_lemma("dying", &words).as_deref(), Some("die"));
    assert_eq!(suffix_lemma("thing", &words), None);
}

#[test]
fn real_lexicon_lemmas() {
    let book = Dictionary::from_embedded().expect("lexicon");
    let samples = [
        ("went", "go"),
        ("was", "be"),
        ("were", "be"),
        ("running", "run"),
        ("studies", "study"),
        ("better", "good"),
        ("best", "good"),
        ("does", "do"),
        ("children", "child"),
        ("thing", "thing"),
        ("would", "would"),
        ("could", "could"),
        ("should", "should"),
        ("hiding", "hide"),
        ("feeling", "feel"),
        ("asked", "ask"),
        ("Dr.", "dr"),
        ("U.S.", "u.s"),
        ("don't", "don't"),
    ];
    for (surface, expected) in samples {
        assert_eq!(
            lemmatize(surface, &book.lemmas, &book.vocabulary),
            expected,
            "{surface}"
        );
    }
    assert_ne!(lemmatize("does", &book.lemmas, &book.vocabulary), "doe");
}
