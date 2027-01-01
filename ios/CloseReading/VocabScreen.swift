import SwiftUI

struct VocabScreen: View {
    var vocab: [VocabEntry]
    var warning: String
    var onRemove: (String) -> Void
    var onGoRead: () -> Void
    var onClear: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("生词本保存在这台设备上。清除应用数据后会消失。")
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.onSurfaceVariant)
                if !warning.isEmpty {
                    Text(warning)
                        .font(.system(size: 14))
                        .foregroundStyle(Palette.onErrorContainer)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Palette.errorContainer)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                if vocab.isEmpty {
                    VStack(spacing: 8) {
                        Text("还没有生词")
                            .font(.system(size: 16, weight: .medium))
                            .padding(.top, 48)
                        Text("读文章时点开单词，再点「加入生词本」，收进来的词会出现在这里。")
                            .font(.system(size: 14))
                            .foregroundStyle(Palette.onSurfaceVariant)
                            .multilineTextAlignment(.center)
                        Button("去精读", action: onGoRead)
                            .font(.system(size: 14, weight: .medium))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Palette.primaryContainer)
                            .foregroundStyle(Palette.onPrimaryContainer)
                            .clipShape(Capsule())
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    ForEach(vocab) { entry in
                        VocabCard(entry: entry, onRemove: { onRemove(entry.lemma) })
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(Palette.background)
        .navigationTitle(vocab.isEmpty ? "生词本" : "生词本 · \(vocab.count) 个")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !vocab.isEmpty {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("清空", action: onClear)
                        .foregroundStyle(Palette.onSurfaceVariant)
                }
            }
        }
        .toolbarBackground(Palette.background, for: .navigationBar)
    }
}

struct VocabCard: View {
    var entry: VocabEntry
    var onRemove: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(entry.surface.isEmpty ? entry.lemma : entry.surface)
                        .font(.system(size: 22, weight: .medium, design: .serif))
                    if !entry.ipa.isEmpty {
                        Text(entry.ipa)
                            .font(.system(size: 14))
                            .foregroundStyle(Palette.onSurfaceVariant)
                    }
                    if !entry.pos.isEmpty {
                        Text(entry.pos)
                            .font(.system(size: 12, weight: .medium))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Palette.primaryContainer)
                            .foregroundStyle(Palette.onPrimaryContainer)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                if !entry.lemma.isEmpty && !entry.surface.isEmpty && !WordMatch.sameWord(entry.surface, entry.lemma) {
                    Text("原形 \(entry.lemma)")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.onSurfaceVariant)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Palette.surfaceContainer)
                        .clipShape(Capsule())
                }
                if !entry.senses.isEmpty {
                    Text(entry.senses.joined(separator: "；"))
                        .font(.system(size: 14))
                }
                if !entry.example.isEmpty {
                    Text(entry.example)
                        .font(.system(size: 12, design: .serif))
                        .foregroundStyle(Palette.onSurfaceVariant)
                }
            }
            Spacer()
            Button("移出", action: onRemove)
                .font(.system(size: 14))
                .foregroundStyle(Palette.onSurfaceVariant)
        }
        .padding(16)
        .background(Palette.card)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.divider, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
