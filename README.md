# 英文精读

作者：郑皓天（Zheng Haotian）

当前正式版：`v1.0.2`。项目已支持多个平台。

这是本地英文精读工具。把英语文章贴进去，按句看到中文译文和一句结构说明。点句子里的单词，可以查看音标、词性和中文义项，并收进生词本。

核心逻辑用 Rust 编写。移动端目前覆盖原生 Compose 客户端（APK）、HarmonyOS NEXT 原生 ArkTS / ArkUI 客户端（HAP）和 iOS 原生 SwiftUI 客户端（IPA）。各端共用同一套分句、词形还原、本地词库、生词本和模型调用。界面采用暖纸色书院风格，适合长时间逐句阅读。

没有配置模型时，分句和查词仍然可用，页面会说明译文需要先填写接口。

## 安装包下载（按平台分类）

| 平台 | 当前版本 | 签名与状态 | 直接下载 | 发布页 |
| --- | --- | --- | --- | --- |
| **APK（Compose 客户端）** | `v1.0.2` | 正式版，已签名，可直接安装 | [`english-close-reading-1.0.2.apk`](https://github.com/24strokestudent/english-close-reading/releases/download/v1.0.2/english-close-reading-1.0.2.apk) | [v1.0.2](https://github.com/24strokestudent/english-close-reading/releases/tag/v1.0.2) |
| **APK（Compose 客户端，Beta）** | `v1.0.3-beta.5` | 预发布，已签名，含应用内「账户」与兑换码充值 | [`english-close-reading-release.apk`](https://github.com/24strokestudent/english-close-reading/releases/download/v1.0.3-beta.5/english-close-reading-release.apk) | [v1.0.3-beta.5](https://github.com/24strokestudent/english-close-reading/releases/tag/v1.0.3-beta.5) |
| **HarmonyOS NEXT（HAP）** | `harmony-v1.0.2-beta.1` | 预发布，未签名 Release 包，需在 DevEco Studio 重签 | [`english-close-reading-harmony-1.0.2-unsigned.hap`](https://github.com/24strokestudent/english-close-reading/releases/download/harmony-v1.0.2-beta.1/english-close-reading-harmony-1.0.2-unsigned.hap) | [harmony-v1.0.2-beta.1](https://github.com/24strokestudent/english-close-reading/releases/tag/harmony-v1.0.2-beta.1) |
| **iOS（IPA）** | `ios-v1.0.2-beta.1` | 预发布，未签名 Release 包，需 AltStore / SideStore / Sideloadly 自签 | [`english-close-reading-ios-1.0.2-unsigned.ipa`](https://github.com/24strokestudent/english-close-reading/releases/download/ios-v1.0.2-beta.1/english-close-reading-ios-1.0.2-unsigned.ipa) | [ios-v1.0.2-beta.1](https://github.com/24strokestudent/english-close-reading/releases/tag/ios-v1.0.2-beta.1) |

各发布页均附带对应的 SHA-256 校验文件。

## 核心功能

- 粘贴文章，或载入示例
- 精读成功后折叠输入栏，进入阅读态；需要时可再编辑文章
- 按句显示原文；译文和结构说明可以各自开关
- 已收入生词本的词带琥珀底线，当前点开的词用松绿高亮
- 点词查询本地词库，大约一万二千条
- 生词本可加入、移出，数据留在设备上
- 在「账户」里用 5 元 / 300 次兑换码开户或续费，查看剩余次数；也可以粘贴已有的 `rd_` 密钥登录
- 高级用户可在设置里改用自己的 OpenAI 兼容接口，或本机 / 局域网里的 Ollama
- 一次最多大约 10000 个字符、60 句
- 模型必须按句子 id 返回 JSON；数量对不上会再请求一次，仍然对不上就放弃这次译文

## 架构

```text
Compose 界面                    HarmonyOS NEXT ArkUI 界面
        │ JNI / JSON                    │ NAPI / JSON
        └──────────────┬────────────────┘
                       │
              Rust 核心 close-reading
                       ├── 分句、词形还原、本地词库
                       ├── 生词本读写
                       └── OpenAI 兼容模型调用
```

- `rust/close-reading`：分句、词形、词典、模型、生词本。Compose 客户端走 JNI，鸿蒙走单独的 C ABI，再由 NAPI 转给 ArkTS。
- `android/`：Jetpack Compose 界面、加密设置和系统权限
- `harmony/`：HarmonyOS NEXT Stage 工程、ArkUI 界面、Asset Store 密钥存储和 NAPI 桥
- `data/`：本地词库、不规则变化和例句
- `prompts/`：精读提示词

文章、模型输出和词典文字都按普通文本显示，不当成 HTML。

## 环境要求

Compose 客户端：

- Rust 1.88 或更新版本，并安装对应的移动端编译目标
- JDK 17 或更新版本
- SDK 34、Build-Tools 34、NDK 26
- `cargo-ndk`

HarmonyOS NEXT：

- Rust 1.88 或更新版本，并安装 `aarch64-unknown-linux-ohos`
- HarmonyOS SDK，或至少能编 ArkTS 的 OpenHarmony SDK
- HarmonyOS / OpenHarmony 命令行工具里的 `hvigorw` 和 `ohpm`
- 本机已安装的 OpenHarmony native SDK，用来交叉编译 Rust 静态库

`Cargo.toml` 里标注了 `rust-version = "1.88"`，与当前 `Cargo.lock` 一致。

## 本地测试

```bash
cd rust/close-reading
cargo test --locked
```

测试覆盖分句、词形还原、词典查询、明文 HTTP 限制，以及生词本的损坏备份和原子写入。

## 构建 Compose 客户端调试包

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

## 构建 Compose 客户端正式包

未配置签名时，会生成未签名 release 包：

```bash
./scripts/build-apk.sh release
```

路径：

```text
android/app/build/outputs/apk/release/app-release-unsigned.apk
```

本地正式签名通过环境变量提供，不要把 keystore 或密码写进仓库：

```bash
export KEYSTORE_PATH=/path/to/release.keystore
export KEYSTORE_PASSWORD=...
export KEY_ALIAS=...
export KEY_PASSWORD=...
./scripts/build-apk.sh release
```

签名成功后路径是 `android/app/build/outputs/apk/release/app-release.apk`。正式包 `debuggable` 为 false，版本为 `1.0.3-beta.7`（`versionCode` 9）。

GitHub Actions 发布时读取这些 Secrets：`KEYSTORE_BASE64`、`KEYSTORE_PASSWORD`、`KEY_ALIAS`、`KEY_PASSWORD`。工作流会把 `KEYSTORE_BASE64` 解码成临时 keystore 再签名。标签名含 `beta` 时，Release 会标成预发布。

## 构建 HarmonyOS NEXT 包

```bash
rustup target add aarch64-unknown-linux-ohos
export OHOS_NATIVE_HOME=/path/to/openharmony/native
export DEVECO_SDK_HOME=/path/to/harmonyos-sdk
export COMMANDLINE_TOOL_DIR=/path/to/command-line-tools
./scripts/build-hap.sh debug
```

脚本会先把 Rust 核心编成 `arm64-v8a` 静态库，再调用 hvigor 打包。HAP 出现在 `harmony/entry/build/` 下。签名材料不要提交进仓库。没有 HarmonyOS SDK、命令行工具或签名配置时，这一步会停在对应检查，并给出原因。

鸿蒙应用的数据写在应用自己的 `filesDir`。API 密钥写入 Asset Store，不写进 preferences，也不写进安装包。

## 配置模型

日常使用打开「账户」，在应用内注册、兑换充值卡或续费。每张 5 元充值卡含 300 次。开户成功后，应用会保存 `rd_` 密钥，并使用内置接口：

```text
接口地址  https://reading.24strokestudent.tech/reading/v1
模型名    qwen3.7-flash
```

高级用户仍可在「设置」里打开「使用自己的接口」，填写：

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

明文 HTTP 只允许本机或局域网地址。手机或鸿蒙设备上的 `127.0.0.1` 是设备自己。如果 Ollama 跑在电脑上，把地址改成电脑的局域网 IP，例如 `http://192.168.1.8:11434/v1`。Compose 客户端的模拟器访问电脑时，常用 `http://10.0.2.2:11434/v1`。

不要把密钥发到公网 HTTP。局域网 HTTP 本身不加密，只适合你信任的本地网络。

本地演练开关打开后，不调用模型，只返回带「演练」字样的占位译文。

## 安全与隐私

- Compose 客户端的 API 密钥用系统 Keystore 加密保存。HarmonyOS NEXT 的 API 密钥用 Asset Store 保存。各端都不会把密钥写进安装包。
- 文章只发给你配置的模型。词库、生词本和设置留在这台设备上。
- Compose 客户端关闭备份，并排除云备份与设备间迁移。
- 更完整的说明见 [SECURITY.md](SECURITY.md)。

## 开源协议

本项目采用 [MIT License](LICENSE)。Copyright (c) 2026 Zheng Haotian（郑皓天）。

本地词库来自 [ECDICT](https://github.com/skywind3000/ECDICT)（MIT）的筛选整理，说明见 `data/THIRD_PARTY_NOTICES.txt`。程序、界面、示例文章和手工修订的词条由郑皓天编写。

## 目录

```text
rust/close-reading/     Rust 核心与测试
android/                原生 Compose 客户端工程
harmony/                原生 HarmonyOS NEXT 工程
data/                   本地词库
prompts/                精读提示词
sample/article.txt      示例文章
scripts/build-apk.sh    编译 Compose 客户端的 native 库并打包
scripts/build-hap.sh    编译鸿蒙 Rust 静态库并尝试打包 HAP
```
