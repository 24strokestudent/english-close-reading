//! Close-read an article: split first, then translate when a model is configured.

use crate::ai::{translate, TranslatedSentence};
use crate::splitter::{enumerate_sentences, Sentence};
use crate::tokenize::tokenize_sentence;
use crate::Dictionary;
use crate::Settings;
use serde::Serialize;

#[derive(Debug, Clone, Serialize)]
pub struct TokenSpan {
    pub text: String,
    pub word: bool,
}

#[derive(Debug, Clone, Serialize)]
pub struct PackedSentence {
    pub id: usize,
    pub text: String,
    pub translation: String,
    pub note: String,
    pub tokens: Vec<TokenSpan>,
}

#[derive(Debug, Clone, Serialize)]
pub struct PackedParagraph {
    pub sentences: Vec<PackedSentence>,
}

#[derive(Debug, Clone, Serialize)]
pub struct CloseReadResult {
    pub ok: bool,
    pub error_code: String,
    pub message: String,
    pub mock: bool,
    pub sentence_count: usize,
    pub paragraphs: Vec<PackedParagraph>,
}

pub fn close_read(text: &str, settings: &Settings, _dictionary: &Dictionary) -> CloseReadResult {
    let settings = settings.clone().sanitized();
    let text = text.replace('\0', "");
    let text = text.trim();
    if text.is_empty() {
        return fail("empty_text", "文章是空的。请先粘贴英语文章，或点「载入示例」。", Vec::new(), 0);
    }
    if text.chars().count() > settings.max_article_chars {
        return fail(
            "too_long",
            &format!(
                "文章太长。请控制在 {} 个字符、{} 句以内，分成几段再精读。",
                settings.max_article_chars, settings.max_sentences
            ),
            Vec::new(),
            0,
        );
    }
    let sentences = enumerate_sentences(text);
    if sentences.is_empty() {
        return fail(
            "empty_text",
            "没有识别出英文句子。请检查文章里是否有句号、问号或感叹号。",
            Vec::new(),
            0,
        );
    }
    if sentences.len() > settings.max_sentences {
        return fail(
            "too_many_sentences",
            &format!(
                "句子太多（{} 句）。一次最多精读 {} 句，请分段粘贴。",
                sentences.len(),
                settings.max_sentences
            ),
            Vec::new(),
            0,
        );
    }
    if sentences.iter().any(|item| item.text.chars().count() > 1500) {
        return fail(
            "sentence_too_long",
            "有一句特别长，可能缺少句号。请检查标点后再试。",
            Vec::new(),
            0,
        );
    }

    match translate(&settings, &sentences) {
        Ok((translated, mock)) => CloseReadResult {
            ok: true,
            error_code: String::new(),
            message: if mock {
                "当前是本地演练，译文和注释是占位内容，不是模型生成的。".to_string()
            } else {
                String::new()
            },
            mock,
            sentence_count: sentences.len(),
            paragraphs: pack(&sentences, Some(&translated)),
        },
        Err(err) => CloseReadResult {
            ok: false,
            error_code: err.code,
            message: err.message,
            mock: false,
            sentence_count: sentences.len(),
            paragraphs: pack(&sentences, None),
        },
    }
}

fn fail(code: &str, message: &str, paragraphs: Vec<PackedParagraph>, count: usize) -> CloseReadResult {
    CloseReadResult {
        ok: false,
        error_code: code.to_string(),
        message: message.to_string(),
        mock: false,
        sentence_count: count,
        paragraphs,
    }
}

fn pack(sentences: &[Sentence], translations: Option<&[TranslatedSentence]>) -> Vec<PackedParagraph> {
    let mut paragraphs: Vec<PackedParagraph> = Vec::new();
    let mut last_paragraph: Option<usize> = None;
    for sentence in sentences {
        if last_paragraph != Some(sentence.paragraph) {
            paragraphs.push(PackedParagraph {
                sentences: Vec::new(),
            });
            last_paragraph = Some(sentence.paragraph);
        }
        let found = translations.and_then(|rows| rows.iter().find(|row| row.id == sentence.id));
        if let Some(current) = paragraphs.last_mut() {
            current.sentences.push(PackedSentence {
                id: sentence.id,
                text: sentence.text.clone(),
                translation: found.map(|row| row.translation.clone()).unwrap_or_default(),
                note: found.map(|row| row.note.clone()).unwrap_or_default(),
                tokens: tokenize_sentence(&sentence.text),
            });
        }
    }
    paragraphs
}
