//! Call an OpenAI-compatible chat endpoint. Model output is parsed as JSON only.

use crate::settings::{cleartext_allowed, valid_http_url, Settings};
use crate::splitter::Sentence;
use crate::{CLOSE_READING_PROMPT, REPAIR_PROMPT};
use regex::Regex;
use serde::Serialize;
use serde_json::{json, Value};
use std::collections::{HashMap, HashSet};
use std::sync::OnceLock;
use std::time::Duration;
use url::Url;

#[derive(Debug, Clone)]
pub struct AiError {
    pub code: String,
    pub message: String,
}

impl AiError {
    fn new(code: &str, message: impl Into<String>) -> Self {
        Self {
            code: code.to_string(),
            message: message.into(),
        }
    }
}

#[derive(Debug, Clone, Serialize)]
pub struct TranslatedSentence {
    pub id: usize,
    pub translation: String,
    pub note: String,
}

fn fence_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"(?i)^```(?:json)?\s*|\s*```$").unwrap())
}

fn alignment_error() -> AiError {
    AiError::new(
        "bad_alignment",
        "模型返回的句子数量和原文对不上，自动重试后仍然无法对齐。请缩短文章或换一个模型后再试。原文没有被改写。",
    )
}

fn user_message(sentences: &[Sentence], repair: bool) -> String {
    let ids = sentences
        .iter()
        .map(|item| item.id.to_string())
        .collect::<Vec<_>>()
        .join(",");
    let mut lines = vec![
        format!("句子总数：{}", sentences.len()),
        format!("id 必须恰好是：{ids}"),
        String::new(),
    ];
    lines.extend(sentences.iter().map(|item| format!("[{}] {}", item.id, item.text)));
    if repair {
        lines.push(String::new());
        lines.push("上一次的输出不合格。请按上面的 id 重写，只返回 JSON。".to_string());
    }
    lines.join("\n")
}

pub fn parse_alignment(raw: &str, count: usize) -> Result<Vec<TranslatedSentence>, AiError> {
    let mut text = raw.trim().to_string();
    text = fence_re().replace_all(&text, "").trim().to_string();
    let data: Value = match serde_json::from_str(&text) {
        Ok(value) => value,
        Err(_) => {
            let start = text.find('{');
            let end = text.rfind('}');
            match (start, end) {
                (Some(start), Some(end)) if end > start => {
                    serde_json::from_str(&text[start..=end]).map_err(|_| alignment_error())?
                }
                _ => return Err(alignment_error()),
            }
        }
    };
    let rows = data
        .get("sentences")
        .and_then(|v| v.as_array())
        .ok_or_else(alignment_error)?;
    if rows.len() != count {
        return Err(alignment_error());
    }
    let mut found: HashMap<usize, TranslatedSentence> = HashMap::new();
    for row in rows {
        let obj = row.as_object().ok_or_else(alignment_error)?;
        let sentence_id = obj
            .get("id")
            .and_then(|v| v.as_u64())
            .ok_or_else(alignment_error)? as usize;
        // Reject JSON numbers that are not integers, matching the original type check.
        if obj.get("id").and_then(|v| v.as_i64()).is_none() {
            return Err(alignment_error());
        }
        let translation = obj
            .get("translation")
            .and_then(|v| v.as_str())
            .ok_or_else(alignment_error)?;
        let note = obj
            .get("note")
            .and_then(|v| v.as_str())
            .ok_or_else(alignment_error)?;
        let translation = translation.replace('\0', "").trim().to_string();
        let note = note.replace('\0', "").trim().to_string();
        if translation.is_empty() || note.is_empty() || found.contains_key(&sentence_id) {
            return Err(alignment_error());
        }
        found.insert(
            sentence_id,
            TranslatedSentence {
                id: sentence_id,
                translation: clip(&translation, 2000),
                note: clip(&note, 800),
            },
        );
    }
    let expected: HashSet<usize> = (0..count).collect();
    let actual: HashSet<usize> = found.keys().copied().collect();
    if actual != expected {
        return Err(alignment_error());
    }
    Ok((0..count).map(|index| found.remove(&index).unwrap()).collect())
}

fn clip(text: &str, limit: usize) -> String {
    text.chars().take(limit).collect()
}

pub fn translate(settings: &Settings, sentences: &[Sentence]) -> Result<(Vec<TranslatedSentence>, bool), AiError> {
    if settings.ai_mock {
        return Ok((sentences.iter().map(mock_row).collect(), true));
    }
    if let Some(message) = settings.readiness_message() {
        return Err(AiError::new("missing_api_key", message));
    }
    let first = complete(settings, sentences, false)?;
    match parse_alignment(&first, sentences.len()) {
        Ok(rows) => Ok((rows, false)),
        Err(_) => {
            let second = complete(settings, sentences, true)?;
            Ok((parse_alignment(&second, sentences.len())?, false))
        }
    }
}

