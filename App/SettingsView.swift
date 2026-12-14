import SwiftUI

/// 设置页：配置 AI 接口（地址 / 模型 / Key 三件套，不绑死任何一家）、
/// 选默认风格、测试连接。API Key 默认留空，由用户自己填写。
struct SettingsView: View {
    @EnvironmentObject private var store: SharedStore
    @State private var baseURLInput: String = ""
    @State private var modelInput: String = ""
    @State private var keyInput: String = ""
    @State private var isTesting = false
    @State private var testResult: String?
    @State private var testSucceeded = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(APIPreset.all) { preset in
                        Button {
                            baseURLInput = preset.baseURL
                            modelInput = preset.model
                            testResult = "已填入「\(preset.name)」的地址和模型，再填上你的 API Key 保存即可。"
                            testSucceeded = true
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(preset.name)
                                        .foregroundStyle(.primary)
                                    Text(preset.hint)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if baseURLInput == preset.baseURL && modelInput == preset.model {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.pink)
                                }
                            }
                        }
                    }
                } header: {
                    Text("常用接口一键填充")
                } footer: {
                    Text("点一个自动填好接口地址和模型名，API Key 需要你自己填。也可以完全手动填任意 OpenAI 兼容接口。")
                }

                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("接口地址（Base URL）")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("https://api.deepseek.com", text: $baseURLInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("模型名")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("deepseek-chat", text: $modelInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("API Key")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        SecureField("粘贴你的 API Key（sk-…）", text: $keyInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }

                    HStack {
                        Button("保存配置") {
                            saveConfig()
                            testResult = "已保存。键盘里会用这套配置生成回复。"
                            testSucceeded = true
                        }
                        .disabled(!inputsComplete)

                        Spacer()

                        Button(isTesting ? "测试中…" : "保存并测试") {
                            Task { await testConnection() }
                        }
                        .disabled(isTesting || !inputsComplete)
                    }

                    if let testResult {
                        Label(testResult, systemImage: testSucceeded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(testSucceeded ? .green : .red)
                    }
                } header: {
                    Text("AI 接口配置")
                } footer: {
                    Text("三项都只保存在你手机的共享容器里，不会上传到别处。接口需支持 OpenAI 兼容的 chat/completions 格式；地址填到域名或 /v1 即可，程序会自动补 /chat/completions。")
                }

                Section("默认风格") {
                    Picker("键盘打开时默认用", selection: defaultStyleBinding) {
                        ForEach(store.allStyles) { style in
                            Text(style.name).tag(style.id)
                        }
                    }
                }

                Section("共享状态") {
                    HStack {
                        Text("App Group 共享容器")
                        Spacer()
                        Text(store.isAppGroupAvailable ? "正常" : "不可用")
                            .foregroundStyle(store.isAppGroupAvailable ? .green : .red)
                    }
                    if !store.isAppGroupAvailable {
                        Text("共享容器不可用，说明自签时 App Group 权限没保留下来，主 App 填的配置键盘可能读不到。换一个支持保留 entitlements 的自签方式重新签一次。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("关于") {
                    HStack {
                        Text("版本")
                        Spacer()
                        Text("1.0")
                            .foregroundStyle(.secondary)
                    }
                    Text("恋爱 / 高情商聊天回复键盘。复制对方的话，切到本键盘，选风格生成，点一条直接填进聊天框。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
            .onAppear {
                store.reload()
                baseURLInput = store.apiBaseURL
                modelInput = store.apiModel
                keyInput = store.apiKey
            }
        }
    }

    private var inputsComplete: Bool {
        !baseURLInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !modelInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !keyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func saveConfig() {
        store.saveAPIConfig(baseURL: baseURLInput, model: modelInput, apiKey: keyInput)
    }

    private var defaultStyleBinding: Binding<UUID> {
        Binding(
            get: { store.defaultStyle.id },
            set: { newID in
                if let style = store.allStyles.first(where: { $0.id == newID }) {
                    store.saveDefaultStyle(style)
                }
            }
        )
    }

    private func testConnection() async {
        saveConfig()
        isTesting = true
        testResult = nil
        defer { isTesting = false }
        do {
            let replies = try await AIClient().generateReplies(
                config: store.apiConfig,
                style: store.defaultStyle,
                incomingText: "你好呀，今天过得怎么样"
            )
            testSucceeded = true
            testResult = "连接成功！示例回复：\(replies.first ?? "")"
        } catch {
            testSucceeded = false
            testResult = error.localizedDescription
        }
    }
}
