# DMMO

DMMO 是一个面向个人自用的 iOS 27+ 网页壳，用 `WKWebView` 显示 DMM／FANZA 的官方手机网页。它不是 DMM 官方客户端，也不包含 DMM 的私有接口或 DRM 绕过。

## 当前版本

- 版本：0.1.0（build 1）
- Bundle ID：`com.noneedtobesad7.dmmo`
- 最低系统：iOS 27.0
- 目标设备：iPhone
- 名称：DMMO（图标暂未设置，使用系统占位）

## 功能

- 「閲覧」页：内置 `WKWebView`，默认打开 `https://www.dmm.com/`；可在设置中改为 `https://www.dmm.co.jp/`（FANZA）。
- 浏览器工具条：返回、前进、主页、刷新、加载进度，以及加载失败时的重试。
- 设置 › DMM 账户：点「DMMにログイン」后全屏打开对应服务的 **DMM 官方登录页**。
- 主浏览器与登录页共用系统的持久 `WKWebsiteDataStore`，所以登录后返回即可继续显示官方站点。
- 设置 › 官方站点：在 DMM.com 与 FANZA 之间切换。
- 设置 › 浏览器数据：清除 Cookie、缓存和其他网站数据，并返回主页。
- 顶层导航只允许 DMM 集团域名（`dmm.com`、`dmm.co.jp` 及其子域名）；其他网站交给系统浏览器打开。

## 登录与观看

1. 在设置中选择要看的官方站点。
2. 点「DMMにログイン」，在弹出的官方页面里自行输入账号、密码和验证码。
3. 登录完成后点「閉じる」回到「閲覧」页，再从官方站点菜单进入已购内容。

DMMO 不绘制也不读取自己的账号密码表单，不收集或上传凭据；登录凭据由 DMM 官方页面处理，会话 Cookie 由 iOS 的 WebKit 保存在本机，直到站点过期或在设置里手动清除。

## 不能保证的部分

- DMM／FANZA 的网页会执行自己的地区、账号、年龄和设备检查；这些检查不通过时，DMMO 只能原样显示官方页面，不能替用户绕过。
- 如果 DMM 将某种内容限制为只能在官方 App 或 DMM GAME STORE 内播放，网页壳也无法让它变成可播。
- 不提供离线下载、投屏、原生片库同步、原生播放器或 DRM 解密；观看能力取决于官方手机网页在当前账号、设备和网络下的表现。
- 本仓库不包含 DMM 的 Logo、截图或原版素材。

## 构建

推送到 `main` 或手动触发 `Build unsigned IPA` 工作流。工作流使用 GitHub 的 `xcode-27` macOS runner、XcodeGen 和 Xcode 命令行工具，产物为：

- `DMMO-unsigned.ipa`：未签名，需由用户用自己的签名方式注入证书后安装。
- `xcodebuild-log`：完整构建日志。

本地生成工程：

```sh
brew install xcodegen
xcodegen generate
open DMMO.xcodeproj
```

## 隐私与声明

DMMO 是第三方、非官方项目，与 DMM.com 没有关联、合作或背书关系。应用自身不含分析、广告或崩溃上报 SDK。请仅用于访问你有权访问的内容，并遵守 DMM 的服务条款。
