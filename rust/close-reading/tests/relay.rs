use close_reading::relay::{
    fetch_balance, migrate_legacy_relay_base_url, normalize_code, normalize_mode, normalize_token,
    normalize_username, parse_balance_body, parse_error_message, parse_redeem_body, redeem,
    redeem_json, relay_base_url, DEFAULT_RELAY_BASE_URL, DEFAULT_RELAY_MODEL, LEGACY_RELAY_BASE_URL,
};
use serde_json::Value;
use std::io::{Read, Write};
use std::net::TcpListener;
use std::thread;
use std::time::Duration;

#[test]
fn parses_balance_success_payload() {
    let balance = parse_balance_body(
        r#"{"username":"小明","remaining_credits":300,"used_credits":0,"total_credits":300,"enabled":true}"#,
    )
    .expect("balance");
    assert_eq!(balance.username, "小明");
    assert_eq!(balance.remaining_credits, 300);
    assert_eq!(balance.used_credits, 0);
    assert_eq!(balance.total_credits, 300);
    assert!(balance.enabled);
}

#[test]
fn parses_register_and_topup_payloads() {
    let registered = parse_redeem_body(
        r#"{"message":"开户成功","remaining_credits":300,"token":"rd_test_token_123"}"#,
    )
    .expect("register");
    assert_eq!(registered.remaining_credits, 300);
    assert_eq!(registered.token, "rd_test_token_123");

    let topped = parse_redeem_body(r#"{"message":"充值成功","remaining_credits":600}"#).expect("topup");
    assert_eq!(topped.remaining_credits, 600);
    assert!(topped.token.is_empty());
}

#[test]
fn parses_server_error_message() {
    let message = parse_error_message(
        r#"{"error":{"message":"剩余次数不足，请充值或更换兑换码。","type":"quota","code":"insufficient_quota"}}"#,
    )
    .expect("message");
    assert!(message.contains("剩余次数不足"));
}

#[test]
fn rejects_bad_username_and_token() {
    assert!(normalize_username("a").is_err());
    assert!(normalize_username("hello world").is_err());
    assert_eq!(normalize_username("  读者_01  ").unwrap(), "读者_01");
    assert_eq!(normalize_username(&"读".repeat(32)).unwrap().chars().count(), 32);
    assert!(normalize_username(&"读".repeat(33)).is_err());
    assert!(normalize_token("sk-not-relay").is_err());
    assert!(normalize_token("").is_err());
    assert!(normalize_token("rd_has space").is_err());
    assert_eq!(normalize_token("  rd_abc  ").unwrap(), "rd_abc");
}

#[test]
fn rejects_bad_redeem_code_and_mode() {
    assert!(normalize_code("").is_err());
    assert!(normalize_code("   ").is_err());
    assert_eq!(normalize_code("  RDM-AAAA-BBBB-CCCC  ").unwrap(), "RDM-AAAA-BBBB-CCCC");
    assert!(normalize_code(&"R".repeat(65)).is_err());
    assert_eq!(normalize_mode(" register ").unwrap(), "register");
    assert_eq!(normalize_mode("topup").unwrap(), "topup");
    assert!(normalize_mode("login").is_err());
}

#[test]
fn rejects_incomplete_balance_and_redeem_payloads() {
    let missing_user = parse_balance_body(r#"{"remaining_credits":300}"#).expect_err("username");
    assert!(missing_user.message.contains("用户名"));

    let bad_json = parse_balance_body("not-json").expect_err("json");
    assert!(bad_json.message.contains("JSON"));

    let error_body = parse_balance_body(
        r#"{"error":{"message":"密钥无效或已停用。请重新登录，或兑换新的充值卡。"}}"#,
    )
    .expect_err("error object");
    assert!(error_body.message.contains("密钥无效"));

    let missing_credits = parse_redeem_body(r#"{"message":"开户成功","token":"rd_test"}"#)
        .expect_err("remaining");
    assert!(missing_credits.message.contains("剩余次数"));

    let redeem_error = parse_redeem_body(r#"{"error":{"message":"兑换码无效。"}}"#).expect_err("redeem error");
    assert!(redeem_error.message.contains("兑换码无效"));
}

#[test]
fn redeem_json_rejects_a_malformed_request() {
    let raw = redeem_json("{");
    let value: Value = serde_json::from_str(&raw).unwrap();
    assert_eq!(value["ok"], false);
    assert!(value["message"].as_str().unwrap_or("").contains("兑换请求"));
}

#[test]
fn default_relay_constants_are_https() {
    assert_eq!(
        DEFAULT_RELAY_BASE_URL,
        "https://reading.24strokestudent.tech/reading/v1"
    );
    assert!(DEFAULT_RELAY_BASE_URL.starts_with("https://"));
    assert_eq!(DEFAULT_RELAY_MODEL, "qwen3.7-flash");
}

#[test]
fn migrates_legacy_sslip_relay_base_url() {
    assert_eq!(
        migrate_legacy_relay_base_url(LEGACY_RELAY_BASE_URL),
        DEFAULT_RELAY_BASE_URL
    );
    assert_eq!(
        migrate_legacy_relay_base_url(&format!("{LEGACY_RELAY_BASE_URL}/")),
        DEFAULT_RELAY_BASE_URL
    );
    assert_eq!(
        migrate_legacy_relay_base_url(&format!("  {LEGACY_RELAY_BASE_URL}/  ")),
        DEFAULT_RELAY_BASE_URL
    );
    assert_eq!(
        migrate_legacy_relay_base_url("https://api.openai.com/v1"),
        "https://api.openai.com/v1"
    );
    assert_eq!(
        relay_base_url(&format!("{LEGACY_RELAY_BASE_URL}/")).unwrap(),
        DEFAULT_RELAY_BASE_URL
    );
    assert_eq!(
        migrate_legacy_relay_base_url(DEFAULT_RELAY_BASE_URL),
        DEFAULT_RELAY_BASE_URL
    );
    assert_eq!(relay_base_url("").unwrap(), DEFAULT_RELAY_BASE_URL);
    assert_eq!(
        relay_base_url(&format!("{DEFAULT_RELAY_BASE_URL}/chat/completions")).unwrap(),
        DEFAULT_RELAY_BASE_URL
    );
}

#[test]
fn rejects_public_cleartext_relay_url() {
    let err = fetch_balance("rd_test", "http://example.com/v1").expect_err("public http");
    assert!(err.message.contains("https://") || err.message.contains("明文"));
}

#[test]
fn balance_and_redeem_talk_to_local_mock() {
    let base = spawn_mock();
    let balance = fetch_balance("rd_live_token", &base).expect("balance");
    assert_eq!(balance.username, "reader");
    assert_eq!(balance.remaining_credits, 280);

    let registered = redeem("register", "reader", "RDM-AAAA-BBBB-CCCC", &base).expect("register");
    assert_eq!(registered.token, "rd_new_token");
    assert_eq!(registered.remaining_credits, 300);

    let topped = redeem("topup", "reader", "RDM-DDDD-EEEE-FFFF", &base).expect("topup");
    assert!(topped.token.is_empty());
    assert_eq!(topped.remaining_credits, 600);
}

#[test]
fn unauthorized_balance_uses_server_message() {
    let base = spawn_mock();
    let err = fetch_balance("rd_bad_token", &base).expect_err("unauthorized");
    assert_eq!(err.http_status, 401);
    assert!(err.message.contains("密钥无效"));
}

#[test]
fn register_without_a_returned_token_is_rejected() {
    let base = spawn_mock();
    let err = redeem("register", "reader", "RDM-NO-TOKEN", &base).expect_err("missing token");
    assert!(err.message.contains("没有返回密钥"));
}

#[test]
fn bridge_json_helpers_round_trip_errors() {
    let raw = close_reading::bridge::relay_balance_json("sk-wrong", "");
    let value: Value = serde_json::from_str(&raw).unwrap();
    assert_eq!(value["ok"], false);
    assert!(value["message"].as_str().unwrap_or("").contains("rd_"));
}

fn spawn_mock() -> String {
    let listener = TcpListener::bind("127.0.0.1:0").expect("bind mock");
    let addr = listener.local_addr().expect("addr");
    thread::spawn(move || {
        listener.set_nonblocking(false).ok();
        for _ in 0..8 {
            let Ok((mut stream, _)) = listener.accept() else {
                break;
            };
            stream.set_read_timeout(Some(Duration::from_secs(2))).ok();
            let request = read_http_request(&mut stream);
            let (status, body) = mock_response(&request);
            let response = format!(
                "HTTP/1.1 {status} X\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{body}",
                body.len()
            );
            let _ = stream.write_all(response.as_bytes());
        }
    });
    format!("http://{addr}/v1")
}

fn read_http_request(stream: &mut std::net::TcpStream) -> String {
    let mut buf = Vec::new();
    let mut chunk = [0u8; 512];
    loop {
        let n = stream.read(&mut chunk).unwrap_or(0);
        if n == 0 {
            break;
        }
        buf.extend_from_slice(&chunk[..n]);
        if buf.windows(4).any(|window| window == b"\r\n\r\n") || buf.len() > 16_384 {
            break;
        }
    }
    String::from_utf8_lossy(&buf).into_owned()
}

fn mock_response(request: &str) -> (u16, String) {
    let lower = request.to_ascii_lowercase();
    if request.starts_with("GET /v1/balance") {
        if lower.contains("authorization: bearer rd_bad_token") {
            return (
                401,
                r#"{"error":{"message":"密钥无效或已停用。请重新登录，或兑换新的充值卡。","type":"auth","code":"unauthorized"}}"#
                    .to_string(),
            );
        }
        return (
            200,
            r#"{"username":"reader","remaining_credits":280,"used_credits":20,"total_credits":300,"enabled":true}"#
                .to_string(),
        );
    }
    if request.starts_with("POST /v1/redeem") {
        if request.contains("RDM-NO-TOKEN") {
            return (
                200,
                r#"{"message":"开户成功","remaining_credits":300}"#.to_string(),
            );
        }
        if request.contains("\"mode\":\"register\"") {
            return (
                200,
                r#"{"message":"开户成功","remaining_credits":300,"token":"rd_new_token"}"#.to_string(),
            );
        }
        return (
            200,
            r#"{"message":"充值成功","remaining_credits":600}"#.to_string(),
        );
    }
    (
        404,
        r#"{"error":{"message":"没有这个接口。","type":"not_found","code":"missing"}}"#.to_string(),
    )
}
