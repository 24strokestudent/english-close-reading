//! Built-in reading relay: balance and redeem-code recharge.
//! Tokens and redeem codes are never written into source. Callers pass them in.

use crate::settings::{cleartext_allowed, valid_http_url};
use serde::Serialize;
use serde_json::{json, Value};
use std::time::Duration;
use url::Url;

pub const DEFAULT_RELAY_BASE_URL: &str = "https://reading.24strokestudent.tech/reading/v1";
pub const LEGACY_RELAY_BASE_URL: &str = "https://47-111-75-60.sslip.io/reading/v1";
pub const DEFAULT_RELAY_MODEL: &str = "qwen3.7-flash";
pub const RELAY_REDEEM_PAGE: &str = "https://reading.24strokestudent.tech/reading/redeem";

/// Rewrite a saved beta.4 relay Base URL to the current default host.
/// Trailing slashes and surrounding whitespace are ignored.
pub fn migrate_legacy_relay_base_url(raw: &str) -> String {
    let trimmed = raw.trim();
    if trimmed.trim_end_matches('/') == LEGACY_RELAY_BASE_URL {
        DEFAULT_RELAY_BASE_URL.to_string()
    } else {
        trimmed.to_string()
    }
}

const RELAY_TIMEOUT_SECS: u64 = 20;
const MAX_BODY_BYTES: usize = 64_000;

#[derive(Debug, Clone, Serialize)]
pub struct RelayError {
    pub code: String,
    pub message: String,
    pub http_status: u16,
}

impl RelayError {
    fn new(code: &str, message: impl Into<String>, http_status: u16) -> Self {
        Self {
            code: code.to_string(),
            message: message.into(),
            http_status,
        }
    }
}

#[derive(Debug, Clone, Serialize, PartialEq, Eq)]
pub struct Balance {
    pub username: String,
    pub remaining_credits: i64,
    pub used_credits: i64,
    pub total_credits: i64,
    pub enabled: bool,
}

#[derive(Debug, Clone, Serialize, PartialEq, Eq)]
pub struct RedeemResult {
    pub message: String,
    pub remaining_credits: i64,
    pub token: String,
}

pub fn parse_error_message(body: &str) -> Option<String> {
    let value: Value = serde_json::from_str(body).ok()?;
    let message = value
        .pointer("/error/message")
        .and_then(|item| item.as_str())
        .or_else(|| value.get("message").and_then(|item| item.as_str()))
        .unwrap_or("")
        .replace('\0', "")
        .trim()
        .to_string();
    if message.is_empty() {
        None
    } else {
        Some(clip(&message, 400))
    }
}

pub fn parse_balance_body(body: &str) -> Result<Balance, RelayError> {
    let value: Value = serde_json::from_str(body).map_err(|_| {
        RelayError::new("relay_bad_response", "余额结果不是 JSON。请稍后重试。", 0)
    })?;
    if value.get("error").is_some() {
        return Err(RelayError::new(
            "relay_bad_response",
            parse_error_message(body).unwrap_or_else(|| "余额查询失败。请稍后重试。".to_string()),
            0,
        ));
    }
    let username = value
        .get("username")
        .and_then(|item| item.as_str())
        .unwrap_or("")
        .trim()
        .to_string();
    if username.is_empty() {
        return Err(RelayError::new(
            "relay_bad_response",
            "余额结果缺少用户名。请重新登录后再试。",
            0,
        ));
    }
    Ok(Balance {
        username,
        remaining_credits: json_i64(&value, "remaining_credits"),
        used_credits: json_i64(&value, "used_credits"),
        total_credits: json_i64(&value, "total_credits"),
        enabled: value.get("enabled").and_then(|item| item.as_bool()).unwrap_or(true),
    })
}

pub fn parse_redeem_body(body: &str) -> Result<RedeemResult, RelayError> {
    let value: Value = serde_json::from_str(body).map_err(|_| {
        RelayError::new("relay_bad_response", "兑换结果不是 JSON。请稍后重试。", 0)
    })?;
    if value.get("error").is_some() {
        return Err(RelayError::new(
            "relay_bad_response",
            parse_error_message(body).unwrap_or_else(|| "兑换没有完成。请稍后重试。".to_string()),
            0,
        ));
    }
    let remaining = value.get("remaining_credits").and_then(json_number);
    if remaining.is_none() {
        return Err(RelayError::new(
            "relay_bad_response",
            "兑换结果缺少剩余次数。请稍后重试。",
            0,
        ));
    }
    let token = value
        .get("token")
        .and_then(|item| item.as_str())
        .unwrap_or("")
        .trim()
        .to_string();
    Ok(RedeemResult {
        message: value
            .get("message")
            .and_then(|item| item.as_str())
            .unwrap_or("")
            .replace('\0', "")
            .trim()
            .to_string(),
        remaining_credits: remaining.unwrap_or(0),
        token,
    })
}

