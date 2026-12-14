import SwiftUI

/// 键盘面板 UI。高度约 320pt，适配微信 / QQ 聊天框上方区域。
struct KeyboardView: View {
    @ObservedObject var viewModel: KeyboardViewModel

    var body: some View {
        VStack(spacing: 8) {
            topBar
            clipboardPreview
            styleChips
            contentArea
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }

    // MARK: - 顶栏：地球键 / 标题 / 刷新 / 删除键

    private var topBar: some View {
        HStack(spacing: 12) {
            if viewModel.needsInputModeSwitchKey {
                Button {
                    viewModel.nextKeyboard()
                } label: {
                    Image(systemName: "globe")
                        .font(.title3)
                }
                .accessibilityLabel("切换键盘")
            }

            Text("回复键盘")
                .font(.subheadline.bold())
                .foregroundStyle(.pink)

            Spacer()

            Button {
                viewModel.readClipboard()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .accessibilityLabel("重新读取剪贴板")

            Button {
                viewModel.deleteBackward()
            } label: {
                Image(systemName: "delete.left")
                    .font(.title3)
            }
            .accessibilityLabel("删除")
        }
        .foregroundStyle(.primary)
    }

    // MARK: - 剪贴板预览

    private var clipboardPreview: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "quote.bubble")
                .foregroundStyle(.secondary)
            if viewModel.clipboardText.isEmpty {
                Text("复制对方的话后切到这里，会自动显示")
                    .foregroundStyle(.secondary)
            } else {
                Text(viewModel.clipboardText)
                    .lineLimit(2)
            }
            Spacer()
        }
        .font(.subheadline)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - 风格选择

    private var styleChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(viewModel.styles) { style in
                    Button {
                        viewModel.selectedStyle = style
                    } label: {
                        Text(style.name)
                            .font(.subheadline.weight(style.id == viewModel.selectedStyle.id ? .bold : .regular))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                style.id == viewModel.selectedStyle.id
                                    ? Color.pink
                                    : Color(.secondarySystemBackground),
                                in: Capsule()
                            )
                            .foregroundStyle(style.id == viewModel.selectedStyle.id ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 主区域：提示 / 生成按钮 / 回复列表

    @ViewBuilder
    private var contentArea: some View {
        if !viewModel.hasFullAccess {
            notice(
                icon: "lock.shield",
                title: "需要开启完全访问",
                message: "设置 → 通用 → 键盘 → 键盘 → 回复键盘 → 打开「允许完全访问」。不开的话键盘上不了网、读不到复制的话。"
            )
        } else if !viewModel.isConfigured {
            notice(
                icon: "key.slash",
                title: "AI 接口还没配置好",
                message: "打开「回复键盘」App，在「设置」页填好接口地址、模型名和 API Key，再回来生成。"
            )
        } else if viewModel.isLoading {
            VStack(spacing: 10) {
                ProgressView()
                Text("正在帮你想回复…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if !viewModel.replies.isEmpty {
            VStack(spacing: 8) {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(Array(viewModel.replies.enumerated()), id: \.offset) { index, reply in
                            Button {
                                viewModel.insert(reply)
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
                                    Image(systemName: "arrow.up.circle.fill")
                                        .foregroundStyle(.pink)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                HStack(spacing: 10) {
                    Text("点一条直接填进聊天框")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("换一批") {
                        viewModel.generate()
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(.pink)
                }
            }
        } else {
            VStack(spacing: 10) {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
                Button {
                    viewModel.generate()
                } label: {
                    Label("生成回复", systemImage: "wand.and.stars")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(.pink)
                .disabled(viewModel.clipboardText.isEmpty)
                if viewModel.clipboardText.isEmpty {
                    Text("先长按复制对方的话，再点生成")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func notice(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.orange)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
