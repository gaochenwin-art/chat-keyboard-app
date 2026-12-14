import UIKit
import SwiftUI

/// 键盘扩展入口。用 SwiftUI 托管面板，系统动作（插入 / 删除 / 切键盘）
/// 通过闭包注入 ViewModel，避免 SwiftUI 层直接依赖 UIKit 控制器。
final class KeyboardViewController: UIInputViewController {

    private let viewModel = KeyboardViewModel()
    private var hostingController: UIHostingController<KeyboardView>?

    /// 键盘高度：比系统键盘略高，给回复列表留空间，又不至于挡住太多聊天内容。
    private let keyboardHeight: CGFloat = 320

    override func viewDidLoad() {
        super.viewDidLoad()

        viewModel.onInsertText = { [weak self] text in
            self?.textDocumentProxy.insertText(text)
        }
        viewModel.onDeleteBackward = { [weak self] in
            self?.textDocumentProxy.deleteBackward()
        }
        viewModel.onNextKeyboard = { [weak self] in
            self?.advanceToNextInputMode()
        }

        let hosting = UIHostingController(rootView: KeyboardView(viewModel: viewModel))
        hostingController = hosting
        addChild(hosting)
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        hosting.view.backgroundColor = .systemBackground
        view.addSubview(hosting.view)
        NSLayoutConstraint.activate([
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        hosting.didMove(toParent: self)
    }

    private var heightConstraintInstalled = false

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 固定键盘高度，只装一次，避免每次弹出叠加约束。
        if !heightConstraintInstalled {
            heightConstraintInstalled = true
            let heightConstraint = view.heightAnchor.constraint(equalToConstant: keyboardHeight)
            heightConstraint.priority = .defaultHigh
            heightConstraint.isActive = true
        }
        // 每次键盘弹出都刷新：完全访问状态、共享设置、剪贴板最新内容。
        viewModel.refresh(
            fullAccess: hasFullAccess,
            needsSwitchKey: needsInputModeSwitchKey
        )
    }

    override func textWillChange(_ textInput: UITextInput?) {
        super.textWillChange(textInput)
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
    }
}
