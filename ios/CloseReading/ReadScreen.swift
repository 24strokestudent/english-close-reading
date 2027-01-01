import SwiftUI

struct ReadScreen: View {
    @Binding var article: String
    @Binding var editing: Bool
    var busy: Bool
    var result: CloseReadResult
    var hasResult: Bool
    var bannerText: String
    var bannerInfo: Bool
    var status: String
    var vocab: [VocabEntry]
    @Binding var showTranslation: Bool
    @Binding var showNote: Bool
    var articleFocused: FocusState<Bool>.Binding
    var onSample: () -> Void
    var onClear: () -> Void
    var onRead: () -> Void
    var onWord: (String) -> Void
    var onOpenSettings: () -> Void
    var activeWord: String

    private var readingMode: Bool { hasResult && result.ok && !editing }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !bannerText.isEmpty {
                    BannerView(
                        text: bannerText,
                        info: bannerInfo,
                        mock: result.mock || bannerText.contains("演练"),
                        showSettings: !bannerInfo && (status == "模型未配置" || bannerText.contains("设置")),
                        onSettings: onOpenSettings
                    )
                }
                articleHero
                progressSummary
                if readingMode {
                    EmptyView()
                } else {
                    articleCard
                    howToCard
                }
                if !result.paragraphs.isEmpty {
                    displayChips
                    ForEach(Array(result.paragraphs.enumerated()), id: \.offset) { index, paragraph in
                        Text("第 \(index + 1) 段")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.onSurfaceVariant)
                            .padding(.top, index == 0 ? 0 : 8)
                        ForEach(paragraph.sentences) { sentence in
                            SentenceBlock(
                                sentence: sentence,
                                vocab: vocab,
                                showTranslation: showTranslation,
                                showNote: showNote,
                                activeWord: activeWord,
                                onWord: onWord
                            )
                            if sentence.id != paragraph.sentences.last?.id {
                                Divider().overlay(Palette.divider)
                            }
                        }
                    }
                } else if !readingMode {
                    Text("还没有精读结果。贴上文章，或先载入示例，然后点「开始精读」。")
                        .font(.system(size: 14))
                        .foregroundStyle(Palette.inkFaint)
                }
                if !readingMode {
                    Text("文章只会发给你在设置里填写的模型。词义和生词本留在这台设备上。作者：郑皓天。")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.onSurfaceVariant)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.background)
        .navigationTitle("精读")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                StatusPill(status: status)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完成") { articleFocused.wrappedValue = false }
            }
        }
        .toolbarBackground(Palette.background, for: .navigationBar)
    }

    private var articleHero: some View {
        let preview = article.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return ZStack(alignment: .topTrailing) {
            Circle()
                .fill(Palette.accentYellow.opacity(0.92))
                .frame(width: 72, height: 72)
                .offset(x: 10, y: -10)
            Circle()
                .fill(Color.white.opacity(0.16))
                .frame(width: 54, height: 54)
                .offset(x: -18, y: 78)
            VStack(alignment: .leading, spacing: 6) {
                Text("当前文章")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.86))
                Text(preview.isEmpty ? "贴上英语文章，按句精读" : preview)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.onPrimary)
                    .lineLimit(2)
                    .padding(.trailing, 48)
                Text(result.sentenceCount > 0 ? "共 \(result.sentenceCount) 句 · \(result.paragraphs.count) 段" : "还没有分句结果")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.white.opacity(0.86))
                if readingMode {
                    Button("编辑文章") { editing = true }
                        .font(.system(size: 14, weight: .medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Palette.primaryContainer)
                        .foregroundStyle(Palette.onPrimaryContainer)
                        .clipShape(Capsule())
                        .padding(.top, 6)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .background(
            LinearGradient(colors: [Palette.primaryBright, Palette.primaryDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var progressSummary: some View {
        let ready = status.hasPrefix("模型已配置：") || status == "本地演练模式"
        return VStack(alignment: .leading, spacing: 12) {
            Text("本次进度")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.onSurface)
            HStack(spacing: 8) {
                summaryStat("句子", "\(result.sentenceCount)")
                summaryStat("段落", "\(result.paragraphs.count)")
                summaryStat("生词", "\(vocab.count)")
            }
            HStack(spacing: 8) {
                Circle()
                    .fill(ready ? Palette.noteAccent : Palette.accentYellow)
                    .frame(width: 10, height: 10)
                Text(status)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.onSurfaceVariant)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.divider, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func summaryStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.primary)
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Palette.onSurfaceVariant)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surfaceContainer)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var articleCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("英语文章")
                    .font(.system(size: 16, weight: .medium))
                Spacer()
                Text("段落之间空一行")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.inkFaint)
            }
            ZStack(alignment: .topLeading) {
                if article.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("把英语文章贴在这里。段落之间空一行。")
                        .font(.system(size: 16))
                        .foregroundStyle(Palette.inkFaint)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 16)
                }
                TextEditor(text: $article)
                    .focused(articleFocused)
                    .font(.system(size: 16))
                    .frame(minHeight: 180)
                    .padding(8)
                    .scrollContentBackground(.hidden)
            }
            .background(Palette.background)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.outline, lineWidth: 1))
            HStack(spacing: 8) {
                Button(busy ? "正在精读…" : "开始精读", action: onRead)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(busy)
                Button("载入示例", action: onSample)
                    .buttonStyle(OutlineButtonStyle())
                    .disabled(busy)
                Spacer()
                Button("清空", action: onClear)
                    .foregroundStyle(Palette.primary)
                    .disabled(busy)
            }
            if hasResult && result.ok && editing {
                Button("返回阅读") { editing = false }
                    .foregroundStyle(Palette.primary)
                    .disabled(busy)
            }
        }
        .padding(16)
        .background(Palette.card)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.divider, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var howToCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("怎么用")
                .font(.system(size: 16, weight: .medium))
            Text("1. 贴上英语文章，或先载入示例。")
            Text("2. 点「开始精读」，按句查看译文和结构说明。")
            Text("3. 轻点单词查意思，需要时收进生词本。")
        }
        .font(.system(size: 14))
        .foregroundStyle(Palette.onSurfaceVariant)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.divider, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var displayChips: some View {
        HStack(spacing: 8) {
            chip("原文", selected: true, enabled: false) {}
            chip("译文", selected: showTranslation, enabled: true) { showTranslation.toggle() }
            chip("结构说明", selected: showNote, enabled: true) { showNote.toggle() }
            if readingMode {
                Text("轻点单词查词")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.inkFaint)
            }
        }
    }

    private func chip(_ title: String, selected: Bool, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(selected ? Palette.primaryContainer : Color.clear)
                .foregroundStyle(selected ? Palette.onPrimaryContainer : Palette.onSurfaceVariant)
                .clipShape(Capsule())
        }
        .disabled(!enabled)
    }
}

