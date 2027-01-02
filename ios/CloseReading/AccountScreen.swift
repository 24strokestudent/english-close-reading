import SwiftUI
import UIKit

struct AccountScreen: View {
    var settings: AppSettings
    var status: String
    var balance: RelayBalance?
    var onSettings: (AppSettings) -> Void
    var onBalance: (RelayBalance?) -> Void
    var onBanner: (Bool, String) -> Void

    @State private var tab = 0
    @State private var username = ""
    @State private var code = ""
    @State private var token = ""
    @State private var busy = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                statusCard
                redeemCard
                Text("也可以打开网页兑换：\(RelayDefaults.redeemPage)。密钥只保存在这台设备上。")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.onSurfaceVariant)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(Palette.background)
        .navigationTitle("账户与充值")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                StatusPill(status: status)
            }
        }
        .toolbarBackground(Palette.background, for: .navigationBar)
        .onAppear {
            username = settings.relayUsername
            tab = settings.relayToken.isEmpty ? 0 : 1
            refreshBalance()
        }
        .onChange(of: settings.relayToken) { _ in
            refreshBalance()
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("当前方式")
                .font(.system(size: 16, weight: .medium))
            Text(settings.usingRelay ? "内置账户：用兑换码开户或续费后即可精读。" : "自定义 API：正在使用你在设置里填写的接口。")
                .font(.system(size: 14))
                .foregroundStyle(Palette.onSurfaceVariant)
            if settings.usingRelay && !settings.relayToken.isEmpty {
                Text("用户名  \(settings.relayUsername.isEmpty ? (balance?.username ?? "已登录") : settings.relayUsername)")
                Text("剩余次数  \(balance.map { String($0.remainingCredits) } ?? "—")")
                Text("已用 \(balance.map { String($0.usedCredits) } ?? "—") · 合计 \(balance.map { String($0.totalCredits) } ?? "—")")
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.onSurfaceVariant)
                HStack {
                    Button(busy ? "正在刷新…" : "刷新余额") { refreshBalance() }
                        .disabled(busy)
                    Button("复制密钥") {
                        UIPasteboard.general.string = settings.relayToken
                        onBanner(true, "密钥已复制。换设备时可以在「已有密钥」里粘贴登录。")
                    }
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Palette.primary)
            } else if settings.usingRelay {
                Text("还没有登录。新用户可以开户并兑换，每张 5 元充值卡含 300 次。")
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.onSurfaceVariant)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.divider, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var redeemCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("兑换充值卡")
                .font(.system(size: 16, weight: .medium))
            Text("充值卡 5 元，含 300 次精读。兑换码形如 RDM-XXXX-XXXX-XXXX。")
                .font(.system(size: 12))
                .foregroundStyle(Palette.onSurfaceVariant)
            Picker("方式", selection: $tab) {
                Text("新用户开户").tag(0)
                Text("老用户续费").tag(1)
                Text("已有密钥").tag(2)
            }
            .pickerStyle(.segmented)
            if tab != 2 {
                field("用户名", text: $username, placeholder: "2 到 32 个字，可用中文")
                field("兑换码", text: $code, placeholder: "RDM-XXXX-XXXX-XXXX")
                Button(busy ? "正在提交…" : (tab == 0 ? "开户并兑换" : "续费充值")) {
                    submitRedeem()
                }
                .buttonStyle(FullWidthPrimaryButtonStyle())
                .disabled(busy)
            } else {
                SecureField("rd_ 密钥", text: $token)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(10)
                    .background(Palette.background)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.outline, lineWidth: 1))
                Button(busy ? "正在验证…" : "验证并登录") {
                    loginWithToken()
                }
                .buttonStyle(FullWidthPrimaryButtonStyle())
                .disabled(busy)
            }
        }
        .padding(16)
        .background(Palette.card)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.divider, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func field(_ title: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Palette.onSurfaceVariant)
            TextField(placeholder, text: text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(10)
                .background(Palette.background)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.outline, lineWidth: 1))
        }
    }

    private func refreshBalance() {
        let tokenValue = settings.relayToken
        guard !tokenValue.isEmpty else {
            onBalance(nil)
            return
        }
        busy = true
        Task.detached(priority: .userInitiated) {
            let parsed = JSONCodec.relayBalance(NativeCore.relayBalance(token: tokenValue, baseUrl: RelayDefaults.baseUrl))
            await MainActor.run {
                busy = false
                if parsed.ok {
                    onBalance(parsed)
                    if !parsed.username.isEmpty && parsed.username != settings.relayUsername {
                        var next = settings
                        next.relayUsername = parsed.username
                        next.apiMode = RelayDefaults.modeRelay
                        onSettings(next)
                    }
                } else {
                    onBanner(false, parsed.message.isEmpty ? "余额没有刷新。请稍后重试。" : parsed.message)
                }
            }
        }
    }

    private func submitRedeem() {
        let mode = tab == 0 ? "register" : "topup"
        busy = true
        let payload: [String: Any] = [
            "mode": mode,
            "username": username.trimmingCharacters(in: .whitespacesAndNewlines),
            "code": code.trimmingCharacters(in: .whitespacesAndNewlines),
            "base_url": RelayDefaults.baseUrl
        ]
        let raw = (try? JSONSerialization.data(withJSONObject: payload)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        Task.detached(priority: .userInitiated) {
            let parsed = JSONCodec.relayRedeem(NativeCore.relayRedeem(payloadJSON: raw))
            await MainActor.run {
                busy = false
                if !parsed.ok {
                    onBanner(false, parsed.message.isEmpty ? "兑换没有完成。请检查用户名和兑换码。" : parsed.message)
                    return
                }
                code = ""
                var next = settings
                next.apiMode = RelayDefaults.modeRelay
                next.relayUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
                if mode == "register" {
                    next.relayToken = parsed.token
                    onBanner(true, (parsed.message.isEmpty ? "开户成功。可以马上开始精读。" : parsed.message) + " 请复制保存 rd_ 密钥。")
                } else {
                    onBanner(true, parsed.message.isEmpty ? "充值成功。剩余 \(parsed.remainingCredits) 次。" : parsed.message)
                }
                onSettings(next)
                onBalance(RelayBalance(ok: true, username: next.relayUsername, remainingCredits: parsed.remainingCredits, usedCredits: balance?.usedCredits ?? 0, totalCredits: max(balance?.totalCredits ?? 0, parsed.remainingCredits), enabled: true, message: ""))
            }
        }
    }

    private func loginWithToken() {
        let value = token.trimmingCharacters(in: .whitespacesAndNewlines)
        busy = true
        Task.detached(priority: .userInitiated) {
            let parsed = JSONCodec.relayBalance(NativeCore.relayBalance(token: value, baseUrl: RelayDefaults.baseUrl))
            await MainActor.run {
                busy = false
                if !parsed.ok {
                    onBanner(false, parsed.message.isEmpty ? "密钥没有通过验证。请检查是否复制完整。" : parsed.message)
                    return
                }
                var next = settings
                next.apiMode = RelayDefaults.modeRelay
                next.relayUsername = parsed.username
                next.relayToken = value
                token = ""
                onSettings(next)
                onBalance(parsed)
                onBanner(true, "已登录 \(parsed.username)。可以马上开始精读。")
            }
        }
    }
}
