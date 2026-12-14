import SwiftUI

/// 使用说明页：添加键盘、开完全访问、日常用法、常见问题。
struct GuideView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("第一步：配置 AI 接口") {
                    step(1, "选一个 AI 服务注册并创建 API Key，比如 DeepSeek（platform.deepseek.com）或通义千问（阿里云百炼），充几块钱能用很久")
                    step(2, "复制创建好的 API Key")
                    step(3, "回到本 App「设置」页，点常用接口一键填充地址和模型，粘贴 Key，点「保存并测试」确认成功")
                }

                Section("第二步：添加键盘") {
                    step(1, "打开 iPhone「设置」→「通用」→「键盘」→「键盘」")
                    step(2, "点「添加新键盘…」，在第三方键盘里选「回复键盘」")
                    step(3, "回到键盘列表，点「回复键盘」，打开「允许完全访问」")
                    Text("完全访问是必须的：不开的话键盘上不了网、读不到你复制的话，也读不到你在 App 里填的 Key。这是苹果的规定，所有 AI 键盘都一样。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("第三步：聊天时这样用") {
                    step(1, "在微信 / QQ / 抖音里，长按对方的话，点「复制」")
                    step(2, "点聊天框，键盘弹出来后点左下角地球图标，切到「回复键盘」")
                    step(3, "面板会自动显示你复制的话，选一个风格（恋爱 / 安慰 / 高情商…）")
                    step(4, "点「生成回复」，等几秒出现 3 条")
                    step(5, "点你喜欢的那条，它会直接填进聊天框，检查一下点发送")
                    step(6, "想自己打字，再点地球图标切回原来的键盘")
                }

                Section("常见问题") {
                    faq("键盘里提示没填 Key？",
                        "先确认主 App 设置页已经保存 Key；如果还是提示，看设置页「共享状态」是不是正常，不正常说明自签时权限丢了，换个自签方式重签。")
                    faq("键盘读不到我复制的话？",
                        "确认「允许完全访问」已经打开；复制后切到本键盘，点面板上的刷新按钮再试。")
                    faq("输密码时键盘不见了？",
                        "正常现象。苹果规定密码框只能用系统键盘，聊天框不受影响。")
                    faq("生成很慢或失败？",
                        "检查网络；余额不足会提示 402，Key 填错会提示 401，地址或模型不对会提示 404，按提示处理即可。")
                }
            }
            .navigationTitle("使用说明")
        }
    }

    @ViewBuilder
    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Color.pink, in: Circle())
            Text(text)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private func faq(_ question: String, _ answer: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(question)
                .font(.headline)
            Text(answer)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}
