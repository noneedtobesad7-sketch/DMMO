# DMMO

个人自用、非官方的 iOS 27+ DMM TV／FANZA动画客户端原型。应用不提供 DRM 解密、不绕过登录过期，也不能管理官方 App 下载的加密视频。

## 当前版本

- **0.8.1（build 17）**
- Bundle ID：`com.noneedtobesad7.dmmo`
- 最低 iOS 27.0，iPhone，arm64
- 界面语言：简体中文（默认）／日本語
- 构建：GitHub Actions `xcode-27`、Xcode 27.1、Swift 6.4、SDK iphoneos27.1
- 产物名为 `DMMO-v0.8.1-build17-unsigned.ipa`，需自签安装

## 页面

### 排行／推荐／已购／搜索／设置

底部顺序固定为：**排行、推荐、已购、搜索、设置**。

#### 已购

- 顶部按 **DMM TV｜FANZA动画** 筛选。
- DMM TV 读取官方页面响应 `viewer.purchasedVideos.edges[].node.video`，详情链接 `https://tv.dmm.com/vod/restrict/detail/?season=<id>`。
- FANZA 读取官方已购响应 `mylibraryList`；详情链接 `https://video.dmm.co.jp/mylibrary/content/?id=<id>`，直接打开官方已购详情里的观看／下载入口。
- 已购无爱心。FANZA 已购原始封面为左右双面宽图，取右半边正面并铺满 132×184 竖框；DMM TV 保持竖版整图。
- 不显示样本作品；未登录／为空时只显示真实空状态。

#### 推荐与排行

- 推荐读取 FANZA `recommendedPPVContents` 与 DMM TV `u2iRecommendedVideos` 官方页面已加载的响应。
- 排行读取 FANZA `ppvContentRanking`（实时前 40）与 DMM TV `videoRankings`，带排名和价格（能取到时）。
- 顶部按 DMM TV／FANZA动画筛选。FANZA 排行取右半边封面；FANZA 推荐和 DMM TV 保持竖版整图。
- 列表底部「查看更多」按当前来源打开官方完整页面。**这是打开官方页面，不是把更多条目追加进原生列表。**

#### 搜索

- 底部「下载」已移除，因为官方加密下载文件不能由第三方 App 管理。
- 「搜索」标签直接嵌入官方列表页：DMM TV `https://tv.dmm.com/vod/list/`，FANZA `https://video.dmm.co.jp/av/list/`。
- 顶部切换来源，下面直接使用官方搜索框及类别、演员、厂商、系列、促销等网页标签。**这是内嵌官方网页的第一版，不是原生解析／聚合搜索。**

#### 设置

- 统一通过 DMM 账号入口 `accounts.dmm.com/service/login/password/` 登录；登录成功后自动关闭并同时刷新两边已购。
- 官方站点选择只决定「打开 DMM 官方网页」去哪里。FANZA 是否随统一 SSO 自动建立 Cookie 仍需真机验证；若提示未登录／年龄确认，请到对应官方网页完成。
- 登录 Cookie 使用 WebKit 持久默认存储，本应用不清 Cookie；过期时间由 DMM 服务端决定，应用不能延长。
- 语言、版本等真实设置保留；旧原型的无效演示开关已移除。

## 验证范围

- 已实际通过 Xcode 编译、IPA 结构／版本校验、静态与本地化检查、DMM TV／FANZA 响应规范化离线脚本测试。
- **未经助手亲自真机验证。** DMM TV 已购、双来源推荐／排行、统一登录 SSO、内嵌搜索切换均需要用户安装 v0.8.1 后确认线上实际表现。
- 原生标签筛选、原生继续加载／分页仍未完成。
