//! Model and dictionary settings. Keys never belong in source; callers pass them in.

use regex::Regex;
use serde::{Deserialize, Serialize};
use std::sync::OnceLock;
use url::Url;

const PLACEHOLDER_KEYS: &[&str] = &["", "your-key-here", "sk-your-key", "replace-me", "changeme"];

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Settings {
    #[serde(default)]
    pub ai_base_url: String,
    #[serde(default)]
    pub ai_api_key: String,
    #[serde(default)]
    pub ai_model: String,
    #[serde(default = "default_timeout")]
    pub ai_timeout: f64,
    #[serde(default)]
    pub ai_mock: bool,
    #[serde(default)]
    pub dict_online_enabled: bool,
    #[serde(default = "default_online_url")]
    pub dict_online_url: String,
    #[serde(default = "default_online_timeout")]
    pub dict_online_timeout: f64,
    #[serde(default = "default_max_chars")]
    pub max_article_chars: usize,
    #[serde(default = "default_max_sentences")]
    pub max_sentences: usize,
}

fn default_timeout() -> f64 {
    90.0
}
fn default_online_url() -> String {
    "https://api.dictionaryapi.dev/api/v2/entries/en/{word}".to_string()
}
fn default_online_timeout() -> f64 {
    6.0
}
fn default_max_chars() -> usize {
    10000
}
fn default_max_sentences() -> usize {
    60
}

impl Default for Settings {
    fn default() -> Self {
        Self {
            ai_base_url: String::new(),
            ai_api_key: String::new(),
            ai_model: String::new(),
            ai_timeout: 90.0,
            ai_mock: false,
            dict_online_enabled: false,
            dict_online_url: default_online_url(),
            dict_online_timeout: 6.0,
            max_article_chars: 10000,
            max_sentences: 60,
        }
    }
}

impl Settings {
    pub fn sanitized(mut self) -> Self {
        self.ai_base_url = crate::relay::migrate_legacy_relay_base_url(&self.ai_base_url)
            .trim_end_matches('/')
            .to_string();
        self.ai_api_key = self.ai_api_key.trim().to_string();
        if PLACEHOLDER_KEYS.contains(&self.ai_api_key.as_str()) {
            self.ai_api_key.clear();
        }
        self.ai_model = self.ai_model.trim().to_string();
        self.ai_timeout = self.ai_timeout.clamp(5.0, 300.0);
        self.dict_online_timeout = self.dict_online_timeout.clamp(1.0, 20.0);
        self.max_article_chars = self.max_article_chars.clamp(500, 20000);
        self.max_sentences = self.max_sentences.clamp(5, 120);
        if self.dict_online_url.trim().is_empty() {
            self.dict_online_url = default_online_url();
        }
        self
    }

    pub fn from_json(raw: &str) -> Self {
        serde_json::from_str::<Settings>(raw)
            .unwrap_or_default()
            .sanitized()
    }

    pub fn readiness_message(&self) -> Option<String> {
        if self.ai_mock {
            return None;
        }
        if self.ai_base_url.is_empty() || self.ai_model.is_empty() {
            return Some(
                "还没有配置模型。请打开「账户」兑换充值卡，或在「设置」里填写接口地址和模型名。使用本机或局域网里的 Ollama 时，地址填 http://主机:11434/v1 ，模型名填本地模型名，密钥可以填 ollama。"
                    .to_string(),
            );
        }
        if !valid_http_url(&self.ai_base_url) {
            return Some("接口地址需要以 http:// 或 https:// 开头，而且不要把密钥写进地址。".to_string());
        }
        if !cleartext_allowed(&self.ai_base_url) {
            return Some(
                "明文 HTTP 只允许本机或局域网地址，例如 http://127.0.0.1:11434/v1 或 http://192.168.1.8:11434/v1。公网接口请使用 https://，避免把密钥发到明文连接。"
                    .to_string(),
            );
        }
        if self.ai_api_key.is_empty() {
            let host = Url::parse(&self.ai_base_url)
                .ok()
                .and_then(|url| url.host_str().map(|h| h.to_ascii_lowercase()))
                .unwrap_or_default();
            if host != "127.0.0.1" && host != "localhost" {
                return Some(
                    "还没有填写密钥。请打开「账户」登录或兑换，或在设置里写上 API 密钥。如果用的是本机 Ollama，地址用 http://127.0.0.1:11434/v1 ，密钥可以填 ollama。"
                        .to_string(),
                );
            }
        }
        None
    }

    pub fn public_summary(&self) -> String {
        let key_state = if self.ai_api_key.is_empty() {
            "未填写"
        } else {
            "已填写"
        };
        format!(
            "模型={} 地址={} 密钥={} 在线词典={} 演练={}",
            if self.ai_model.is_empty() {
                "未设置"
            } else {
                &self.ai_model
            },
            redact_url(&self.ai_base_url),
            key_state,
            if self.dict_online_enabled { "开启" } else { "关闭" },
            if self.ai_mock { "是" } else { "否" }
        )
    }
}

pub fn valid_http_url(url: &str) -> bool {
    let Ok(parsed) = Url::parse(url.trim()) else {
        return false;
    };
    if parsed.scheme() != "http" && parsed.scheme() != "https" {
        return false;
    }
    if parsed.host_str().is_none() {
        return false;
    }
    if !parsed.username().is_empty() || parsed.password().is_some() {
        return false;
    }
    true
}

pub fn cleartext_allowed(url: &str) -> bool {
    let Ok(parsed) = Url::parse(url.trim()) else {
        return false;
    };
    if parsed.scheme() == "https" {
        return true;
    }
    if parsed.scheme() != "http" {
        return false;
    }
    parsed.host_str().map(is_local_or_lan_host).unwrap_or(false)
}

pub fn is_local_or_lan_host(host: &str) -> bool {
    let host = host.trim().trim_matches(|ch| ch == '[' || ch == ']').to_ascii_lowercase();
    if host == "localhost" || host.ends_with(".localhost") || host.ends_with(".local") {
        return true;
    }
    if let Ok(ip) = host.parse::<std::net::IpAddr>() {
        return match ip {
            std::net::IpAddr::V4(v4) => {
                v4.is_loopback() || v4.is_private() || v4.is_link_local()
            }
            std::net::IpAddr::V6(v6) => {
                v6.is_loopback() || v6.is_unique_local() || v6.is_unicast_link_local()
            }
        };
    }
    false
}

pub fn redact_url(url: &str) -> String {
    if url.is_empty() {
        return "未设置".to_string();
    }
    match Url::parse(url) {
        Ok(parsed) => {
            let host = parsed.host_str().unwrap_or("");
            let port = parsed
                .port()
                .map(|p| format!(":{p}"))
                .unwrap_or_default();
            format!("{}://{}{}{}", parsed.scheme(), host, port, parsed.path())
        }
        Err(_) => redact_secrets(url),
    }
}

pub fn redact_secrets(text: &str) -> String {
    static PATTERNS: OnceLock<Vec<Regex>> = OnceLock::new();
    let patterns = PATTERNS.get_or_init(|| {
        vec![
            Regex::new(r"(?i)Bearer\s+[A-Za-z0-9._\-]{6,}").unwrap(),
            Regex::new(r"sk-[A-Za-z0-9_\-]{8,}").unwrap(),
            Regex::new(r"(?i)(api[_-]?key|authorization)\s*[=:]\s*\S+").unwrap(),
        ]
    });
    let mut redacted = text.to_string();
    for pattern in patterns {
        redacted = pattern.replace_all(&redacted, "[redacted]").into_owned();
    }
    redacted
}
