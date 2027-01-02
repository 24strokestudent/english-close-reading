//! Vocabulary notebook persisted as JSON on the device.
//! Missing files are empty notebooks. Corrupt files are backed up and never
//! silently overwritten.

use serde::{Deserialize, Serialize};
use std::fs::{self, File};
use std::io::Write;
use std::path::{Path, PathBuf};

/// Enough for a full exam word list. Shared by every client that stores vocab.json.
pub const MAX_ENTRIES: usize = 8000;
const CORRUPT_BACKUP: &str = "vocab.json.corrupt";
const TEMP_NAME: &str = "vocab.json.tmp";

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct VocabEntry {
    pub lemma: String,
    #[serde(default)]
    pub surface: String,
    #[serde(default)]
    pub ipa: String,
    #[serde(default)]
    pub pos: String,
    #[serde(default)]
    pub senses: Vec<String>,
    #[serde(default)]
    pub example: String,
    #[serde(default, rename = "exampleZh", alias = "example_zh")]
    pub example_zh: String,
}

#[derive(Debug, Clone, Serialize, PartialEq, Eq)]
pub struct VocabLoad {
    pub entries: Vec<VocabEntry>,
    pub warning: String,
    pub corrupt: bool,
}

fn clip(text: &str, limit: usize) -> String {
    text.chars().take(limit).collect()
}

pub fn sanitize_entry(raw: &VocabEntry) -> Option<VocabEntry> {
    let lemma = clip(raw.lemma.trim(), 48);
    if lemma.is_empty() {
        return None;
    }
    Some(VocabEntry {
        lemma,
        surface: clip(raw.surface.trim(), 48),
        ipa: clip(raw.ipa.trim(), 80),
        pos: clip(raw.pos.trim(), 40),
        senses: raw
            .senses
            .iter()
            .filter(|item| !item.trim().is_empty())
            .take(6)
            .map(|item| clip(item, 80))
            .collect(),
        example: clip(raw.example.trim(), 300),
        example_zh: clip(raw.example_zh.trim(), 300),
    })
}

pub fn vocab_path(dir: &Path) -> PathBuf {
    dir.join("vocab.json")
}

pub fn corrupt_backup_path(dir: &Path) -> PathBuf {
    dir.join(CORRUPT_BACKUP)
}

fn parse_entries(raw: &str) -> Result<Vec<VocabEntry>, String> {
    let parsed: Vec<VocabEntry> =
        serde_json::from_str(raw).map_err(|_| "生词本文件损坏，无法解析。".to_string())?;
    Ok(parsed
        .iter()
        .filter_map(sanitize_entry)
        .take(MAX_ENTRIES)
        .collect())
}

fn backup_corrupt(dir: &Path, raw: &[u8]) -> Result<(), String> {
    fs::create_dir_all(dir).map_err(|_| "生词本目录写不进去。".to_string())?;
    let backup = corrupt_backup_path(dir);
    if !backup.exists() {
        fs::write(&backup, raw).map_err(|_| "损坏的生词本没有备份成功。".to_string())?;
    }
    Ok(())
}

fn file_is_corrupt(raw: &[u8]) -> bool {
    match std::str::from_utf8(raw) {
        Ok(text) => parse_entries(text).is_err(),
        Err(_) => true,
    }
}

pub fn load_vocab_state(dir: &Path) -> VocabLoad {
    let path = vocab_path(dir);
    if !path.exists() {
        return VocabLoad {
            entries: Vec::new(),
            warning: String::new(),
            corrupt: false,
        };
    }
    let raw = match fs::read(&path) {
        Ok(bytes) => bytes,
        Err(_) => {
            return VocabLoad {
                entries: Vec::new(),
                warning: "生词本文件读不出来，已尽量保留原文件。请不要急着覆盖。".to_string(),
                corrupt: true,
            };
        }
    };
    match std::str::from_utf8(&raw).ok().map(parse_entries) {
        Some(Ok(entries)) => VocabLoad {
            entries,
            warning: String::new(),
            corrupt: false,
        },
        _ => {
            let warning = if backup_corrupt(dir, &raw).is_ok() {
                "生词本文件损坏，已备份为 vocab.json.corrupt。修好或确认后再保存，避免覆盖坏文件。".to_string()
            } else {
                "生词本文件损坏，而且备份没有写成。原文件仍保留着。".to_string()
            };
            VocabLoad {
                entries: Vec::new(),
                warning,
                corrupt: true,
            }
        }
    }
}

