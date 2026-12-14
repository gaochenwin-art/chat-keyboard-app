import SwiftUI
import UIKit

/// 历史记录与收藏：主 App 和键盘生成的都会记在这里（App Group 共享）。
struct HistoryView: View {
    @EnvironmentObject private var store: SharedStore
    @State private var showFavoritesOnly = false
    @State private var copiedText: String?
    @State private var showClearConfirm = false

    private var items: [HistoryItem] {
        showFavoritesOnly ? store.history.filter { $0.isFavorite } : store.history
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("筛选", selection: $showFavoritesOnly) {
                    Text("全部").tag(false)
                    Text("收藏").tag(true)
                }
                .pickerStyle(.segmented)
                .padding()

                if items.isEmpty {
                    Spacer()
                    VStack(spacing: 10) {
                        Image(systemName: showFavoritesOnly ? "star" : "clock")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text(showFavoritesOnly ? "还没有收藏的好句" : "还没有生成记录")
                            .foregroundStyle(.secondary)
                        Text(showFavoritesOnly ? "在历史里点星星就能收藏" : "去「生成」页或键盘里试一次吧")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                } else {
                    List {
                        ForEach(items) { item in
                            historyRow(item)
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        store.deleteHistory(item)
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("历史记录")
            .toolbar {
                if !store.history.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .destructive) {
                            showClearConfirm = true
                        } label: {
                            Text("清空")
                        }
                    }
                }
            }
            .confirmationDialog("确定清空全部历史记录？", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清空", role: .destructive) { store.clearHistory() }
                Button("取消", role: .cancel) {}
            }
            .onAppear { store.reload() }
        }
    }

    @ViewBuilder
    private func historyRow(_ item: HistoryItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(item.styleName)
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.pink.opacity(0.15), in: Capsule())
                    .foregroundStyle(.pink)
                Text(item.date, format: .dateTime.month().day().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    store.toggleFavorite(item)
                } label: {
                    Image(systemName: item.isFavorite ? "star.fill" : "star")
                        .foregroundStyle(item.isFavorite ? .yellow : .secondary)
                }
                .buttonStyle(.plain)
            }

            Text("对方：\(item.incomingText)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            ForEach(item.replies, id: \.self) { reply in
                Button {
                    UIPasteboard.general.string = reply
                    copiedText = reply
                } label: {
                    HStack(alignment: .top, spacing: 8) {
                        Text(reply)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: copiedText == reply ? "checkmark.circle.fill" : "doc.on.doc")
                            .font(.caption)
                            .foregroundStyle(copiedText == reply ? .green : .secondary)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 6)
    }
}
