//! Local lexicon lookup. Online lookup stays off unless the user enables it,
//! and even then only the current word is sent.

use crate::lemmatizer::{keep_as_is, lemmatize, normalize_token};
use crate::settings::{cleartext_allowed, valid_http_url, Settings};
use crate::{EXAMPLES_JSON, IRREGULARS_JSON, LEMMAS_JSON, LEXICON_JSON, OVERRIDES_JSON};
use regex::Regex;
use serde::Serialize;
use serde_json::Value;
use std::collections::{HashMap, HashSet};
use std::sync::OnceLock;
use std::time::Duration;
use url::Url;

#[derive(Debug, Clone, Serialize)]
pub struct LexiconEntry {
    pub ipa: String,
    pub pos: String,
    pub senses: Vec<String>,
    pub example: String,
    pub example_zh: String,
}

#[derive(Debug, Clone, Serialize)]
pub struct LookupResult {
    pub ok: bool,
    pub word: String,
    pub lemma: String,
    pub found: bool,
    pub ipa: String,
    pub pos: String,
    pub senses: Vec<String>,
    pub example: String,
    pub example_zh: String,
    pub source: String,
    pub message: String,
}

pub struct Dictionary {
    pub lexicon: HashMap<String, LexiconEntry>,
    pub lemmas: HashMap<String, String>,
    pub vocabulary: HashSet<String>,
}

fn word_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"^[A-Za-z]+(?:[.'’-][A-Za-z]+)*\.?$").unwrap())
}

fn entry_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"^[a-z0-9]+(?:[.'-][a-z0-9]+)*$").unwrap())
}

fn clip(text: &str, limit: usize) -> String {
    text.chars().take(limit).collect()
}

fn clean_entry(raw: &Value) -> Option<LexiconEntry> {
    let obj = raw.as_object()?;
    let senses_raw = obj.get("senses")?.as_array()?;
    let mut senses: Vec<String> = senses_raw
        .iter()
        .filter_map(|item| item.as_str())
        .map(|item| item.trim().to_string())
        .filter(|item| !item.is_empty())
        .take(6)
        .map(|item| clip(&item, 40))
        .collect();
    if senses.is_empty() {
        return None;
    }
    senses.truncate(6);
    let ipa = obj
        .get("ipa")
        .and_then(|v| v.as_str())
        .unwrap_or("")
        .trim();
    let pos = obj
        .get("pos")
        .and_then(|v| v.as_str())
        .unwrap_or("")
        .trim();
    let example = obj
        .get("example")
        .and_then(|v| v.as_str())
        .unwrap_or("")
        .trim();
    let example_zh = obj
        .get("example_zh")
        .and_then(|v| v.as_str())
        .unwrap_or("")
        .trim();
    Some(LexiconEntry {
        ipa: clip(ipa, 80),
        pos: clip(pos, 40),
        senses,
        example: clip(example, 300),
        example_zh: clip(example_zh, 300),
    })
}

fn parse_object(raw: &str, name: &str) -> Result<serde_json::Map<String, Value>, String> {
    let value: Value = serde_json::from_str(raw).map_err(|_| format!("词库文件读不了：{name}"))?;
    value
        .as_object()
        .cloned()
        .ok_or_else(|| format!("词库文件格式不对：{name}"))
}

impl Dictionary {
    pub fn from_embedded() -> Result<Self, String> {
        Self::from_json(
            LEXICON_JSON,
            LEMMAS_JSON,
            IRREGULARS_JSON,
            OVERRIDES_JSON,
            EXAMPLES_JSON,
        )
    }

