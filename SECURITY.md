# 安全说明

## 支持的版本

| 版本 | 支持 |
| --- | --- |
| 1.0.x | 是 |
| 0.1.x | 是 |

## 安全设计

- **API 密钥**：只由用户在设置里填写，或由账户兑换接口返回。Compose 客户端用系统 Keystore 中的 AES-GCM 密钥加密后保存自定义 API 密钥和内置账户的 `rd_` 密钥，不再把密钥明文写入 SharedPreferences。从旧版本升级时，会读取一次明文并改写成密文。HarmonyOS NEXT 把两类密钥写入 Asset Store，不写入 preferences；如果发现旧的明文项，会删掉。iOS 把两类密钥写入钥匙串。
- **安装包**：源码和 APK 都不包含真实密钥。正式签名材料只通过 `KEYSTORE_PATH`、`KEYSTORE_PASSWORD`、`KEY_ALIAS`、`KEY_PASSWORD` 提供，不要把 keystore 提交进仓库。
- **明文 HTTP**：公网接口必须使用 `https://`。`http://` 只允许本机或局域网地址，例如 `localhost`、`127.0.0.1`、`10.0.2.2`、`192.168.0.0/16`、`10.0.0.0/8`、`172.16.0.0/12`。Rust 校验和设置页都会拒绝把 Bearer 密钥发到公网明文连接。
- **Compose 客户端网络配置**：系统的 network security config 无法按私有网段放行明文，因此应用层负责拦截公网 HTTP。局域网 HTTP 仍然是明文，只适合你信任的本地网络。
- **本地隐私**：文章只发给你当前选用的模型接口，内置账户走应用内置的精读转发服务，自定义 API 走你填写的地址。词库、生词本和设置留在这台设备上。Compose 客户端使用 `android:allowBackup="false"`，并且 `dataExtractionRules` 排除云备份和设备间迁移。HarmonyOS NEXT 把生词本写在应用自己的 `filesDir`。
- **不可信文本**：文章、模型输出和词典文字都按普通文本显示，不当成 HTML 或代码执行。
- **生词本**：`vocab.json` 损坏时会备份为 `vocab.json.corrupt`，不会在下一次写入时悄悄覆盖坏文件。保存时先写临时文件并刷盘，再替换正式文件。

## 配置时请注意

- 手机上的 `127.0.0.1` 是手机自己。Ollama 如果跑在电脑上，请填写电脑的局域网地址。
- 模拟器访问电脑上的 Ollama 时，常用 `http://10.0.2.2:11434/v1`。
- 不要把接口地址写成带用户名或密码的 URL。

## 报告漏洞

请通过仓库的 Security Advisory 或私下联系维护者郑皓天报告安全问题。报告时请说明版本、复现步骤和影响，不要在公开 issue 里粘贴真实 API 密钥。
