import SwiftUI
import UIKit

struct ContentView: View {
    @State private var tab = 0
    @State private var article = ""
    @State private var editing = true
    @State private var busy = false
    @State private var result = CloseReadResult.empty
    @State private var hasResult = false
    @State private var bannerText = ""
    @State private var bannerInfo = true
    @State private var status = "正在读取本机词库…"
    @State private var vocab: [VocabEntry] = []
    @State private var vocabWarning = ""
    @State private var showTranslation = true
    @State private var showNote = true
    @State private var lookupToken = ""
    @State private var lookup: LookupResult?
    @State private var settings = AppSettings()
    @State private var confirmClear = false
    @State private var settingsError = ""
    @FocusState private var articleFocused: Bool

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                ReadScreen(
                    article: $article,
                    editing: $editing,
                    busy: busy,
                    result: result,
                    hasResult: hasResult,
                    bannerText: bannerText,
                    bannerInfo: bannerInfo,
                    status: status,
                    vocab: vocab,
                    showTranslation: $showTranslation,
                    showNote: $showNote,
                    articleFocused: $articleFocused,
                    onSample: loadSample,
                    onClear: clearArticle,
                    onRead: startRead,
                    onWord: openWord,
                    onOpenSettings: { tab = 2 },
                    activeWord: lookup == nil ? "" : lookupToken
                )
            }
            .tabItem { Label("精读", systemImage: "book") }
            .tag(0)

            NavigationStack {
                VocabScreen(
                    vocab: vocab,
                    warning: vocabWarning,
                    onRemove: removeWord,
                    onGoRead: { tab = 0 },
                    onClear: { confirmClear = true }
                )
            }
            .tabItem { Label("生词本", systemImage: "text.book.closed") }
            .badge(vocab.isEmpty ? 0 : vocab.count)
            .tag(1)

            NavigationStack {
                SettingsScreen(
                    settings: settings,
                    status: status,
                    onSave: saveSettings,
                    saveError: settingsError
                )
            }
            .tabItem { Label("设置", systemImage: "gearshape") }
            .tag(2)
        }
        .background(Palette.background.ignoresSafeArea())
        .toolbarBackground(Palette.background, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .task { await boot() }
        .sheet(isPresented: Binding(
            get: { lookup != nil },
            set: { if !$0 { lookup = nil } }
        )) {
            if let lookup {
                DictionarySheet(
                    token: lookupToken,
                    data: lookup,
                    saved: vocab.contains(where: { $0.lemma == lookup.lemma }),
                    onToggle: toggleVocab
                )
                .presentationDetents([.medium, .large])
            }
        }
        .alert("清空生词本", isPresented: $confirmClear) {
            Button("取消", role: .cancel) {}
            Button("清空", role: .destructive) {
                Task { await clearNotebook() }
            }
        } message: {
            Text("确定清空生词本？这些词只存在这台设备里。")
        }
    }

    private func boot() async {
        settings = SettingsStore.load()
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        let dataDir = documents?.path ?? NSTemporaryDirectory()
        _ = NativeCore.initialize(dataDir: dataDir)
        await reloadVocab()
        refreshStatus()
    }

    private func refreshStatus() {
        let ready = JSONCodec.readiness(NativeCore.readiness(settingsJSON: settings.jsonString()))
        if ready.aiMock {
            status = "本地演练模式"
        } else if ready.aiReady {
            status = "模型已配置：\(ready.model.isEmpty ? "已填写" : ready.model)"
        } else {
            status = "模型未配置"
        }
    }

    private func reloadVocab() async {
        let load = JSONCodec.vocabState(NativeCore.loadVocab())
        vocab = load.entries
        vocabWarning = load.warning
    }

    private func applyVocabPayload(_ raw: String) async -> Bool {
        if let message = JSONCodec.failureMessage(raw) {
            bannerInfo = false
            bannerText = message
            return false
        }
        await reloadVocab()
        return true
    }

    private func loadSample() {
        article = NativeCore.sampleArticle()
        hasResult = false
        result = .empty
        editing = true
        bannerInfo = true
        bannerText = "已载入示例。点「开始精读」即可。"
    }

    private func clearArticle() {
        article = ""
        hasResult = false
        result = .empty
        editing = true
        bannerText = ""
        lookup = nil
    }

    private func startRead() {
        dismissKeyboard()
        if article.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            bannerInfo = false
            bannerText = "文章是空的。请先粘贴英语文章，或点「载入示例」。"
            return
        }
        busy = true
        bannerText = ""
        let text = article
        let settingsJSON = settings.jsonString()
        Task.detached(priority: .userInitiated) {
            let parsed = JSONCodec.closeRead(NativeCore.closeRead(text: text, settingsJSON: settingsJSON))
            await MainActor.run {
                result = parsed
                hasResult = true
                editing = !parsed.ok
                if !parsed.ok {
                    bannerInfo = false
                    bannerText = parsed.message.isEmpty ? "精读没有完成。请看上面的说明后重试。" : parsed.message
                } else if parsed.mock {
                    bannerInfo = true
                    bannerText = parsed.message.isEmpty ? "当前是本地演练，译文不是模型生成的。" : parsed.message
                }
                busy = false
            }
        }
    }

    private func openWord(_ token: String) {
        lookupToken = token
        lookup = .pending(word: token)
        let settingsJSON = settings.jsonString()
        Task.detached(priority: .userInitiated) {
            let parsed = JSONCodec.lookup(NativeCore.lookup(word: token, settingsJSON: settingsJSON))
            await MainActor.run {
                lookup = parsed
            }
        }
    }

    private func toggleVocab() {
        guard let data = lookup, data.found, !data.lemma.isEmpty else { return }
        Task {
            if vocab.contains(where: { $0.lemma == data.lemma }) {
                _ = await applyVocabPayload(NativeCore.removeVocab(lemma: data.lemma))
            } else {
                let entry = VocabEntry(
                    lemma: data.lemma,
                    surface: lookupToken,
                    ipa: data.ipa,
                    pos: data.pos,
                    senses: data.senses,
                    example: data.example,
                    exampleZh: data.exampleZh
                )
                _ = await applyVocabPayload(NativeCore.addVocab(entryJSON: JSONCodec.vocabJSON(entry)))
            }
        }
    }

    private func removeWord(_ lemma: String) {
        Task { _ = await applyVocabPayload(NativeCore.removeVocab(lemma: lemma)) }
    }

    private func clearNotebook() async {
        _ = await applyVocabPayload(NativeCore.clearVocab())
    }

    private func saveSettings(_ next: AppSettings) -> Bool {
        if let problem = CleartextGuard.problem(for: next.aiBaseUrl) {
            settingsError = problem
            bannerInfo = false
            bannerText = problem
            tab = 2
            return false
        }
        do {
            try SettingsStore.save(next)
            settings = next
            settingsError = ""
            refreshStatus()
            bannerInfo = true
            bannerText = "设置已保存。"
            return true
        } catch {
            settingsError = "设置没有保存。密钥需要写入本机钥匙串。"
            bannerInfo = false
            bannerText = settingsError
            return false
        }
    }

    private func dismissKeyboard() {
        articleFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