    pub fn from_json(
        lexicon_json: &str,
        lemmas_json: &str,
        irregulars_json: &str,
        overrides_json: &str,
        examples_json: &str,
    ) -> Result<Self, String> {
        let mut lexicon = HashMap::new();
        for (key, raw) in parse_object(lexicon_json, "lexicon.json")? {
            if !entry_re().is_match(&key) {
                continue;
            }
            if let Some(entry) = clean_entry(&raw) {
                lexicon.insert(key, entry);
            }
        }
        if lexicon.len() < 1000 {
            return Err("本地词库太小或已损坏，无法查词。".to_string());
        }

        for (key, raw) in parse_object(overrides_json, "overrides.json")? {
            let name = key.trim().to_lowercase();
            if let Some(entry) = clean_entry(&raw) {
                if entry_re().is_match(&name) {
                    lexicon.insert(name, entry);
                }
            }
        }

        for (key, raw) in parse_object(examples_json, "examples.json")? {
            let name = key.trim().to_lowercase();
            let Some(entry) = lexicon.get_mut(&name) else {
                continue;
            };
            let Some(obj) = raw.as_object() else {
                continue;
            };
            if entry.example.is_empty() {
                if let Some(example) = obj.get("example").and_then(|v| v.as_str()) {
                    if !example.trim().is_empty() {
                        entry.example = clip(example.trim(), 300);
                    }
                }
            }
            if entry.example_zh.is_empty() {
                if let Some(example_zh) = obj.get("example_zh").and_then(|v| v.as_str()) {
                    if !example_zh.trim().is_empty() {
                        entry.example_zh = clip(example_zh.trim(), 300);
                    }
                }
            }
        }

        let mut lemmas = HashMap::new();
        load_lemma_map(&mut lemmas, lemmas_json, &lexicon)?;
        load_lemma_map(&mut lemmas, irregulars_json, &lexicon)?;
        let vocabulary = lexicon.keys().cloned().collect();
        Ok(Self {
            lexicon,
            lemmas,
            vocabulary,
        })
    }

    pub fn lookup(&self, surface: &str, settings: &Settings) -> LookupResult {
        let trimmed = surface.trim();
        if !word_re().is_match(trimmed) || trimmed.chars().count() > 48 {
            return LookupResult {
                ok: false,
                word: String::new(),
                lemma: String::new(),
                found: false,
                ipa: String::new(),
                pos: String::new(),
                senses: Vec::new(),
                example: String::new(),
                example_zh: String::new(),
                source: "none".to_string(),
                message: "请查询一个由英文字母组成的单词。".to_string(),
            };
        }
        let lemma = lemmatize(trimmed, &self.lemmas, &self.vocabulary);
        let entry = self
            .lexicon
            .get(&lemma)
            .or_else(|| self.lexicon.get(&normalize_token(trimmed)));
        if let Some(entry) = entry {
            let found_lemma = if self.lexicon.contains_key(&lemma) {
                lemma
            } else {
                normalize_token(trimmed)
            };
            return hit(trimmed, &found_lemma, entry, "local", "");
        }
        if settings.dict_online_enabled {
            if let Some(online) = self.online(&lemma, settings) {
                return online;
            }
            return miss(
                trimmed,
                &lemma,
                "本地词库没有这个词，在线词典也没有返回可用结果。",
            );
        }
        miss(trimmed, &lemma, "本地词库没有收录这个词。")
    }

    fn online(&self, lemma: &str, settings: &Settings) -> Option<LookupResult> {
        let query = lemma.replace('.', "").replace('\'', "");
        let query_re = Regex::new(r"^[A-Za-z]+(?:-[A-Za-z]+)*$").ok()?;
        if !query_re.is_match(&query) {
            return None;
        }
        if !settings.dict_online_url.contains("{word}")
            || !valid_http_url(&settings.dict_online_url.replace("{word}", "word"))
            || !cleartext_allowed(&settings.dict_online_url.replace("{word}", "word"))
        {
            return None;
        }
        let encoded = urlencoding_word(&query);
        let url = settings.dict_online_url.replace("{word}", &encoded);
        let parsed = Url::parse(&url).ok()?;
        if parsed.scheme() != "http" && parsed.scheme() != "https" {
            return None;
        }
        if !parsed.username().is_empty() || parsed.password().is_some() {
            return None;
        }
        let client = reqwest::blocking::Client::builder()
            .timeout(Duration::from_secs_f64(settings.dict_online_timeout))
            .redirect(reqwest::redirect::Policy::none())
            .build()
            .ok()?;
        let response = client.get(parsed).send().ok()?;
        if response.status() != 200 {
            return None;
        }
        let bytes = response.bytes().ok()?;
        if bytes.len() > 200_000 {
            return None;
        }
        let payload: Value = serde_json::from_slice(&bytes).ok()?;
        let parsed_entry = parse_free_dictionary(&payload)?;
        Some(hit(
            &query,
            &query,
            &parsed_entry,
            "online",
            "这是在线英英释义，本地词库没有对应中文。",
        ))
    }
}

