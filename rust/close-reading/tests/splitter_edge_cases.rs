use close_reading::{enumerate_sentences, split_sentences};

#[test]
fn requested_tricky_cases() {
    let cases: &[(&str, &[&str])] = &[
        ("Mr. Smith arrived. Next.", &["Mr. Smith arrived.", "Next."]),
        ("Dr. J. K. Rowling wrote books. Next.", &["Dr. J. K. Rowling wrote books.", "Next."]),
        ("See Fig. 2 and No. 5. Next.", &["See Fig. 2 and No. 5.", "Next."]),
        ("The value is 3.14. Next.", &["The value is 3.14.", "Next."]),
        ("Use a tool, e.g. a pen. Next.", &["Use a tool, e.g. a pen.", "Next."]),
        ("Books, pens, etc. However, leave.", &["Books, pens, etc.", "However, leave."]),
        ("\"Hello,\" she said. Next.", &["\"Hello,\" she said.", "Next."]),
        ("a; b", &["a;", "b"]),
        ("...", &[]),
        ("Wait… Next!", &["Wait... Next!"]),
        ("In the U.S. and e.g. abroad. Next.", &["In the U.S. and e.g. abroad.", "Next."]),
        ("Smith et al. “Next” appeared.", &["Smith et al.", "“Next” appeared."]),
        ("?!. … ;", &[]),
    ];
    for (input, expected) in cases {
        assert_eq!(split_sentences(input), *expected, "input: {input:?}");
    }
}

#[test]
fn paragraphs_whitespace_and_private_markers() {
    let result = enumerate_sentences(
        "\u{E000}First\t  line\r\nstill first.\r\n \t\r\n\r\nSecond\u{E001}  paragraph.\n\n\nThird.",
    );
    let actual: Vec<_> = result
        .iter()
        .map(|s| (s.id, s.paragraph, s.text.as_str()))
        .collect();
    assert_eq!(
        actual,
        vec![
            (0, 0, "First line still first."),
            (1, 1, "Second paragraph."),
            (2, 2, "Third."),
        ]
    );

    let result = enumerate_sentences("One.\n\n?!\n\nTwo.");
    assert_eq!(
        result.iter().map(|s| s.paragraph).collect::<Vec<_>>(),
        vec![0, 2]
    );
}
