# 贡献指南

感谢你改进英文精读。Android 版和 HarmonyOS NEXT 版共用 Rust 核心。

## 开发环境

Android：

- Rust 1.88 或更新版本
- JDK 17 或更新版本
- Android SDK 34、Build-Tools 34、NDK 26
- `cargo-ndk`

```bash
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
cargo install cargo-ndk --locked
```

HarmonyOS NEXT：

- Rust 目标 `aarch64-unknown-linux-ohos`
- HarmonyOS SDK 或 OpenHarmony SDK
- 命令行工具中的 `hvigorw` 与 `ohpm`

## 测试

Rust 核心测试：

```bash
cd rust/close-reading
cargo test --locked
```

Android 工程检查：

```bash
./scripts/build-apk.sh debug
```

HarmonyOS NEXT 工程检查：

```bash
./scripts/build-hap.sh debug
```

改界面后，请在对应设备或模拟器上确认：开始精读会收起键盘，三个页面底部内容不被导航栏挡住，点 `liked` 时义项是「喜欢 / 像 / 如同」一类常见意思。

## 代码约定

- 核心逻辑放在 `rust/close-reading`。Android 界面放在 `android/`，鸿蒙界面放在 `harmony/`。
- Android 继续使用 JNI。鸿蒙使用 `ohos_ffi` 的 C ABI 和 NAPI，不要把 JNI 符号直接暴露给 ArkTS。
- 文章、模型输出和词典文字按普通文本处理。
- 不要把 API 密钥、keystore、鸿蒙签名材料或 `local.properties` 提交进仓库。
- 词库修订优先写在 `data/overrides.json`，并补上测试。
- 用户能看见的说明用中文，和现有界面保持一致。

## Pull Request

1. 从最新主分支拉出分支。
2. 说明改了什么、为什么改，以及怎么验证。
3. 确保 `cargo test --locked` 通过。
4. 如果改了 Android 构建，确认 debug 包能编出来。
5. 如果改了鸿蒙构建，说明 HAP 是否编出，以及停在哪一步。
6. 不要在 PR 里附带密钥或签名文件。