fn complete(settings: &Settings, sentences: &[Sentence], repair: bool) -> Result<String, AiError> {
    let mut system = CLOSE_READING_PROMPT.trim().to_string();
    if system.is_empty() {
        return Err(AiError::new("missing_prompt", "提示词文件是空的。"));
    }
    if repair {
        let extra = REPAIR_PROMPT.trim();
        if extra.is_empty() {
            return Err(AiError::new("missing_prompt", "提示词文件是空的。"));
        }
        system = format!("{system}\n\n{extra}");
    }
    let url = chat_url(&settings.ai_base_url)?;
    let payload = json!({
        "model": settings.ai_model,
        "temperature": 0.3,
        "max_tokens": (400 + sentences.len() * 220).min(8192),
        "messages": [
            {"role": "system", "content": system},
            {"role": "user", "content": user_message(sentences, repair)}
        ]
    });
    let timeout = Duration::from_secs_f64(settings.ai_timeout);
    let client = reqwest::blocking::Client::builder()
        .timeout(timeout)
        .connect_timeout(Duration::from_secs(10))
        .redirect(reqwest::redirect::Policy::none())
        .build()
        .map_err(|_| AiError::new("ai_unreachable", "连不上模型服务。请检查接口地址，以及 Ollama 或网络是否已经启动。"))?;
    let response = post(&client, &url, &payload, settings, true)?;
    let bytes = response
        .bytes()
        .map_err(|_| AiError::new("ai_bad_response", "模型没有返回 JSON。请检查模型是否支持对话接口。"))?;
    if bytes.len() > 2_000_000 {
        return Err(AiError::new(
            "ai_bad_response",
            "模型返回的内容过长，已中止。请缩短文章后再试。",
        ));
    }
    let body: Value = serde_json::from_slice(&bytes)
        .map_err(|_| AiError::new("ai_bad_response", "模型没有返回 JSON。请检查模型是否支持对话接口。"))?;
    let content = body
        .pointer("/choices/0/message/content")
        .and_then(|v| v.as_str())
        .unwrap_or("");
    if content.trim().is_empty() {
        return Err(AiError::new(
            "ai_bad_response",
            "模型返回了空内容。请重试，或换一个模型。",
        ));
    }
    Ok(content.to_string())
}

fn post(
    client: &reqwest::blocking::Client,
    url: &str,
    payload: &Value,
    settings: &Settings,
    json_mode: bool,
) -> Result<reqwest::blocking::Response, AiError> {
    let mut body = payload.clone();
    if json_mode {
        body["response_format"] = json!({"type": "json_object"});
    }
    let mut request = client.post(url).json(&body);
    if !settings.ai_api_key.is_empty() {
        request = request.header("Authorization", format!("Bearer {}", settings.ai_api_key));
    }
    let response = request.send().map_err(|err| {
        if err.is_timeout() {
            AiError::new(
                "ai_timeout",
                "模型响应超时。可以缩短文章，或在设置里把等待时间调大。",
            )
        } else {
            AiError::new(
                "ai_unreachable",
                "连不上模型服务。请检查接口地址，以及 Ollama 或网络是否已经启动。",
            )
        }
    })?;
    let status = response.status().as_u16();
    if status == 400 && json_mode {
        return post(client, url, payload, settings, false);
    }
    if status >= 400 {
        let body = response.bytes().unwrap_or_default();
        let text = String::from_utf8_lossy(&body);
        let server_message = crate::relay::parse_error_message(&text);
        if status == 402 {
            return Err(AiError::new(
                "quota_exhausted",
                server_message.unwrap_or_else(|| "剩余次数不足，请充值或更换兑换码。".to_string()),
            ));
        }
        if matches!(status, 401 | 403) {
            return Err(AiError::new(
                "ai_unauthorized",
                server_message.unwrap_or_else(|| {
                    format!("模型服务拒绝了密钥（HTTP {status}）。请检查设置里的 API 密钥。")
                }),
            ));
        }
        if status == 429 {
            return Err(AiError::new(
                "ai_rate_limited",
                server_message.unwrap_or_else(|| "模型服务请求太频繁。请稍后再试。".to_string()),
            ));
        }
        return Err(AiError::new(
            "ai_http_error",
            server_message.unwrap_or_else(|| {
                format!("模型服务返回了错误（HTTP {status}）。请检查地址、模型名和密钥是否匹配。")
            }),
        ));
    }
    Ok(response)
}

fn chat_url(base_url: &str) -> Result<String, AiError> {
    let mut base = base_url.trim().trim_end_matches('/').to_string();
    if let Some(stripped) = base.strip_suffix("/chat/completions") {
        base = stripped.to_string();
    }
    if !valid_http_url(&base) {
        return Err(AiError::new(
            "bad_base_url",
            "接口地址需要以 http:// 或 https:// 开头，而且不要把密钥写进地址。",
        ));
    }
    if !cleartext_allowed(&base) {
        return Err(AiError::new(
            "bad_base_url",
            "明文 HTTP 只允许本机或局域网地址。公网接口请使用 https://，避免把密钥发到明文连接。",
        ));
    }
    let parsed = Url::parse(&base).map_err(|_| {
        AiError::new(
            "bad_base_url",
            "接口地址需要以 http:// 或 https:// 开头，而且不要把密钥写进地址。",
        )
    })?;
    if parsed.host_str().is_none() {
        return Err(AiError::new(
            "bad_base_url",
            "接口地址需要以 http:// 或 https:// 开头，而且不要把密钥写进地址。",
        ));
    }
    Ok(format!("{base}/chat/completions"))
}

fn mock_row(sentence: &Sentence) -> TranslatedSentence {
    TranslatedSentence {
        id: sentence.id,
        translation: format!(
            "【演练译文】第 {} 句的占位翻译，不是模型生成的。",
            sentence.id + 1
        ),
        note: "演练模式不分析语法。".to_string(),
    }
}
