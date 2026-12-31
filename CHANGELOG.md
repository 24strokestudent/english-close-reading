# Changelog

All notable changes to this project are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/),
and this project uses [Semantic Versioning](https://semver.org/).

## [1.0.1] - 2026-12-31

### Fixed

- 修复软键盘弹出时底部留白被重复计算的问题。内容区先消费 Scaffold 已计入的导航栏高度，再避让键盘，避免「英语文章」卡片底边和「开始精读 / 载入示例 / 清空」按钮被裁切，也不再在键盘上方留下大块空白。

## [1.0.0] - 2026-12-31

### Changed

- 按暖纸色书院风格重做 Jetpack Compose 界面，统一 TopAppBar、状态胶囊和底部导航。
- 精读成功后折叠输入栏，进入阅读态；可再编辑文章或返回阅读。
- 「译文」「结构说明」改为独立开关，原文保持显示。
- 英文正文改为常规字重、不加下划线；已收生词用琥珀底线标记，当前点开的词用松绿高亮。
- 点词卡片、生词本和设置页按正式版排版重做。生词本清空改到顶栏，确认后逐条移出。

### Added

- 阅读态显示「共 N 句 · M 段」和文章摘要。
- 生词本图标在有词时显示数量徽章。

## [0.1.0-beta.1] - 2026-12-31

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
