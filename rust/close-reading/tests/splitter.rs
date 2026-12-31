use close_reading::{enumerate_sentences, sample_article, split_sentences};

#[test]
fn abbreviations_and_dialogue_stay_intact() {
    assert_eq!(split_sentences("Dr. Ward nodded."), vec!["Dr. Ward nodded."]);
    assert_eq!(
        split_sentences("In the U.S., students read slowly."),
        vec!["In the U.S., students read slowly."]
    );
    assert_eq!(
        split_sentences("Most students, e.g. those who rush, wait."),
        vec!["Most students, e.g. those who rush, wait."]
    );
    assert_eq!(
        split_sentences("She earned a Ph.D. in 2019. Later she taught."),
        vec!["She earned a Ph.D. in 2019.", "Later she taught."]
    );
    assert_eq!(
        split_sentences("Mr. Chen left. She stayed."),
        vec!["Mr. Chen left.", "She stayed."]
    );
    assert_eq!(
        split_sentences("\"Where is the feeling?\" she asked. He smiled."),
        vec!["\"Where is the feeling?\" she asked.", "He smiled."]
    );
}

#[test]
fn delimiters_and_decimals() {
    assert_eq!(split_sentences("Is it true? Yes!"), vec!["Is it true?", "Yes!"]);
    assert_eq!(
        split_sentences("Wait; listen carefully."),
        vec!["Wait;", "listen carefully."]
    );
    assert_eq!(
        split_sentences("The value is 3.14 today."),
        vec!["The value is 3.14 today."]
    );
    assert_eq!(
        split_sentences("See the notes, etc. Then go on."),
        vec!["See the notes, etc.", "Then go on."]
    );
    assert_eq!(split_sentences("No. 5 is ready."), vec!["No. 5 is ready."]);
    assert_eq!(
        split_sentences("No. That is wrong."),
        vec!["No.", "That is wrong."]
    );
}

#[test]
fn sample_article_keeps_order_and_tricky_sentences() {
    let sentences = enumerate_sentences(sample_article());
    assert!(sentences.len() >= 15);
    assert_eq!(
        sentences.iter().map(|item| item.id).collect::<Vec<_>>(),
        (0..sentences.len()).collect::<Vec<_>>()
    );
    let paragraphs: std::collections::HashSet<_> = sentences.iter().map(|item| item.paragraph).collect();
    assert!(paragraphs.len() >= 4);
    let texts: Vec<&str> = sentences.iter().map(|item| item.text.as_str()).collect();
    assert!(texts.iter().any(|item| item.contains("U.S.") && item.contains("seminar")));
    assert!(texts.iter().any(|item| item.contains("e.g.") && item.contains("speed")));
    assert!(texts.iter().any(|item| item.contains("Mr. Chen") && item.contains("still")));
    assert!(texts.iter().any(|item| item.ends_with('?') || item.contains("she asked")));
    let asked = texts.iter().find(|item| item.contains("she asked")).unwrap();
    assert!(asked.contains("Where is the feeling hiding?"));
    assert!(texts.join(" ").contains("harbor at dusk;"));
    assert!(texts.iter().any(|item| item.starts_with("the water was still")));
    assert_eq!(
        texts[0],
        "Dr. Helen Ward liked to tell her class that close reading is a kind of attention."
    );
    assert_eq!(sentences.len(), 20);
}
