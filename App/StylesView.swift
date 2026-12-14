import SwiftUI

/// 风格管理：预置风格只读展示，自定义风格可增删改。
struct StylesView: View {
    @EnvironmentObject private var store: SharedStore
    @State private var editingStyle: ReplyStyle?
    @State private var isAdding = false

    var body: some View {
        NavigationStack {
            List {
                Section("预置风格") {
                    ForEach(ReplyStyle.presets) { style in
                        styleRow(style)
                    }
                }
                Section("我的风格") {
                    if store.customStyles.isEmpty {
                        Text("还没有自定义风格，点右上角 + 新建一个。")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(store.customStyles) { style in
                        styleRow(style)
                            .contentShape(Rectangle())
                            .onTapGesture { editingStyle = style }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    store.deleteStyle(style)
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                                Button {
                                    editingStyle = style
                                } label: {
                                    Label("编辑", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                    }
                }
            }
            .navigationTitle("回复风格")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isAdding = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $isAdding) {
                StyleEditView(title: "新建风格", name: "", persona: "") { name, persona in
                    store.addStyle(name: name, persona: persona)
                }
            }
            .sheet(item: $editingStyle) { style in
                StyleEditView(title: "编辑风格", name: style.name, persona: style.persona) { name, persona in
                    var updated = style
                    updated.name = name
                    updated.persona = persona
                    store.updateStyle(updated)
                }
            }
            .onAppear { store.reload() }
        }
    }

    @ViewBuilder
    private func styleRow(_ style: ReplyStyle) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(style.name)
                    .font(.headline)
                if store.defaultStyle.id == style.id {
                    Text("默认")
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.pink.opacity(0.15), in: Capsule())
                        .foregroundStyle(.pink)
                }
                Spacer()
                if store.defaultStyle.id != style.id {
                    Button("设为默认") {
                        store.saveDefaultStyle(style)
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                }
            }
            Text(style.persona)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
        .padding(.vertical, 4)
    }
}

struct StyleEditView: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    @State var name: String
    @State var persona: String
    let onSave: (String, String) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("风格名称") {
                    TextField("比如：温柔学长、搞笑损友", text: $name)
                }
                Section {
                    TextEditor(text: $persona)
                        .frame(minHeight: 140)
                } header: {
                    Text("人设描述")
                } footer: {
                    Text("描述这个风格的人设和语气，越具体生成越像。比如：你是一个温柔体贴的学长，说话带一点宠溺，喜欢用“乖”“听话”这样的词，回复简短温暖。")
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(
                            name.trimmingCharacters(in: .whitespacesAndNewlines),
                            persona.trimmingCharacters(in: .whitespacesAndNewlines)
                        )
                        dismiss()
                    }
                    .disabled(
                        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                        persona.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    )
                }
            }
        }
    }
}