fn urlencoding_word(word: &str) -> String {
    word.chars()
        .map(|ch| {
            if ch.is_ascii_alphanumeric() || ch == '-' {
                ch.to_string()
            } else {
                format!("%{:02X}", ch as u8)
            }
        })
        .collect()
}

fn load_lemma_map(
    lemmas: &mut HashMap<String, String>,
    raw: &str,
    lexicon: &HashMap<String, LexiconEntry>,
) -> Result<(), String> {
    for (form, lemma) in parse_object(raw, "lemmas")? {
        let Some(lemma) = lemma.as_str() else {
            continue;
        };
        let form = form.trim().to_lowercase();
        let lemma = lemma.trim().to_lowercase();
        if !form.is_empty()
            && !lemma.is_empty()
            && form != lemma
            && !keep_as_is(&form)
            && lexicon.contains_key(&lemma)
        {
            lemmas.insert(form, lemma);
        }
    }
    Ok(())
}

fn hit(surface: &str, lemma: &str, entry: &LexiconEntry, source: &str, message: &str) -> LookupResult {
    LookupResult {
        ok: true,
        word: surface.to_string(),
        lemma: lemma.to_string(),
        found: true,
        ipa: entry.ipa.clone(),
        pos: entry.pos.clone(),
        senses: entry.senses.clone(),
        example: entry.example.clone(),
        example_zh: entry.example_zh.clone(),
        source: source.to_string(),
        message: message.to_string(),
    }
}

fn miss(surface: &str, lemma: &str, message: &str) -> LookupResult {
    LookupResult {
        ok: true,
        word: surface.to_string(),
        lemma: lemma.to_string(),
        found: false,
        ipa: String::new(),
        pos: String::new(),
        senses: Vec::new(),
        example: String::new(),
        example_zh: String::new(),
        source: "none".to_string(),
        message: message.to_string(),
    }
}

fn parse_free_dictionary(payload: &Value) -> Option<LexiconEntry> {
    let item = payload.as_array()?.first()?.as_object()?;
    let mut ipa = item
        .get("phonetic")
        .and_then(|v| v.as_str())
        .unwrap_or("")
        .trim()
        .to_string();
    if ipa.is_empty() {
        if let Some(rows) = item.get("phonetics").and_then(|v| v.as_array()) {
            for row in rows {
                if let Some(text) = row.get("text").and_then(|v| v.as_str()) {
                    if !text.trim().is_empty() {
                        ipa = text.trim().to_string();
                        break;
                    }
                }
            }
        }
    }
    ipa = clip(&ipa, 80);
    let meanings = item.get("meanings")?.as_array()?;
    let mut senses = Vec::new();
    let mut example = String::new();
    let mut pos_names = Vec::new();
    for meaning in meanings.iter().take(2) {
        let Some(meaning) = meaning.as_object() else {
            continue;
        };
        if let Some(pos) = meaning.get("partOfSpeech").and_then(|v| v.as_str()) {
            if !pos.trim().is_empty() {
                pos_names.push(clip(pos.trim(), 20));
            }
        }
        let Some(definitions) = meaning.get("definitions").and_then(|v| v.as_array()) else {
            continue;
        };
        if let Some(definition) = definitions.first().and_then(|v| v.as_object()) {
            if let Some(text) = definition.get("definition").and_then(|v| v.as_str()) {
                if !text.trim().is_empty() {
                    senses.push(clip(text.trim(), 180));
                }
            }
            if example.is_empty() {
                if let Some(text) = definition.get("example").and_then(|v| v.as_str()) {
                    example = clip(text.trim(), 300);
                }
            }
        }
    }
    if senses.is_empty() {
        return None;
    }
    senses.truncate(2);
    Some(LexiconEntry {
        ipa,
        pos: pos_names.into_iter().take(2).collect::<Vec<_>>().join(" / "),
        senses,
        example,
        example_zh: String::new(),
    })
}
