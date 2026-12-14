import SwiftUI
import UIKit

/// 主 App 内的试用页：粘贴对方的话 → 选风格 → 生成 3 条 → 点一条复制。
/// 真正的主战场是键盘扩展，这里方便先验证 Key 和风格效果。
struct GenerateView: View {
    @EnvironmentObject private var store: SharedStore
    @State private var incomingText: String = ""
    @State private var selectedStyle: ReplyStyle?
    @State private var replies: [String] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var copiedIndex: Int?

    private var currentStyle: ReplyStyle {
        selectedStyle ?? store.defaultStyle
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !store.isAPIConfigured {
                        Label("还没配置好 AI 接口，先去「设置」页填地址、模型和 Key。", systemImage: "key.slash")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                    }

                    Text("对方说的话")
                        .font(.headline)
                    TextEditor(text: $incomingText)
                        .frame(minHeight: 90)
                        .padding(8)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(alignment: .topLeading) {
                            if incomingText.isEmpty {
                                Text("把对方的话粘贴到这里…")
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 16)
                                    .allowsHitTesting(false)
                            }
                        }

                    HStack(spacing: 10) {
                        Button {
                            if let text = UIPasteboard.general.string {
                                incomingText = text
                            }
                        } label: {
                            Label("粘贴剪贴板", systemImage: "doc.on.clipboard")
                        }
                        .buttonStyle(.bordered)

                        Spacer()

                        Button(role: .destructive) {
                            incomingText = ""
                            replies = []
                            errorMessage = nil
                        } label: {
                            Label("清空", systemImage: "trash")
                        }
                        .buttonStyle(.bordered)
                    }

                    Text("回复风格")
                        .font(.headline)
                    StyleChipsView(styles: store.allStyles, selected: currentStyle) { style in
                        selectedStyle = style
                    }

                    Button {
                        Task { await generate() }
                    } label: {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(isLoading ? "生成中…" : "生成 3 条回复")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.pink)
                    .disabled(isLoading || incomingText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundStyle(.red)
                    }

                    if !replies.isEmpty {
                        Text("点任意一条即可复制")
                            .font(.headline)
                        ForEach(Array(replies.enumerated()), id: \.offset) { index, reply in
                            Button {
                                UIPasteboard.general.string = reply
                                copiedIndex = index
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    Text("\(index + 1)")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                        .frame(width: 20, height: 20)
                                        .background(Color.pink, in: Circle())
                                    Text(reply)
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                    Spacer()
                                    Image(systemName: copiedIndex == index ? "checkmark.circle.fill" : "doc.on.doc")
                                        .foregroundStyle(copiedIndex == index ? .green : .secondary)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("回复键盘")
            .onAppear {
                store.reload()
                if selectedStyle == nil {
                    selectedStyle = store.defaultStyle
                }
            }
        }
    }

    private func generate() async {
        isLoading = true
        errorMessage = nil
        copiedIndex = nil
        defer { isLoading = false }
        do {
            let result = try await AIClient().generateReplies(
                config: store.apiConfig,
                style: currentStyle,
                incomingText: incomingText
            )
            replies = result
            store.addHistory(
                styleName: currentStyle.name,
                incomingText: incomingText.trimmingCharacters(in: .whitespacesAndNewlines),
                replies: result
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// 横向滚动的风格选择条（主 App 与键盘各有一份实现，避免共享 UI 依赖）。
struct StyleChipsView: View {
    let styles: [ReplyStyle]
    let selected: ReplyStyle
    let onSelect: (ReplyStyle) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(styles) { style in
                    Button {
                        onSelect(style)
                    } label: {
                        Text(style.name)
                            .font(.subheadline.weight(style.id == selected.id ? .bold : .regular))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                style.id == selected.id ? Color.pink : Color(.secondarySystemBackground),
                                in: Capsule()
                            )
                            .foregroundStyle(style.id == selected.id ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }
}
