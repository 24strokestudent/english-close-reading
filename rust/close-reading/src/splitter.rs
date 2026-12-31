//! Split an article on sentence punctuation while keeping abbreviations and decimals intact.

use fancy_regex::Regex as FancyRegex;
use regex::Regex;
use serde::Serialize;
use std::sync::OnceLock;

const DOT: char = '\u{E000}';
const ELLIPSIS: char = '\u{E001}';

const ABBREVIATIONS: &[&str] = &[
    "mrs", "mr", "ms", "miss", "dr", "prof", "sr", "jr", "st", "vs", "etc", "eg", "ie", "inc",
    "ltd", "corp", "co", "gen", "gov", "sen", "rep", "jan", "feb", "mar", "apr", "jun", "jul",
    "aug", "sep", "sept", "oct", "nov", "dec", "cf", "ca", "approx", "dept", "est", "avg", "viz",
    "univ", "assn", "bros", "ave", "rd", "blvd", "capt", "col", "maj", "hon", "pres", "rev", "mt",
    "al",
];

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct Sentence {
    pub id: usize,
    pub paragraph: usize,
    pub text: String,
}

struct Patterns {
    abbr: FancyRegex,
    numbered: FancyRegex,
    multi_dot: FancyRegex,
    initial: FancyRegex,
    final_abbr: FancyRegex,
    decimal: FancyRegex,
    punct_only: FancyRegex,
    blank_lines: Regex,
    inner_newlines: Regex,
    multi_space: Regex,
    collapse_ws: Regex,
}

fn patterns() -> &'static Patterns {
    static PATTERNS: OnceLock<Patterns> = OnceLock::new();
    PATTERNS.get_or_init(|| {
        let mut abbrs: Vec<&str> = ABBREVIATIONS.to_vec();
        abbrs.sort_by_key(|item| std::cmp::Reverse(item.len()));
        let abbr = format!(r"(?i)\b(?:{})\.", abbrs.join("|"));
        Patterns {
            abbr: FancyRegex::new(&abbr).expect("abbr regex"),
            numbered: FancyRegex::new(r"(?i)\b(?:nos|no|figs|fig|vols|vol|pp|p|ch|sec|eq|refs|ref)\.(?=\s*\d)")
                .expect("numbered regex"),
            multi_dot: FancyRegex::new(r"\b(?:[A-Za-z]{1,4}\.){2,}").expect("multi-dot regex"),
            initial: FancyRegex::new(r"\b([A-Z])\.(?=\s+[A-Z])").expect("initial regex"),
            final_abbr: FancyRegex::new(&format!(
                r#"(?i)\b(etc|al){}(\s+)(["'“‘]?)([A-Z])"#,
                DOT
            ))
            .expect("final abbr regex"),
            decimal: FancyRegex::new(r"(?<=\d)\.(?=\d)").expect("decimal regex"),
            punct_only: FancyRegex::new(r"^[\s.?!;…]+$").expect("punct regex"),
            blank_lines: Regex::new(r"\n[ \t]*\n+").expect("paragraph regex"),
            inner_newlines: Regex::new(r"\s*\n\s*").expect("newline regex"),
            multi_space: Regex::new(r"[ \t]{2,}").expect("space regex"),
            collapse_ws: Regex::new(r"\s+").expect("ws regex"),
        }
    })
}

fn replace_all_fancy(re: &FancyRegex, text: &str, repl: &str) -> String {
    re.replace_all(text, repl).into_owned()
}

fn replace_all(re: &Regex, text: &str, repl: &str) -> String {
    re.replace_all(text, repl).into_owned()
}

