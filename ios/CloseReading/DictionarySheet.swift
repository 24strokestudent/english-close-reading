import SwiftUI

struct DictionarySheet: View {
    var token: String
    var data: LookupResult
    var saved: Bool
    var onToggle: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text(token)
                        .font(.system(size: 32, weight: .medium, design: .serif))
                    if !data.lemma.isEmpty && !WordMatch.sameWord(token, data.lemma) {
                        Text("原形 \(data.lemma)")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.onSurfaceVariant)
                    }
                    if !data.ok {
                        Text(data.message.isEmpty ? "这个词暂时查不到。" : data.message)
                            .foregroundStyle(Palette.onSurfaceVariant)
                    } else if data.message == "正在查询…" && data.ipa.isEmpty && data.senses.isEmpty {
                        Text("正在查询…")
                            .foregroundStyle(Palette.onSurfaceVariant)
                    } else {
                        HStack {
                            if !data.ipa.isEmpty {
                                Text(data.ipa)
                                    .font(.system(size: 17, design: .serif))
                            }
                            if !data.pos.isEmpty {
                                Text(data.pos)
                                    .font(.system(size: 12, weight: .medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Palette.primaryContainer)
                                    .foregroundStyle(Palette.onPrimaryContainer)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                        ForEach(Array(data.senses.enumerated()), id: \.offset) { index, sense in
                            Text("\(index + 1). \(sense)")
                                .font(.system(size: 16))
                        }
                        if !data.example.isEmpty || !data.exampleZh.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("例句")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Palette.onSurfaceVariant)
                                if !data.example.isEmpty {
                                    Text(data.example)
                                        .font(.system(size: 16, design: .serif))
                                }
                                if !data.exampleZh.isEmpty {
                                    Text(data.exampleZh)
                                        .font(.system(size: 14))
                                        .foregroundStyle(Palette.onSurfaceVariant)
                                }
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Palette.surfaceContainer)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        if !data.message.isEmpty {
                            Text(data.message)
                                .foregroundStyle(Palette.onSurfaceVariant)
                        }
                        if data.source == "local" || data.source == "online" {
                            Text(data.source == "online" ? "来源：在线词典" : "来源：本地词库")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.inkFaint)
                        }
                        if !data.found || data.lemma.isEmpty {
                            Button("未收录，不能加入") {}
                                .buttonStyle(PrimaryButtonStyle())
                                .disabled(true)
                        } else if saved {
                            Button("移出生词本", action: onToggle)
                                .buttonStyle(TonalButtonStyle())
                        } else {
                            Button("加入生词本", action: onToggle)
                                .buttonStyle(PrimaryButtonStyle())
                        }
                    }
                }
                .padding(20)
            }
            .background(Palette.card)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

struct BannerView: View {
    var text: String
    var info: Bool
    var mock: Bool
    var showSettings: Bool
    var settingsLabel: String = "去设置"
    var onSettings: () -> Void

    var body: some View {
        HStack {
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(foreground)
            Spacer()
            if showSettings {
                Button(settingsLabel, action: onSettings)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(foreground)
            }
        }
        .padding(12)
        .background(background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var background: Color {
        if !info { return Palette.errorContainer }
        if mock { return Palette.mockContainer }
        return Palette.primaryContainer
    }

    private var foreground: Color {
        if !info { return Palette.onErrorContainer }
        if mock { return Palette.onMockContainer }
        return Palette.onPrimaryContainer
    }
}

struct StatusPill: View {
    var status: String

    var body: some View {
        Text(label)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .lineLimit(1)
    }

    private var label: String {
        if status.hasPrefix("模型已配置：") {
            return "已配置 · \(status.dropFirst("模型已配置：".count))"
        }
        return status
    }

    private var background: Color {
        if status.hasPrefix("模型已配置：") { return Palette.primaryContainer }
        if status == "本地演练模式" { return Palette.mockContainer }
        if status == "模型未配置" { return Palette.errorContainer }
        return Palette.surfaceContainer
    }

    private var foreground: Color {
        if status.hasPrefix("模型已配置：") { return Palette.onPrimaryContainer }
        if status == "本地演练模式" { return Palette.onMockContainer }
        if status == "模型未配置" { return Palette.onErrorContainer }
        return Palette.onSurfaceVariant
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: configuration.label is EmptyView ? nil : nil)
            .background(Palette.primary.opacity(configuration.isPressed ? 0.85 : 1))
            .foregroundStyle(Palette.onPrimary)
            .clipShape(Capsule())
    }
}

struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .overlay(Capsule().stroke(Palette.primary, lineWidth: 1))
            .foregroundStyle(Palette.primary)
    }
}

struct FullWidthPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(Palette.primary.opacity(configuration.isPressed ? 0.85 : 1))
            .foregroundStyle(Palette.onPrimary)
            .clipShape(Capsule())
    }
}

struct TonalButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(Palette.primaryContainer)
            .foregroundStyle(Palette.onPrimaryContainer)
            .clipShape(Capsule())
    }
}