pub fn load_vocab(dir: &Path) -> Vec<VocabEntry> {
    load_vocab_state(dir).entries
}

fn atomic_write(path: &Path, contents: &str) -> Result<(), String> {
    let dir = path.parent().unwrap_or_else(|| Path::new("."));
    fs::create_dir_all(dir).map_err(|_| "生词本目录写不进去。".to_string())?;
    let tmp = dir.join(TEMP_NAME);
    {
        let mut file = File::create(&tmp).map_err(|_| "生词本没有保存成功，可能是存储空间已满。".to_string())?;
        file.write_all(contents.as_bytes())
            .map_err(|_| "生词本没有保存成功，可能是存储空间已满。".to_string())?;
        file.sync_all()
            .map_err(|_| "生词本没有保存成功，可能是存储空间已满。".to_string())?;
    }
    fs::rename(&tmp, path).map_err(|_| {
        let _ = fs::remove_file(&tmp);
        "生词本没有保存成功，可能是存储空间已满。".to_string()
    })?;
    if let Ok(dir_file) = File::open(dir) {
        let _ = dir_file.sync_all();
    }
    Ok(())
}

fn preserve_corrupt_before_write(dir: &Path) -> Result<(), String> {
    let path = vocab_path(dir);
    if !path.exists() {
        return Ok(());
    }
    let raw = fs::read(&path).unwrap_or_default();
    if file_is_corrupt(&raw) {
        backup_corrupt(dir, &raw)?;
    }
    Ok(())
}

pub fn save_vocab(dir: &Path, entries: &[VocabEntry]) -> Result<(), String> {
    preserve_corrupt_before_write(dir)?;
    let cleaned: Vec<VocabEntry> = entries.iter().filter_map(sanitize_entry).take(MAX_ENTRIES).collect();
    let json = serde_json::to_string_pretty(&cleaned).map_err(|_| "生词本没有保存成功。".to_string())?;
    atomic_write(&vocab_path(dir), &json)
}

pub fn add_word(dir: &Path, entry: VocabEntry) -> Result<Vec<VocabEntry>, String> {
    let Some(entry) = sanitize_entry(&entry) else {
        return Err("这个词不能加入生词本。".to_string());
    };
    let state = load_vocab_state(dir);
    if state.corrupt {
        return Err(state.warning);
    }
    let mut vocab = state.entries;
    vocab.retain(|item| item.lemma != entry.lemma);
    vocab.insert(0, entry);
    vocab.truncate(MAX_ENTRIES);
    save_vocab(dir, &vocab)?;
    Ok(vocab)
}

pub fn remove_word(dir: &Path, lemma: &str) -> Result<Vec<VocabEntry>, String> {
    let state = load_vocab_state(dir);
    if state.corrupt {
        return Err(state.warning);
    }
    let mut vocab = state.entries;
    vocab.retain(|item| item.lemma != lemma);
    save_vocab(dir, &vocab)?;
    Ok(vocab)
}

pub fn clear_vocab(dir: &Path) -> Result<Vec<VocabEntry>, String> {
    let state = load_vocab_state(dir);
    if state.corrupt {
        // Clearing after a corrupt file is an explicit reset: keep the backup, then write empty.
        save_vocab(dir, &[])?;
        return Ok(Vec::new());
    }
    save_vocab(dir, &[])?;
    Ok(Vec::new())
}
