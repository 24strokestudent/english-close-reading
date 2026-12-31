//! Lemmatize before dictionary lookup. Irregular maps win; suffix rules only fire
//! when the candidate lemma is actually in the vocabulary.

use regex::Regex;
use std::collections::HashSet;
use std::sync::OnceLock;

pub const KEEP_AS_IS: &[&str] = &[
    "would", "could", "should", "might", "must", "can", "will", "may", "shall", "ought",
];

fn word_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"^[a-z]+(?:[-'][a-z]+)*$").expect("word regex"))
}

pub fn keep_as_is(token: &str) -> bool {
    KEEP_AS_IS.contains(&token)
}

pub fn normalize_token(word: &str) -> String {
    word.trim()
        .to_lowercase()
        .replace('’', "'")
        .replace('‘', "'")
        .trim_matches('.')
        .to_string()
}

fn is_vowel(ch: char) -> bool {
    matches!(ch, 'a' | 'e' | 'i' | 'o' | 'u')
}

pub fn suffix_lemma(word: &str, vocabulary: &HashSet<String>) -> Option<String> {
    if word.len() <= 3 || !word_re().is_match(word) {
        return None;
    }
    let mut candidates: Vec<String> = Vec::new();
    let mut add = |stem: String| {
        if stem.len() >= 2 {
            candidates.push(stem);
        }
    };

    if word.ends_with("ies") && word.len() > 4 {
        add(format!("{}y", &word[..word.len() - 3]));
    } else if word.ends_with("ied") && word.len() > 4 {
        add(format!("{}y", &word[..word.len() - 3]));
    } else if word.ends_with("ying") && word.len() >= 5 {
        add(format!("{}ie", &word[..word.len() - 4]));
    } else if word.ends_with("ing") && word.len() > 5 {
        let stem = &word[..word.len() - 3];
        add(stem.to_string());
        add(format!("{stem}e"));
        let chars: Vec<char> = stem.chars().collect();
        if chars.len() >= 2 && chars[chars.len() - 1] == chars[chars.len() - 2] && !is_vowel(chars[chars.len() - 1])
        {
            add(chars[..chars.len() - 1].iter().collect());
        }
    } else if word.ends_with("ed") && word.len() > 4 {
        let stem = &word[..word.len() - 2];
        add(stem.to_string());
        add(format!("{stem}e"));
        let chars: Vec<char> = stem.chars().collect();
        if chars.len() >= 2 && chars[chars.len() - 1] == chars[chars.len() - 2] && !is_vowel(chars[chars.len() - 1])
        {
            add(chars[..chars.len() - 1].iter().collect());
        }
    } else if word.ends_with("es") && word.len() > 4 {
        if word.ends_with("ies") {
            add(format!("{}y", &word[..word.len() - 3]));
        }
        add(word[..word.len() - 2].to_string());
        add(word[..word.len() - 1].to_string());
    } else if word.ends_with('s') && !word.ends_with("ss") && word.len() > 3 {
        add(word[..word.len() - 1].to_string());
    } else if word.ends_with("iest") && word.len() > 5 {
        add(format!("{}y", &word[..word.len() - 4]));
    } else if word.ends_with("ier") && word.len() > 4 {
        add(format!("{}y", &word[..word.len() - 3]));
    } else if word.ends_with("est") && word.len() > 4 {
        let stem = &word[..word.len() - 3];
        add(stem.to_string());
        add(format!("{stem}e"));
        let chars: Vec<char> = stem.chars().collect();
        if chars.len() >= 2 && chars[chars.len() - 1] == chars[chars.len() - 2] && !is_vowel(chars[chars.len() - 1])
        {
            add(chars[..chars.len() - 1].iter().collect());
        }
    } else if word.ends_with("er") && word.len() > 4 {
        let stem = &word[..word.len() - 2];
        add(stem.to_string());
        add(format!("{stem}e"));
        let chars: Vec<char> = stem.chars().collect();
        if chars.len() >= 2 && chars[chars.len() - 1] == chars[chars.len() - 2] && !is_vowel(chars[chars.len() - 1])
        {
            add(chars[..chars.len() - 1].iter().collect());
        }
    }

    candidates.into_iter().find(|stem| vocabulary.contains(stem))
}

pub fn lemmatize(
    word: &str,
    lemmas: &std::collections::HashMap<String, String>,
    vocabulary: &HashSet<String>,
) -> String {
    let token = normalize_token(word);
    if token.is_empty() {
        return token;
    }
    if token.contains('.') || keep_as_is(&token) {
        return token;
    }
    let mapped = lemmas.get(&token).cloned();
    if let Some(mapped) = mapped.as_ref() {
        if vocabulary.contains(mapped) && !keep_as_is(mapped) {
            return mapped.clone();
        }
    }
    if vocabulary.contains(&token) {
        return token;
    }
    if token.contains('\'') {
        for suffix in ["n't", "'re", "'ve", "'ll", "'d", "'s"] {
            if let Some(stem) = token.strip_suffix(suffix) {
                if let Some(mapped) = lemmas.get(stem) {
                    if vocabulary.contains(mapped) {
                        return mapped.clone();
                    }
                }
                if vocabulary.contains(stem) {
                    return stem.to_string();
                }
            }
        }
    }
    if let Some(stemmed) = suffix_lemma(&token, vocabulary) {
        return stemmed;
    }
    if let Some(mapped) = mapped {
        if vocabulary.contains(&mapped) {
            return mapped;
        }
    }
    token
}
