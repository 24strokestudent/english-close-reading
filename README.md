# 英文精读 · Android

> 当前公开版本是 **v0.1.0-beta.1** 测试版。真实模型生成的译文和结构说明还没有用真实接口验证。

作者：郑皓天（Zheng Haotian）

这是本地英文精读工具的 Android 版。把英语文章贴进去，按句看到中文译文和一句结构说明。点句子里的单词，可以查看音标、词性和中文义项，并收进生词本。

核心逻辑用 Rust 重写，界面是原生 Android。它不依赖原来的 Python 服务，也不是 WebView 套壳。

没有配置模型时，分句和查词仍然可用，页面会说明译文需要先填写接口。

## 核心功能

- 粘贴文章，或载入示例
- 按句显示原文、译文和结构说明
- 点词查询本地词库，大约一万二千条
- 生词本可加入、移出，数据留在设备上
- 在设置里填写接口地址、API 密钥和模型名
- 支持本机或局域网里的 Ollama
- 一次最多大约 10000 个字符、60 句
- 模型必须按句子 id 返回 JSON；数量对不上会再请求一次，仍然对不上就放弃这次译文

## 架构

```text
Android Compose 界面
        │ JNI / JSON
Rust 核心 close-reading
        ├── 分句、词形还原、本地词库
        ├── 生词本读写
        └── OpenAI 兼容模型调用
```

- `rust/close-reading`：分句、词形、词典、模型、生词本和 JNI
- `android/`：Jetpack Compose 界面、加密设置和系统权限
- `data/`：本地词库、不规则变化和例句
- `prompts/`：精读提示词

文章、模型输出和词典文字都按普通文本显示，不当成 HTML。

## 环境要求

- Rust 1.88 或更新版本，并安装 Android 目标
- JDK 17 或更新版本
- Android SDK 34、Build-Tools 34、NDK 26
- `cargo-ndk`

`Cargo.toml` 里标注了 `rust-version = "1.88"`，与当前 `Cargo.lock` 一致。

## 本地测试

```bash
cd rust/close-reading
cargo test --locked
```

测试覆盖分句、词形还原、词典查询、明文 HTTP 限制，以及生词本的损坏备份和原子写入。

## 构建调试包

```bash
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
cargo install cargo-ndk --locked
export ANDROID_HOME="$HOME/android-sdk"
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/26.1.10909125"
./scripts/build-apk.sh debug
```

调试包路径：

```text
android/app/build/outputs/apk/debug/app-debug.apk
```

## 构建正式包

未配置签名时，会生成未签名 release 包：

```bash
./scripts/build-apk.sh release
```

路径：

```text
android/app/build/outputs/apk/release/app-release-unsigned.apk
```

正式签名通过环境变量提供，不要把 keystore 或密码写进仓库：

```bash
export KEYSTORE_PATH=/path/to/release.keystore
export KEYSTORE_PASSWORD=...
export KEY_ALIAS=...
export KEY_PASSWORD=...
./scripts/build-apk.sh release
```

签名成功后路径是 `android/app/build/outputs/apk/release/app-release.apk`。正式包 `debuggable` 为 false。

GitHub Actions 发布时，把 keystore 用 Base64 存进仓库 Secret `KEYSTORE_BASE64`，并同时配置 `KEYSTORE_PASSWORD`、`KEY_ALIAS`、`KEY_PASSWORD`。不要把 keystore 或密码提交进仓库。标签名包含 `beta` 时，发布会标记为预发布。

## 配置模型

打开「设置」，填写：

```text
接口地址  https://api.openai.com/v1
API 密钥  你的密钥
模型名    gpt-4o-mini
```

公网接口必须使用 `https://`。

改用本机或局域网 Ollama 时，例如：

```text
接口地址  http://127.0.0.1:11434/v1
API 密钥  ollama
模型名    qwen2.5:7b
```

明文 HTTP 只允许本机或局域网地址。手机上的 `127.0.0.1` 是手机自己。如果 Ollama 跑在电脑上，把地址改成电脑的局域网 IP，例如 `http://192.168.1.8:11434/v1`。Android 模拟器访问电脑时，常用 `http://10.0.2.2:11434/v1`。

不要把密钥发到公网 HTTP。局域网 HTTP 本身不加密，只适合你信任的本地网络。

本地演练开关打开后，不调用模型，只返回带「演练」字样的占位译文。

## 安全与隐私

- API 密钥用 Android Keystore 加密保存，不会写进安装包。
- 文章只发给你配置的模型。词库、生词本和设置留在这台设备上。
- 应用关闭备份，并排除云备份与设备间迁移。
- 更完整的说明见 [SECURITY.md](SECURITY.md)。

## 开源协议

本项目采用 [MIT License](LICENSE)。Copyright (c) 2026 Zheng Haotian（郑皓天）。

本地词库来自 [ECDICT](https://github.com/skywind3000/ECDICT)（MIT）的筛选整理，说明见 `data/THIRD_PARTY_NOTICES.txt`。程序、界面、示例文章和手工修订的词条由郑皓天编写。

## 目录

```text
rust/close-reading/     Rust 核心与测试
android/                原生 Android 工程
data/                   本地词库
prompts/                精读提示词
sample/article.txt      示例文章
scripts/build-apk.sh    编译 native 库并打包
```
