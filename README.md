# 回复键盘（ChatKeyboard）

一款 iOS 聊天回复键盘 App：恋爱 / 安慰 / 高情商回复，复制对方的话，切到本键盘选风格生成 3 条，点一条直接填进聊天框。支持自定义回复风格。

> 为什么是键盘而不是悬浮窗：iOS 不允许任何 App 把悬浮窗盖在微信/QQ 上面（那是安卓的功能）。键盘扩展是苹果官方开放的正规做法，搜狗输入法走的就是这条路，而且比悬浮窗少一步复制粘贴。

## 功能

- **键盘扩展**：微信 / QQ / 抖音等任意聊天框内可用；自动读取剪贴板（需完全访问）；风格按钮（恋爱甜蜜、安慰朋友、高情商日常、幽默撩人、成熟稳重 + 自定义）；生成 3 条回复，点一条直接填入输入框；地球键切换键盘、删除键。
- **主 App**：配置 AI 接口（地址 / 模型 / Key）、测试连接、选默认风格；风格管理（预置 5 种 + 自定义名称与人设）；历史记录与收藏；使用说明；主 App 内也可直接试生成。
- **AI 接口**：不绑死任何一家，支持任意 OpenAI 兼容接口（chat/completions 格式）。设置页可一键填充 DeepSeek、通义千问（兼容模式）、OpenAI 兼容三组预置的地址与模型，也可完全手动填写。API Key 默认留空，由用户在主 App 设置页填写，经 App Group 共享容器传给键盘扩展，代码里没有任何真实 Key。

## 目录结构

```
chat-keyboard-app/
├── project.yml                  # XcodeGen 工程定义（生成 .xcodeproj）
├── .github/workflows/
│   └── build-ipa.yml            # GitHub Actions：云端 Mac 编译未签名 IPA
├── Shared/                      # 主 App 与键盘共用代码（两个 target 都编译）
│   ├── Models.swift             # 风格、历史记录模型与预置风格
│   ├── SharedStore.swift        # App Group 共享数据层（Key/风格/历史）
│   ├── PromptBuilder.swift      # 提示词设计与编号回复解析
│   └── AIClient.swift           # OpenAI 兼容接口客户端（地址/模型/Key 可配置）
├── App/                         # SwiftUI 主 App
│   ├── ChatKeyboardApp.swift    # 入口
│   ├── ContentView.swift        # 五个标签页
│   ├── GenerateView.swift       # 试生成页
│   ├── StylesView.swift         # 风格管理
│   ├── HistoryView.swift        # 历史与收藏
│   ├── SettingsView.swift       # API Key / 默认风格 / 测试连接
│   ├── GuideView.swift          # 使用说明
│   ├── Info.plist
│   ├── ChatKeyboard.entitlements
│   └── Assets.xcassets/         # App 图标
└── Keyboard/                    # 键盘扩展
    ├── KeyboardViewController.swift  # UIInputViewController 入口
    ├── KeyboardView.swift            # SwiftUI 面板
    ├── KeyboardViewModel.swift       # 面板状态与生成逻辑
    ├── Info.plist                    # NSExtension 配置（RequestsOpenAccess=true）
    └── ChatKeyboardKeyboard.entitlements
```

- 主 App Bundle ID：`com.open.chatkeyboard`
- 键盘扩展 Bundle ID：`com.open.chatkeyboard.keyboard`
- App Group：`group.com.open.chatkeyboard`
- 最低系统：iOS 16

## 编译方法

### 方式一：GitHub Actions 云端编译（推荐，不需要 Mac）

1. 把本目录推到 GitHub 仓库（仓库根目录就是本目录，`.github/workflows/build-ipa.yml` 要在仓库根的 `.github` 下）。
2. 推送到 `main` 分支会自动触发编译；也可以在仓库 Actions 页手动点 **Build unsigned IPA → Run workflow**。
3. 编译流程：macOS runner 安装 XcodeGen → 生成工程 → `xcodebuild` 关闭签名编译 → 把 `.app` 打包成 `ChatKeyboard-unsigned.ipa`。
4. 编译完成后，在该次运行页面底部的 **Artifacts** 里下载 `ChatKeyboard-unsigned-ipa`，解压得到 `.ipa`。

### 方式二：本地 Mac 编译

```bash
brew install xcodegen
cd chat-keyboard-app
xcodegen generate
open ChatKeyboard.xcodeproj
```

在 Xcode 里选 ChatKeyboard scheme 编译运行即可（模拟器测试键盘：运行主 App 后，在模拟器设置里添加键盘）。

手动打包未签名 IPA：

```bash
xcodebuild -project ChatKeyboard.xcodeproj -scheme ChatKeyboard \
  -configuration Release -sdk iphoneos -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
mkdir Payload
cp -R build/Build/Products/Release-iphoneos/ChatKeyboard.app Payload/
zip -r ChatKeyboard-unsigned.ipa Payload
```

## 自签安装

1. 拿到 `ChatKeyboard-unsigned.ipa` 后，用你自己的自签软件（AltStore / SideStore / 爱思助手等）签名并安装到 iPhone。
2. **重要**：签名时尽量选择能保留 entitlements（App Group 权限）的签名方式。App Group 丢了的话，主 App 填的 API Key 键盘读不到（App 设置页「共享状态」会显示不可用），风格和历史也不会共享。
3. 免费 Apple ID 自签的 App 有效期通常 7 天，到期重新签一次即可；付费开发者账号可达 1 年。

## 添加键盘并开启完全访问

1. 打开 iPhone「设置」→「通用」→「键盘」→「键盘」→「添加新键盘…」，选「回复键盘」。
2. 回到键盘列表，点「回复键盘」，打开「**允许完全访问**」。
   - 完全访问是必须的：不开的话键盘上不了网、读不到剪贴板、读不到主 App 里填的 Key。这是苹果的规定，所有 AI 键盘都一样。
3. 打开「回复键盘」App，在「设置」页配置 AI 接口：点常用接口一键填充地址和模型（DeepSeek / 通义千问 / OpenAI 兼容），填上自己的 API Key，点「保存并测试」确认成功。
   - 没有 Key：去对应服务注册创建，比如 DeepSeek 的 platform.deepseek.com，充值几块钱能用很久，生成一条回复成本不到一分钱。

## 日常使用

1. 在微信 / QQ / 抖音里长按对方的话，点「复制」。
2. 点聊天框，键盘弹出后点左下角地球图标，切到「回复键盘」。
3. 面板自动显示复制的话，选风格，点「生成回复」。
4. 点喜欢的那条，直接填进聊天框，检查后发送。
5. 想自己打字，点地球图标切回原键盘。

## 已知限制

- **密码框**：苹果规定输密码时只能用系统键盘，本键盘不会出现，聊天不受影响。
- **键盘内存**：键盘扩展内存上限约 50MB，面板已做轻量化；极端情况下系统可能回收键盘进程，重新切回来即可。
- **剪贴板提示**：读取剪贴板时系统可能弹出「已粘贴」提示条，这是 iOS 的隐私机制，属正常现象。
- **App Group 与自签**：见上文自签安装第 2 条，这是最容易踩的坑。