fn protect(text: &str) -> String {
    let p = patterns();
    let mut protected = text
        .replace("...", &ELLIPSIS.to_string())
        .replace('…', &ELLIPSIS.to_string());
    protected = replace_all_fancy(&p.decimal, &protected, &DOT.to_string());
    protected = p
        .multi_dot
        .replace_all(&protected, |caps: &fancy_regex::Captures| {
            caps.get(0).unwrap().as_str().replace('.', &DOT.to_string())
        })
        .into_owned();
    protected = p
        .abbr
        .replace_all(&protected, |caps: &fancy_regex::Captures| {
            let matched = caps.get(0).unwrap().as_str();
            format!("{}{}", &matched[..matched.len() - 1], DOT)
        })
        .into_owned();
    protected = p
        .numbered
        .replace_all(&protected, |caps: &fancy_regex::Captures| {
            let matched = caps.get(0).unwrap().as_str();
            format!("{}{}", &matched[..matched.len() - 1], DOT)
        })
        .into_owned();
    protected = p
        .initial
        .replace_all(&protected, |caps: &fancy_regex::Captures| {
            format!("{}{}", caps.get(1).unwrap().as_str(), DOT)
        })
        .into_owned();
    protected = p
        .final_abbr
        .replace_all(&protected, |caps: &fancy_regex::Captures| {
            format!(
                "{}.{}{}{}",
                caps.get(1).unwrap().as_str(),
                caps.get(2).unwrap().as_str(),
                caps.get(3).unwrap().as_str(),
                caps.get(4).unwrap().as_str()
            )
        })
        .into_owned();
    protected
}

fn restore(text: &str) -> String {
    text.replace(DOT, ".").replace(ELLIPSIS, "...")
}

fn is_closer(ch: char) -> bool {
    matches!(ch, '"' | '\'' | '”' | '’' | ')' | ']' | '」' | '》')
}

fn is_opener(ch: char) -> bool {
    matches!(ch, '"' | '\'' | '“' | '‘' | '「' | '《')
}

fn is_delim(ch: char) -> bool {
    matches!(ch, '.' | '?' | '!' | ';')
}

fn is_boundary(chars: &[char], index: usize, delim: char) -> bool {
    let mut cursor = index;
    while cursor < chars.len() && is_closer(chars[cursor]) {
        cursor += 1;
    }
    while cursor < chars.len() && chars[cursor].is_whitespace() {
        cursor += 1;
    }
    if cursor >= chars.len() {
        return true;
    }
    if delim == ';' {
        return true;
    }
    let mut nxt = chars[cursor];
    if is_opener(nxt) && cursor + 1 < chars.len() {
        nxt = chars[cursor + 1];
    }
    nxt.is_uppercase() || nxt.is_ascii_digit()
}

fn tidy(text: &str) -> String {
    replace_all(&patterns().collapse_ws, text.trim(), " ")
}

fn is_punct_only(text: &str) -> bool {
    patterns().punct_only.is_match(text).unwrap_or(false)
}

pub fn split_sentences(paragraph: &str) -> Vec<String> {
    let protected = protect(paragraph);
    let chars: Vec<char> = protected.chars().collect();
    let mut parts = Vec::new();
    let mut start = 0usize;
    let mut index = 0usize;
    while index < chars.len() {
        let ch = chars[index];
        if is_delim(ch) {
            let mut end = index + 1;
            if ch != ';' {
                while end < chars.len() && matches!(chars[end], '.' | '?' | '!') {
                    end += 1;
                }
            }
            if is_boundary(&chars, end, ch) {
                let chunk: String = chars[start..end].iter().collect();
                let chunk = tidy(&restore(&chunk));
                if !chunk.is_empty() && !is_punct_only(&chunk) {
                    parts.push(chunk);
                }
                start = end;
                index = end;
                continue;
            }
        }
        index += 1;
    }
    let tail: String = chars[start..].iter().collect();
    let tail = tidy(&restore(&tail));
    if !tail.is_empty() && !is_punct_only(&tail) {
        parts.push(tail);
    }
    parts
}

pub fn enumerate_sentences(text: &str) -> Vec<Sentence> {
    let p = patterns();
    let cleaned = text
        .replace('\u{E000}', "")
        .replace('\u{E001}', "")
        .replace("\r\n", "\n")
        .replace('\r', "\n");
    let cleaned = cleaned.trim();
    if cleaned.is_empty() {
        return Vec::new();
    }
    let mut sentences = Vec::new();
    let mut cursor = 0usize;
    for (paragraph_index, raw) in p.blank_lines.split(cleaned).enumerate() {
        let flat = replace_all(&p.inner_newlines, raw, " ");
        let flat = replace_all(&p.multi_space, &flat, " ");
        let flat = flat.trim();
        if flat.is_empty() {
            continue;
        }
        for piece in split_sentences(flat) {
            sentences.push(Sentence {
                id: cursor,
                paragraph: paragraph_index,
                text: piece,
            });
            cursor += 1;
        }
    }
    sentences
}
