//! Split a displayed sentence into clickable English words and leftover text.

use crate::session::TokenSpan;
use regex::Regex;
use std::sync::OnceLock;

fn token_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| {
        Regex::new(r"[A-Za-z]{1,4}(?:\.[A-Za-z]{1,4})+\.?|[A-Za-z]+(?:['’-][A-Za-z]+)*").unwrap()
    })
}

pub fn tokenize_sentence(text: &str) -> Vec<TokenSpan> {
    let source: String = text.chars().take(2000).collect();
    let mut spans = Vec::new();
    let mut last = 0usize;
    for matched in token_re().find_iter(&source) {
        if matched.start() > last {
            spans.push(TokenSpan {
                text: source[last..matched.start()].to_string(),
                word: false,
            });
        }
        spans.push(TokenSpan {
            text: matched.as_str().to_string(),
            word: true,
        });
        last = matched.end();
    }
    if last < source.len() {
        spans.push(TokenSpan {
            text: source[last..].to_string(),
            word: false,
        });
    }
    spans
}
