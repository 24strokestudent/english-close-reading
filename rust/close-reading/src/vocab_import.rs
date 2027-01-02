//! Parse a user word list and merge it into the local 生词本.
//! Lookup stays on the built-in lexicon. Online dictionary is never used here.

use crate::dictionary::Dictionary;
use crate::lemmatizer::normalize_token;
use crate::settings::Settings;
use crate::vocab::{load_vocab_state, sanitize_entry, save_vocab, VocabEntry, MAX_ENTRIES};
use regex::Regex;
use serde::Serialize;
use std::collections::HashSet;
use std::path::Path;
use std::sync::OnceLock;

pub const MAX_IMPORT_CHARS: usize = 1_500_000;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ParsedWord {
    pub word: String,
    pub meaning: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct ParsedWordList {
    pub items: Vec<ParsedWord>,
    pub rejected: usize,
}

#[derive(Debug, Clone, Serialize, PartialEq, Eq)]
pub struct ImportReport {
    pub ok: bool,
    pub added: usize,
    pub skipped: usize,
    pub rejected: usize,
    pub overflow: usize,
    pub message: String,
}

fn word_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"^[A-Za-z]+(?:[.'’-][A-Za-z]+)*\.?$").unwrap())
}

fn first_word_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"[A-Za-z]+(?:[.'’-][A-Za-z]+)*\.?").unwrap())
}

fn list_marker_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"^\s*(?:\d+[\.\)、:：]|[\-\*•])\s+").unwrap())
}

fn pos_only_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| {
        Regex::new(
            r"(?i)^(?:n|v|vt|vi|adj|adv|prep|conj|pron|art|num|int|aux|det|phr|pl|a|ad)\.?(?:\s*/\s*(?:n|v|vt|vi|adj|adv|prep|conj|pron|art|num|int|aux|det|phr|pl|a|ad)\.?)*$",
        )
        .unwrap()
    })
}

fn is_cjk(ch: char) -> bool {
    matches!(
        ch,
        '\u{3400}'..='\u{9FFF}' | '\u{F900}'..='\u{FAFF}' | '\u{3000}'..='\u{303F}'
    )
}

fn contains_cjk(text: &str) -> bool {
    text.chars().any(is_cjk)
}

fn is_valid_word(word: &str) -> bool {
    let trimmed = word.trim();
    word_re().is_match(trimmed) && trimmed.chars().count() <= 48
}

fn strip_list_marker(line: &str) -> &str {
    list_marker_re()
        .find(line)
        .map(|matched| &line[matched.end()..])
        .unwrap_or(line)
}

fn split_separators(line: &str) -> Vec<&str> {
    line.split(|ch| matches!(ch, ',' | '，' | ';' | '；' | '\t'))
        .map(str::trim)
        .filter(|part| !part.is_empty())
        .collect()
}

fn strip_meaning_prefix(text: &str) -> String {
    text.trim()
        .trim_start_matches(|ch: char| {
            ch.is_whitespace()
                || matches!(
                    ch,
                    ',' | '，' | ';' | '；' | ':' | '：' | '-' | '—' | '–' | '/' | '|' | '\t'
                )
        })
        .trim()
        .to_string()
}

fn meaning_from_remainder(remainder: &str) -> Option<String> {
    let meaning = strip_meaning_prefix(remainder);
    if meaning.is_empty() || pos_only_re().is_match(&meaning) {
        return Some(String::new());
    }
    if contains_cjk(&meaning) {
        return Some(meaning);
    }
    if !meaning.chars().any(|ch| ch.is_ascii_alphabetic()) {
        return Some(String::new());
    }
    // A leftover English token is treated as a phrase or extra word, not a meaning.
    let leftover_words: Vec<&str> = meaning
        .split_whitespace()
        .filter(|part| is_valid_word(part))
        .collect();
    if leftover_words.len() == meaning.split_whitespace().count() && !leftover_words.is_empty() {
        return None;
    }
    Some(meaning)
}

fn parse_single_entry(line: &str) -> Option<ParsedWord> {
    let trimmed = strip_list_marker(line).trim();
    if trimmed.is_empty() {
        return None;
    }
    let matched = first_word_re().find(trimmed)?;
    if matched.start() > 0 {
        let prefix = trimmed[..matched.start()].trim();
        if !prefix.is_empty() {
            return None;
        }
    }
    let word = matched.as_str().trim_end_matches('.').to_string();
    if !is_valid_word(&word) {
        return None;
    }
    let meaning = meaning_from_remainder(&trimmed[matched.end()..])?;
    Some(ParsedWord { word, meaning })
}