struct SentenceBlock: View {
    var sentence: PackedSentence
    var vocab: [VocabEntry]
    var showTranslation: Bool
    var showNote: Bool
    var activeWord: String
    var onWord: (String) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("\(sentence.id + 1)")
                .font(.system(size: 12))
                .foregroundStyle(Palette.inkFaint)
                .frame(width: 24, alignment: .leading)
                .padding(.top, 6)
            VStack(alignment: .leading, spacing: 6) {
                FlowLayout(spacing: 0) {
                    ForEach(Array(sentence.tokens.enumerated()), id: \.offset) { _, token in
                        if token.word {
                            Button(token.text) { onWord(token.text) }
                                .font(.system(size: 18))
                                .foregroundStyle(WordMatch.sameWord(token.text, activeWord) ? Palette.onPrimary : Palette.onSurface)
                                .padding(.horizontal, 1)
                                .background(
                                    WordMatch.sameWord(token.text, activeWord)
                                        ? Palette.primary
                                        : (vocab.contains(where: { WordMatch.tokenMatches(token.text, entry: $0) }) ? Palette.savedWord : Color.clear)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        } else {
                            Text(token.text)
                                .font(.system(size: 18))
                                .foregroundStyle(Palette.onSurface)
                        }
                    }
                }
                if showTranslation {
                    Text(sentence.translation.isEmpty ? "译文未生成" : sentence.translation)
                        .font(.system(size: 15))
                        .foregroundStyle(sentence.translation.isEmpty ? Palette.inkFaint : Palette.inkTranslation)
                }
                if showNote && !sentence.note.isEmpty {
                    HStack(alignment: .top, spacing: 0) {
                        Palette.noteAccent.frame(width: 3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("结构")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.onSurfaceVariant)
                            Text(sentence.note)
                                .font(.system(size: 13))
                                .foregroundStyle(Palette.onSurfaceVariant)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                    }
                    .background(Palette.surfaceContainer)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 0

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, origin) in result.origins.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: .unspecified
            )
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (origins: [CGPoint], size: CGSize) {
        let maxWidth = proposal.width ?? .infinity
        var origins: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var width: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            width = max(width, x)
        }
        return (origins, CGSize(width: width, height: y + rowHeight))
    }
}
