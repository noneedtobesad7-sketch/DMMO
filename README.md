<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="160" alt="DMMO 图标"></p>

# DMMO

**DMMO** 是面向 iPhone 的第三方 DMM TV／FANZA 客户端原型：把官方已购、DMM TV 成人向畅销与收视排行、FANZA 推荐与排行、官方搜索和网页翻译整理到一个清晰的原生界面里。所有登录、内容读取、观看与下载入口仍由 DMM 官方页面提供。

> 本项目与 DMM 集团无关联，也不是官方应用。请遵守 DMM 服务条款并仅访问你有权访问的内容。

## 界面

底部五个标签：**排行 · 推荐 · 已购 · 搜索 · 设置**

### 已购

- 顶部按 **DMM TV／FANZA动画** 筛选，无收藏爱心。
- DMM TV 读取官方已购响应 `viewer.purchasedVideos`；FANZA 读取官方 `mylibraryList`。
- FANZA 已购封面是双面宽图，取右半边正面放大铺满；DMM TV 保持竖版整图。
- 点击作品直接打开官方已购详情，进入官方观看／下载入口。
- 左上刷新按钮可重新读取两边已购；右上搜索、排序保留。

### 推荐

- **DMM TV**：显示 DMM TV 成人向收视排行（官方 `https://tv.dmm.com/vod/restrict/ranking/` 的 `videoRankings`）。
- **FANZA动画**：读取 FANZA 个性化推荐 `recommendedPPVContents`（「あなたと好みが似た人が見ている商品」）。
- 顶部来源切换时说明文字同步变化；右上刷新，左上「更多」打开当前来源官方完整页。

### 排行

- **DMM TV**：读取 DMM TV 成人向 PPV 畅销列表（`https://tv.dmm.com/vod/restrict/list/?viewing_types=PPV&sort=RANK` 的 `searchVideos`），按返回顺序标名次。
- **FANZA动画**：读取官方实时视频排行前 40 项；封面取双面图右半边。
- 顶部可切换来源，右上刷新，左上「更多」打开对应当前来源的官方页面。

### 搜索

- 底部「搜索」内嵌官方列表：DMM TV 为「その他♡ → グラビア」分区，进入时自动点官方「グラビア」确认按钮；FANZA动画为官方视频列表。
- 顶部切换 DMM TV／FANZA动画，直接使用官方搜索框与类别、演员、厂商、系列、促销等完整筛选。
- 左上「更多」打开当前官方页面的全屏版本，右上为刷新。

### 设置

- **单次登录，两边共用**：用 DMM 官方账号入口登录；成功后自动经过 DMM 官方跨服务交换入口建立 FANZA 会话，再同时刷新两边已购。
- **官方站点选择只影响「打开 DMM 官方网页」**：DMM 打开 `https://www.dmm.com`，FANZA 打开 `https://www.dmm.co.jp/top`。其他界面不受影响。
- **保存账号（可选）**：用户主动输入的 DMM 登录 ID／邮箱和密码仅存本机 DeviceOnly Keychain；打开登录页会自动填入官方输入框，但不自动提交，不绕过验证码或两步验证。保存 **7×24 小时**后于下次读取自动删除，可随时手动清除。
- **清理网页缓存**：只清除 WebKit 内存／磁盘／离线网页缓存，不删除 Cookie、网站数据或保存的账号。
- **网页翻译**：仅点击「更多」后打开的全屏官方页或设置官网等页面右上提供「翻译」按钮，使用 Apple Translation 系统翻译把当前页可见日文文字译为简体中文；搜索页本身不显示翻译。输入框、脚本、样式不会提取；翻译能力取决于设备系统与日文→简体中文语言包，动态内容或排版不作保证。
- **登录状态巡检**：成功登录并读取已购后，应用运行期间每 3 分钟在后台检查 DMM 官方会话；若官方将请求重定向到登录页，会在当前页面顶部显示「登录已过期」提示，可直接重新登录或关闭。网络错误不会误报；切回前台会立即补检。iOS 挂起应用期间不会执行检查。
- 简体中文／日本語界面切换；关于页显示实际版本。

## 安装

最新版本、未签名 IPA 与 SHA256 见 **[Releases](https://github.com/noneedtobesad7-sketch/DMMO/releases)**。IPA 为 arm64 未签名包，需要自行签名后安装；最低 iOS 27.0。

## 构建

GitHub Actions 的 `Build unsigned IPA` 工作流在 `xcode-27` macOS runner 上运行：XcodeGen → Xcode Release 构建 → 打包未签名 IPA。产物名自动包含版本与 build：

```
DMMO-v<版本>-build<build>-unsigned.ipa
```

## 技术说明

- Bundle ID：`com.noneedtobesad7.dmmo`
- UI：SwiftUI；网页：WKWebView
- 已购／推荐／排行来自对官方页面自身已加载响应的只读观察；应用不自行构造私有 GraphQL 请求。
- 网页 Cookie 使用 WebKit 持久默认存储；过期时间由 DMM 服务端决定。
- 不提供 DRM 解密、真实视频下载、去水印或投屏；加密下载内容只能由官方播放器使用。
- 不包含广告、分析或崩溃上报 SDK。

## 声明

DMM TV、FANZA、DMM 及相关商标属于其各自权利人。DMMO 是独立第三方项目，与 DMM 集团没有合作、授权或背书关系。