fn parse_line(line: &str, out: &mut ParsedWordList) {
    let trimmed = line.trim();
    if trimmed.is_empty() || trimmed.starts_with('#') {
        return;
    }
    let body = strip_list_marker(trimmed).trim();
    if body.is_empty() {
        return;
    }
    let parts = split_separators(body);
    if parts.len() >= 2 && parts.iter().all(|part| is_valid_word(part)) {
        for part in parts {
            out.items.push(ParsedWord {
                word: part.to_string(),
                meaning: String::new(),
            });
        }
        return;
    }
    match parse_single_entry(body) {
        Some(item) => out.items.push(item),
        None => out.rejected += 1,
    }
}

pub fn parse_word_list(raw: &str) -> ParsedWordList {
    let mut parsed = ParsedWordList::default();
    let text = raw.strip_prefix('\u{feff}').unwrap_or(raw);
    for line in text.lines() {
        parse_line(line, &mut parsed);
    }
    parsed
}

fn senses_from_meaning(meaning: &str) -> Vec<String> {
    meaning
        .split(|ch| matches!(ch, '；' | ';' | '、'))
        .map(str::trim)
        .filter(|item| !item.is_empty())
        .map(ToString::to_string)
        .collect()
}

fn lemma_key(text: &str) -> String {
    normalize_token(text)
}

fn already_saved(keys: &HashSet<String>, word: &str, lemma: &str) -> bool {
    keys.contains(&lemma_key(word)) || keys.contains(&lemma_key(lemma))
}

fn remember_keys(keys: &mut HashSet<String>, entry: &VocabEntry) {
    if !entry.lemma.trim().is_empty() {
        keys.insert(lemma_key(&entry.lemma));
    }
    if !entry.surface.trim().is_empty() {
        keys.insert(lemma_key(&entry.surface));
    }
}

fn enrich_entry(item: &ParsedWord, dict: &Dictionary) -> Option<VocabEntry> {
    let settings = Settings::default();
    let lookup = dict.lookup(&item.word, &settings);
    let imported_senses = senses_from_meaning(&item.meaning);
    let entry = if lookup.found {
        VocabEntry {
            lemma: lookup.lemma,
            surface: item.word.clone(),
            ipa: lookup.ipa,
            pos: lookup.pos,
            senses: if imported_senses.is_empty() {
                lookup.senses
            } else {
                imported_senses
            },
            example: lookup.example,
            example_zh: lookup.example_zh,
        }
    } else {
        VocabEntry {
            lemma: normalize_token(&item.word),
            surface: item.word.clone(),
            ipa: String::new(),
            pos: String::new(),
            senses: imported_senses,
            example: String::new(),
            example_zh: String::new(),
        }
    };
    sanitize_entry(&entry)
}

fn report_message(added: usize, skipped: usize, rejected: usize, overflow: usize) -> String {
    if added == 0 && skipped == 0 && rejected == 0 && overflow == 0 {
        return "没有读到可以导入的单词。".to_string();
    }
    let mut message = format!("已加入 {added} 个，跳过重复 {skipped} 个，无效 {rejected} 个。");
    if overflow > 0 {
        message.push_str(&format!("生词本已满，另有 {overflow} 个没有加入。"));
    }
    message
}

pub fn import_words(dir: &Path, raw: &str, dict: &Dictionary) -> Result<ImportReport, String> {
    if raw.chars().count() > MAX_IMPORT_CHARS {
        return Err("导入内容太长，请拆成较小的词表再试。".to_string());
    }
    let state = load_vocab_state(dir);
    if state.corrupt {
        return Err(state.warning);
    }
    let parsed = parse_word_list(raw);
    let mut vocab = state.entries;
    let mut keys = HashSet::new();
    for entry in &vocab {
        remember_keys(&mut keys, entry);
    }
    let mut added_entries = Vec::new();
    let mut skipped = 0usize;
    let mut rejected = parsed.rejected;
    let mut overflow = 0usize;

    for item in parsed.items {
        let Some(entry) = enrich_entry(&item, dict) else {
            rejected += 1;
            continue;
        };
        if already_saved(&keys, &item.word, &entry.lemma) {
            skipped += 1;
            continue;
        }
        if vocab.len() + added_entries.len() >= MAX_ENTRIES {
            overflow += 1;
            continue;
        }
        remember_keys(&mut keys, &entry);
        added_entries.push(entry);
    }

    let added = added_entries.len();
    if added > 0 {
        added_entries.append(&mut vocab);
        vocab = added_entries;
        save_vocab(dir, &vocab)?;
    }

    Ok(ImportReport {
        ok: true,
        added,
        skipped,
        rejected,
        overflow,
        message: report_message(added, skipped, rejected, overflow),
    })
}