pub fn normalize_username(raw: &str) -> Result<String, RelayError> {
    let username = raw.trim().to_string();
    let count = username.chars().count();
    if count < 2 || count > 32 {
        return Err(RelayError::new(
            "bad_username",
            "用户名需要 2 到 32 个字符。",
            0,
        ));
    }
    if !username.chars().all(username_char_allowed) {
        return Err(RelayError::new(
            "bad_username",
            "用户名只能用中文、字母、数字、下划线或短横线。",
            0,
        ));
    }
    Ok(username)
}

pub fn normalize_token(raw: &str) -> Result<String, RelayError> {
    let token = raw.trim().to_string();
    if token.is_empty() {
        return Err(RelayError::new("bad_token", "请先粘贴 rd_ 开头的密钥。", 0));
    }
    if !token.starts_with("rd_") {
        return Err(RelayError::new(
            "bad_token",
            "密钥应以 rd_ 开头。请检查是否复制完整。",
            0,
        ));
    }
    if token.chars().any(|ch| ch.is_whitespace()) || token.len() > 256 {
        return Err(RelayError::new("bad_token", "密钥格式不正确。请重新复制后再试。", 0));
    }
    Ok(token)
}

pub fn normalize_code(raw: &str) -> Result<String, RelayError> {
    let code = raw.trim().to_string();
    if code.is_empty() {
        return Err(RelayError::new("bad_code", "请填写兑换码。", 0));
    }
    if code.chars().count() > 64 {
        return Err(RelayError::new("bad_code", "兑换码太长。请检查后再试。", 0));
    }
    Ok(code)
}

pub fn normalize_mode(raw: &str) -> Result<String, RelayError> {
    match raw.trim() {
        "register" | "topup" => Ok(raw.trim().to_string()),
        _ => Err(RelayError::new(
            "bad_mode",
            "兑换方式不正确。请选择新用户开户或老用户续费。",
            0,
        )),
    }
}

pub fn relay_base_url(raw: &str) -> Result<String, RelayError> {
    let mut base = migrate_legacy_relay_base_url(raw)
        .trim_end_matches('/')
        .to_string();
    if base.is_empty() {
        base = DEFAULT_RELAY_BASE_URL.to_string();
    }
    if let Some(stripped) = base.strip_suffix("/chat/completions") {
        base = stripped.trim_end_matches('/').to_string();
    }
    if !valid_http_url(&base) {
        return Err(RelayError::new(
            "bad_base_url",
            "充值服务地址需要以 https:// 开头。",
            0,
        ));
    }
    if !cleartext_allowed(&base) {
        return Err(RelayError::new(
            "bad_base_url",
            "明文 HTTP 只允许本机或局域网地址。公网充值服务请使用 https://。",
            0,
        ));
    }
    let parsed = Url::parse(&base).map_err(|_| {
        RelayError::new("bad_base_url", "充值服务地址需要以 https:// 开头。", 0)
    })?;
    if parsed.host_str().is_none() {
        return Err(RelayError::new(
            "bad_base_url",
            "充值服务地址需要以 https:// 开头。",
            0,
        ));
    }
    Ok(base)
}

pub fn fetch_balance_json(token: &str, base_url: &str) -> String {
    match fetch_balance(token, base_url) {
        Ok(balance) => json!({
            "ok": true,
            "username": balance.username,
            "remaining_credits": balance.remaining_credits,
            "used_credits": balance.used_credits,
            "total_credits": balance.total_credits,
            "enabled": balance.enabled,
            "base_url": relay_base_url(base_url).unwrap_or_else(|_| DEFAULT_RELAY_BASE_URL.to_string()),
            "model": DEFAULT_RELAY_MODEL,
        })
        .to_string(),
        Err(err) => error_json(&err),
    }
}

pub fn redeem_json(payload: &str) -> String {
    let parsed: Value = match serde_json::from_str(payload) {
        Ok(value) => value,
        Err(_) => {
            return error_json(&RelayError::new(
                "bad_request",
                "兑换请求写不出来。请重试。",
                0,
            ))
        }
    };
    let mode = parsed.get("mode").and_then(|item| item.as_str()).unwrap_or("");
    let username = parsed.get("username").and_then(|item| item.as_str()).unwrap_or("");
    let code = parsed.get("code").and_then(|item| item.as_str()).unwrap_or("");
    let base_url = parsed.get("base_url").and_then(|item| item.as_str()).unwrap_or("");
    match redeem(mode, username, code, base_url) {
        Ok(result) => json!({
            "ok": true,
            "message": result.message,
            "remaining_credits": result.remaining_credits,
            "token": result.token,
            "base_url": relay_base_url(base_url).unwrap_or_else(|_| DEFAULT_RELAY_BASE_URL.to_string()),
            "model": DEFAULT_RELAY_MODEL,
        })
        .to_string(),
        Err(err) => error_json(&err),
    }
}

