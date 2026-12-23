# DMMO

DMMO 是一个面向个人自用的 iOS 27+ 非官方 FANZA／DMM 视频客户端原型。它不是 DMM 官方 App，不提供 DRM 解密、真实内容下载或投屏。

## 当前版本

- 版本：0.5.1（build 9）
- Bundle ID：`com.noneedtobesad7.dmmo`
- 最低系统：iOS 27.0
- 目标设备：iPhone
- 应用语言：简体中文（默认）／日本語
- 版本号同时显示在 App 的「设置 → 关于 → 版本」
- Release 附件文件名带版本：`DMMO-v0.5.1-build9-unsigned.ipa`

## 底部页面

底部按钮顺序：**排行、推荐、已购、下载、设置**。

### 已购

- 默认站点 DMM.com；每次启动、登录返回或手动刷新时同时读取 DMM.com 与 FANZA 的官方已购列表。
- DMM.com 使用 `https://www.dmm.com/digital/-/mylibrary/=/page=1/`；FANZA 使用新版 `https://video.dmm.co.jp/mylibrary/`。
- FANZA 视频通过只读观察页面自身请求的响应取得 `mylibraryList`（主已购列表）；DMM 旧式页面与无响应时保留 DOM 兜底。搜索／推荐 key 不会被当成已购。
- 已购行不再显示爱心按钮；真实封面使用更大的 132×184 竖框。DMM 的 `packageImage` 是左右展开的双面图：先裁出**右半边正面封面**，再等比放大铺满竖框，不再把整张宽图缩在中间或留下大片渐变留白。已购、推荐、排行共用这一封面处理。
- **点击已购作品直接打开官方「已购商品详情」路由**：FANZA 为 `https://video.dmm.co.jp/mylibrary/content/?id=<作品ID>`（不是公开的 `/av/content/` 商品购买页）。截图中的已购详情会显示购买日、ブラウザで視聴する、アプリで視聴する、アプリでダウンロードする 等官方入口；真实播放与登录校验由官方负责。
- 不再显示示例作品或演示播放器；未登录／为空时只显示空状态提示。

### 推荐

- 读取 FANZA 官方视频页面自身返回的登录后个性化推荐数据 `recommendedPPVContents`（官方标题「あなたと好みが似た人が見ている商品」）。
- 仅从官方页面已经加载的响应读取；不调用或构造私有 API 请求，也不把推荐数据混入已购列表。
- 界面沿用已购商品行，显示右半边大封面、标题和日元价格（含「〜」的多价格提示）；点击作品打开公开官方商品页。
- 需要 FANZA 登录和已完成的官方年龄确认。

### 排行

- 打开 FANZA 公开视频实时排行 `https://video.dmm.co.jp/av/ranking/?term=realtime`，读取页面自身的 `ppvContentRanking` 响应。
- 官方实时 2D 视频排行返回 40 项；界面沿用已购商品行，显示排名标记、封面、标题和价格；点击作品打开官方页面。
- 排行数据为官方页面实时数据，需要时可按右上角刷新。

### 下载

- 恢复底部「下载」按钮。DMMO 不保存真实视频文件，也不再显示假的下载列表；页面说明离线下载由 DMM 官方 App／官方页面管理，并提供打开当前站点官方已购页面的入口。
- 实际下载请点开已购作品，在官方已购详情页使用「アプリでダウンロードする」等官方入口。

### 设置

- **DMM 账号**：登录、打开当前官方站点、刷新已购列表、切换 DMM.com／FANZA。
- **登录页只做登录**：登录页检测到从 `accounts.dmm.*` 跳回 DMM 集团站点后自动关闭，延迟约 0.8 秒让 WebKit 写持久 Cookie；关闭后自动刷新已购列表。之后需手动点下方「打开 DMM 官方网页」浏览，不自动跳转。
- **语言**：简体中文／日本語；应用自身界面、提示、错误与按钮跟随切换。DMM 官方页面内部语言由 DMM 决定。
- **关于**：显示 `CFBundleShortVersionString (CFBundleVersion)` 及非官方声明。
- 登录 Cookie 存在 iOS WebKit 的持久 `WKWebsiteDataStore.default()` 中，不在每次刷新时清除；有效期由 DMM 服务端的 Cookie 决定，DMMO 不会伪造 Cookie 或绕过过期时间。DMM 官方 App 的登录有效期不等于网页 Cookie 时长；若服务端要求重新登录，只能重新登录。

## 构建

推送到 `main` 或手动触发 `Build unsigned IPA` 工作流。工作流使用 GitHub 的 `xcode-27` macOS runner、XcodeGen 和 Xcode 命令行工具，产物为：

- `DMMO-v<版本>-build<build>-unsigned.ipa`：未签名，需由用户用自己的签名方式注入证书后安装。
- `xcodebuild-log`：完整构建日志。

成功构建的版本化 IPA 也会作为 GitHub Release 的附件发布到本仓库的 Releases 页面。

## 隐私与声明

DMMO 是第三方、非官方项目，与 DMM.com 没有关联、合作或背书关系。应用自身不含分析、广告或崩溃上报 SDK。请仅用于访问你有权访问的内容，并遵守 DMM 的服务条款。
