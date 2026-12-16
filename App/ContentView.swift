import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var store = PresetStore()
    private let engine = HapticsEngine()
    private let keepAlive = BackgroundKeepAlive()
    @AppStorage("backgroundKeepAlive") private var backgroundKeepAlive = true
    @AppStorage("autoOpenURL") private var autoOpenURL = ""

    @State private var frequency: Double = 8
    @State private var intensity: Double = 70
    @State private var sharpness: Double = 0.75
    @State private var mode: VibeMode = .pulse
    @State private var duration: VibeDuration = .forever
    @State private var playing = false
    @State private var selectedPreset: String? = "脉冲"
    @State private var stopTask: Task<Void, Never>?

    @State private var showSave = false
    @State private var saveName = ""
    @State private var deleteTarget: VibePreset?
    @State private var editField: EditField?
    @State private var editText = ""

    enum EditField: Identifiable {
        case frequency, intensity
        var id: Int { hashValue }
        var title: String { self == .frequency ? "输入频率（1-170 次/秒）" : "输入强度（0-100）" }
    }

    private let pink = Color(red: 1, green: 0.35, blue: 0.55)

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.04, green: 0.04, blue: 0.08),
                                    Color(red: 0.10, green: 0.05, blue: 0.16)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 22) {
                    header
                    bigButton
                    presetRow
                    sliders
                    memorySection
                    durationRow
                    backgroundToggle
                    urlSetting
                    if !engine.supportsHaptics {
                        Text("这台设备不支持 Core Haptics 振动")
                            .font(.footnote).foregroundStyle(.orange)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 16)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { engine.prepare() }
        .alert("保存到我的记忆", isPresented: $showSave) {
            TextField("起个名字，比如 我的1号", text: $saveName)
            Button("保存") {
                let name = saveName.trimmingCharacters(in: .whitespaces)
                store.add(VibePreset(name: name.isEmpty ? "我的\(store.presets.count + 1)号" : name,
                                     frequency: frequency, intensity: intensity,
                                     sharpness: sharpness, mode: mode))
                saveName = ""
            }
            Button("取消", role: .cancel) { saveName = "" }
        }
        .alert("删除这个记忆？", isPresented: Binding(
            get: { deleteTarget != nil },
            set: { if !$0 { deleteTarget = nil } })) {
            Button("删除", role: .destructive) {
                if let t = deleteTarget { store.remove(t) }
                deleteTarget = nil
            }
            Button("取消", role: .cancel) { deleteTarget = nil }
        } message: { Text(deleteTarget?.name ?? "") }
        .alert(editField?.title ?? "", isPresented: Binding(
            get: { editField != nil },
            set: { if !$0 { editField = nil } })) {
            TextField("数字", text: $editText).keyboardType(.decimalPad)
            Button("确定") { applyEdit() }
            Button("取消", role: .cancel) { editField = nil }
        }
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text("震感实验室").font(.system(size: 34, weight: .bold, design: .serif))
            Text("V I B E L A B").font(.caption).tracking(4).foregroundStyle(pink)
        }
    }

    private var bigButton: some View {
        ZStack {
            if playing {
                ForEach(0..<3, id: \.self) { i in
                    Circle().stroke(pink.opacity(0.5), lineWidth: 2)
                        .frame(width: 210, height: 210)
                        .scaleEffect(rippleScale(i))
                        .opacity(rippleOpacity(i))
                }
            }
            Button(action: { playing ? stop() : start() }) {
                VStack(spacing: 6) {
                    Text(playing ? "停止" : "开始振动")
                        .font(.system(size: 30, weight: .bold, design: .serif))
                    Text("\(Int(frequency)) 次/秒 · 强度 \(Int(intensity))")
                        .font(.subheadline).opacity(0.9)
                }
                .foregroundStyle(.white)
                .frame(width: 210, height: 210)
                .background(Circle().fill(LinearGradient(
                    colors: [pink, Color(red: 0.85, green: 0.25, blue: 0.45)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)))
                .shadow(color: pink.opacity(0.55), radius: 30)
            }
            .buttonStyle(.plain)
        }
        .frame(height: 250)
    }

    // 波纹动画：用 TimelineView 驱动相位
    @State private var ripplePhase: Double = 0
    private func rippleScale(_ i: Int) -> CGFloat {
        1 + CGFloat((ripplePhase + Double(i) / 3).truncatingRemainder(dividingBy: 1)) * 0.45
    }
    private func rippleOpacity(_ i: Int) -> Double {
        1 - (ripplePhase + Double(i) / 3).truncatingRemainder(dividingBy: 1)
    }

    private var presetRow: some View {
        VStack(spacing: 10) {
            Text("快捷预设").font(.subheadline).foregroundStyle(.secondary)
            HStack(spacing: 8) {
                ForEach(VibePreset.builtins) { p in
                    capsule(p.name, selected: selectedPreset == p.name) { apply(p) }
                }
            }
        }
    }

    private var sliders: some View {
        VStack(spacing: 18) {
            sliderRow(title: "频率", valueText: "\(Int(frequency)) 次/秒",
                      value: $frequency, range: 1...170, step: 1,
                      low: "1", high: "170") { editField = .frequency; editText = "\(Int(frequency))" }
            sliderRow(title: "强度", valueText: "\(Int(intensity))",
                      value: $intensity, range: 0...100, step: 1,
                      low: "0", high: "100") { editField = .intensity; editText = "\(Int(intensity))" }
            sliderRow(title: "锐度", valueText: sharpness < 0.33 ? "柔和" : (sharpness < 0.66 ? "适中" : "清脆"),
                      value: $sharpness, range: 0...1, step: 0.01,
                      low: "柔和", high: "清脆", onTapValue: nil)
        }
        .onChange(of: frequency) { _, _ in paramChanged() }
        .onChange(of: intensity) { _, _ in paramChanged() }
        .onChange(of: sharpness) { _, _ in paramChanged() }
    }

    private func sliderRow(title: String, valueText: String, value: Binding<Double>,
                           range: ClosedRange<Double>, step: Double,
                           low: String, high: String,
                           onTapValue: (() -> Void)?) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text(valueText)
                    .font(.headline).foregroundStyle(pink)
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.08)))
                    .onTapGesture { onTapValue?() }
            }
            Slider(value: value, in: range, step: step).tint(pink)
            HStack {
                Text(low).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text(high).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var memorySection: some View {
        VStack(spacing: 12) {
            HStack {
                Text("我的记忆").font(.headline)
                Spacer()
                Button("＋ 保存当前") { showSave = true }
                    .font(.subheadline).foregroundStyle(pink)
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .background(Capsule().fill(.white.opacity(0.08)))
            }
            if store.presets.isEmpty {
                Text("调好参数点「保存当前」，下次一键调用")
                    .font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(store.presets) { p in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(p.name).font(.headline)
                            Text(p.summary).font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.07)))
                        .onTapGesture { apply(p) }
                        .onLongPressGesture { deleteTarget = p }
                    }
                }
            }
        }
    }

    private var durationRow: some View {
        VStack(spacing: 10) {
            Text("持续时间").font(.subheadline).foregroundStyle(.secondary)
            HStack(spacing: 8) {
                ForEach(VibeDuration.allCases) { d in
                    capsule(d.rawValue, selected: duration == d) {
                        duration = d
                        if playing { scheduleStop() }
                    }
                }
            }
        }
    }

    private var backgroundToggle: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("后台继续震").font(.headline)
                Text("切后台/锁屏也尽量保持振动（费一点电）")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Toggle("", isOn: $backgroundKeepAlive)
                .labelsHidden().tint(pink)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.07)))
        .onChange(of: backgroundKeepAlive) { _, on in
            if on && playing { keepAlive.start() }
            if !on { keepAlive.stop() }
        }
    }

    private var urlSetting: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("开启振动自动打开网址").font(.headline)
            TextField("填网址，留空则不打开，如 example.com", text: $autoOpenURL)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.08)))
            Text("点「开始振动」时自动打开，没写协议会自动补 https://")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.07)))
    }

    private func openAutoURL() {
        var text = autoOpenURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        if !text.contains("://") { text = "https://" + text }
        guard let url = URL(string: text) else { return }
        UIApplication.shared.open(url)
    }

    private func capsule(_ text: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).font(.subheadline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 11)
                .background(Capsule().fill(selected ? pink : .white.opacity(0.09)))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 逻辑

    private func apply(_ p: VibePreset) {
        frequency = p.frequency; intensity = p.intensity
        sharpness = p.sharpness; mode = p.mode
        selectedPreset = p.name
        if playing {
            engine.play(frequency: frequency, intensity: intensity, sharpness: sharpness, mode: mode)
        }
    }

    private func paramChanged() {
        if playing {
            engine.update(frequency: frequency, intensity: intensity, sharpness: sharpness, mode: mode)
        }
    }

    private func start() {
        engine.play(frequency: frequency, intensity: intensity, sharpness: sharpness, mode: mode)
        playing = engine.isPlaying
        if playing {
            if backgroundKeepAlive { keepAlive.start() }
            openAutoURL()
            scheduleStop()
            withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                ripplePhase = 1
            }
        }
    }

    private func stop() {
        keepAlive.stop()
        engine.stop()
        playing = false
        stopTask?.cancel(); stopTask = nil
        ripplePhase = 0
    }

    private func scheduleStop() {
        stopTask?.cancel()
        guard let secs = duration.seconds else { return }
        stopTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(secs * 1_000_000_000))
            if !Task.isCancelled { await MainActor.run { stop() } }
        }
    }

    private func applyEdit() {
        defer { editField = nil }
        guard let v = Double(editText) else { return }
        switch editField {
        case .frequency: frequency = min(max(v.rounded(), 1), 170)
        case .intensity: intensity = min(max(v.rounded(), 0), 100)
        case .none: break
        }
    }
}