pub fn fetch_balance(token: &str, base_url: &str) -> Result<Balance, RelayError> {
    let token = normalize_token(token)?;
    let base = relay_base_url(base_url)?;
    let url = format!("{base}/balance");
    let (status, body) = send("GET", &url, None, Some(&token))?;
    if status == 200 {
        return parse_balance_body(&body);
    }
    Err(http_error(status, &body, "余额查询失败。请检查密钥后重试。"))
}

pub fn redeem(mode: &str, username: &str, code: &str, base_url: &str) -> Result<RedeemResult, RelayError> {
    let mode = normalize_mode(mode)?;
    let username = normalize_username(username)?;
    let code = normalize_code(code)?;
    let base = relay_base_url(base_url)?;
    let url = format!("{base}/redeem");
    let payload = json!({
        "mode": mode,
        "username": username,
        "code": code,
    });
    let (status, body) = send("POST", &url, Some(&payload), None)?;
    if status == 200 {
        let result = parse_redeem_body(&body)?;
        if mode == "register" && result.token.is_empty() {
            return Err(RelayError::new(
                "relay_bad_response",
                "开户成功，但没有返回密钥。请到网页兑换页查看，或稍后重试。",
                200,
            ));
        }
        if !result.token.is_empty() {
            normalize_token(&result.token)?;
        }
        return Ok(result);
    }
    Err(http_error(status, &body, "兑换没有完成。请检查用户名和兑换码后重试。"))
}

fn send(
    method: &str,
    url: &str,
    payload: Option<&Value>,
    token: Option<&str>,
) -> Result<(u16, String), RelayError> {
    let client = reqwest::blocking::Client::builder()
        .timeout(Duration::from_secs(RELAY_TIMEOUT_SECS))
        .connect_timeout(Duration::from_secs(10))
        .redirect(reqwest::redirect::Policy::none())
        .build()
        .map_err(|_| RelayError::new("relay_unreachable", "连不上充值服务。请检查网络后重试。", 0))?;
    let mut request = if method == "GET" {
        client.get(url)
    } else {
        client.post(url)
    };
    if let Some(body) = payload {
        request = request.json(body);
    }
    if let Some(token) = token {
        request = request.header("Authorization", format!("Bearer {token}"));
    }
    let response = request.send().map_err(|err| {
        if err.is_timeout() {
            RelayError::new("relay_timeout", "充值服务响应超时。请稍后重试。", 0)
        } else {
            RelayError::new("relay_unreachable", "连不上充值服务。请检查网络后重试。", 0)
        }
    })?;
    let status = response.status().as_u16();
    if (300..400).contains(&status) {
        return Err(RelayError::new(
            "relay_redirect",
            "充值服务返回了跳转，已中止。请稍后重试。",
            status,
        ));
    }
    let bytes = response.bytes().map_err(|_| {
        RelayError::new("relay_bad_response", "充值服务没有返回内容。请稍后重试。", status)
    })?;
    if bytes.len() > MAX_BODY_BYTES {
        return Err(RelayError::new(
            "relay_bad_response",
            "充值服务返回的内容过长，已中止。",
            status,
        ));
    }
    Ok((status, String::from_utf8_lossy(&bytes).into_owned()))
}

fn http_error(status: u16, body: &str, fallback: &str) -> RelayError {
    let message = parse_error_message(body).unwrap_or_else(|| match status {
        401 | 403 => "密钥无效或已停用。请重新登录，或兑换新的充值卡。".to_string(),
        402 => "剩余次数不足，请充值或更换兑换码。".to_string(),
        404 => "没有找到这个账户。请检查用户名，或先开户。".to_string(),
        409 => "这个用户名已被使用。请换一个用户名，或改用续费充值。".to_string(),
        429 => "操作太频繁。请稍后再试。".to_string(),
        _ => fallback.to_string(),
    });
    let code = match status {
        400 => "relay_bad_request",
        401 | 403 => "relay_unauthorized",
        402 => "quota_exhausted",
        404 => "relay_not_found",
        409 => "relay_conflict",
        429 => "relay_rate_limited",
        _ => "relay_http_error",
    };
    RelayError::new(code, message, status)
}

fn error_json(err: &RelayError) -> String {
    json!({
        "ok": false,
        "error_code": err.code,
        "http_status": err.http_status,
        "message": err.message,
    })
    .to_string()
}

fn json_i64(value: &Value, key: &str) -> i64 {
    value.get(key).and_then(json_number).unwrap_or(0)
}

fn json_number(value: &Value) -> Option<i64> {
    value.as_i64().or_else(|| value.as_u64().map(|item| item as i64))
}

fn username_char_allowed(ch: char) -> bool {
    ch.is_ascii_alphanumeric()
        || ch == '_'
        || ch == '-'
        || ('\u{4e00}'..='\u{9fff}').contains(&ch)
}

fn clip(text: &str, limit: usize) -> String {
    text.chars().take(limit).collect()
}
