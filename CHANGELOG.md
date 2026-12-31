# Changelog

All notable changes to this project are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/),
and this project uses [Semantic Versioning](https://semver.org/).

## [0.1.0-beta.1] - 2026-12-31

这是首个公开测试版（beta），不是正式版。真实模型生成的译文和结构说明尚未验证。

### Added

- 将本地英文精读小站重写为 Android 应用，核心逻辑使用 Rust。
- 支持粘贴文章、载入示例、按句查看译文和结构说明。
- 点词查询本地词库，生词本保存在设备上。
- 支持 OpenAI 兼容接口，以及本机或局域网里的 Ollama。
- 提供调试包构建脚本，以及按 `v*` 标签发布的 GitHub Actions 流程。

### Fixed

- 开始精读时收起软键盘并清除输入框焦点。
- 避免底部导航栏挡住设置页和列表底部内容。
- 修正 `like` / `liked` 中不贴切的「可能」义项。
- API 密钥改为 Android Keystore 加密保存，并迁移旧的明文配置。
- 生词本损坏时先备份，写入改为原子替换。
- 公网明文 HTTP 会被拒绝，避免把密钥发到明文连接。

### Security

- 关闭应用备份和设备迁移中的设置、生词本数据。
- 正式包默认不可调试，签名材料只通过环境变量提供。
