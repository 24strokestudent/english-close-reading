import SwiftUI
import UIKit

struct SettingsScreen: View {
    var settings: AppSettings
    var status: String
    var onSave: (AppSettings) -> Bool
    var saveError: String
    var onOpenAccount: () -> Void

    @State private var baseUrl = ""
    @State private var apiKey = ""
    @State private var model = ""
    @State private var timeout = "90"
    @State private var mock = false
    @State private var online = false
    @State private var customMode = false
    @State private var keyVisible = false
    @State private var saved = false
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case url, key, model, timeout
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("账户与充值")
                        .font(.system(size: 16, weight: .medium))
                    Text(settings.usingRelay
                         ? (settings.relayUsername.isEmpty ? "当前使用内置账户。还没有登录时，请先兑换充值卡。" : "当前使用内置账户：\(settings.relayUsername)")
                         : "当前使用自定义 API。日常使用可以改回内置账户。")
                        .font(.system(size: 14))
                        .foregroundStyle(Palette.onSurfaceVariant)
                    Button("打开账户与充值", action: onOpenAccount)
                        .buttonStyle(FullWidthPrimaryButtonStyle())
                }
                .padding(16)
                .background(Palette.card)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.divider, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 10) {
                    Text("高级：自定义 API")
                        .font(.system(size: 16, weight: .medium))
                    Toggle(isOn: $customMode) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("使用自己的接口")
                            Text("打开后使用下面的地址、密钥和模型名。关掉则回到内置账户。")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.onSurfaceVariant)
                        }
                    }
                    field("接口地址", text: $baseUrl, placeholder: "https://api.openai.com/v1", field: .url)
                    HStack {
                        Group {
                            if keyVisible {
                                TextField("API 密钥", text: $apiKey)
                            } else {
                                SecureField("API 密钥", text: $apiKey)
                            }
                        }
                        .focused($focusedField, equals: .key)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        Button(keyVisible ? "隐藏" : "显示") { keyVisible.toggle() }
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.primary)
                    }
                    .padding(10)
                    .background(Palette.background)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.outline, lineWidth: 1))
                    field("模型名", text: $model, placeholder: "gpt-4o-mini", field: .model)
                    field("等待秒数", text: $timeout, placeholder: "90", field: .timeout, keyboard: .numberPad)
                    Text("模型使用 OpenAI 兼容接口。密钥保存在这台设备的钥匙串里，不会写进安装包。")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.onSurfaceVariant)
                }
                .padding(16)
                .background(Palette.card)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.divider, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 12) {
                    Text("本地与词典选项")
                        .font(.system(size: 16, weight: .medium))
                    Toggle(isOn: $mock) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("本地演练（不调用模型）")
                            Text("打开后不请求模型，只显示带「演练」字样的占位译文。")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.onSurfaceVariant)
                        }
                    }
                    Toggle(isOn: $online) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("本地没有的词再查在线词典")
                            Text("本地词库没有的词，再向在线词典查询。")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.onSurfaceVariant)
                        }
                    }
                }
                .padding(16)
                .background(Palette.card)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.divider, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                Button("保存设置") {
                    focusedField = nil
                    var next = AppSettings()
                    next.aiBaseUrl = baseUrl
                    next.aiApiKey = apiKey
                    next.aiModel = model
                    next.aiTimeout = Double(timeout) ?? 90
                    next.aiMock = mock
                    next.dictOnlineEnabled = online
                    next.apiMode = customMode ? RelayDefaults.modeCustom : RelayDefaults.modeRelay
                    next.relayUsername = settings.relayUsername
                    next.relayToken = settings.relayToken
                    saved = onSave(next)
                }
                .buttonStyle(FullWidthPrimaryButtonStyle())

                if saved {
                    Text("设置已保存。")
                        .font(.system(size: 14))
                        .foregroundStyle(Palette.primary)
                } else if !saveError.isEmpty {
                    Text(saveError)
                        .font(.system(size: 14))
                        .foregroundStyle(Palette.onErrorContainer)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Palette.errorContainer)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                Text("公网接口请用 https://。明文 HTTP 只允许本机或局域网，例如 http://127.0.0.1:11434/v1 或 http://192.168.1.8:11434/v1，密钥可填 ollama。设备上的 127.0.0.1 是设备自己。不要把密钥发到公网 HTTP。")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.onSurfaceVariant)
                Text("没有配置模型时，分句和查词仍然可用。开始精读时会说明需要先填写接口。")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.inkFaint)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.background)
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                StatusPill(status: status)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完成") { focusedField = nil }
            }
        }
        .toolbarBackground(Palette.background, for: .navigationBar)
        .onAppear { sync() }
        .onChange(of: settings) { _ in sync() }
    }

    private func field(_ title: String, text: Binding<String>, placeholder: String, field: Field, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Palette.onSurfaceVariant)
            TextField(placeholder, text: text)
                .focused($focusedField, equals: field)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(10)
                .background(Palette.background)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.outline, lineWidth: 1))
        }
    }

    private func sync() {
        baseUrl = settings.aiBaseUrl
        apiKey = settings.aiApiKey
        model = settings.aiModel
        timeout = String(Int(settings.aiTimeout))
        mock = settings.aiMock
        online = settings.dictOnlineEnabled
        customMode = !settings.usingRelay
    }
}
