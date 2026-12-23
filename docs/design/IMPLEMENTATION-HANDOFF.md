---
id: DOC-DESIGN-IMPLEMENTATION
title: Android P0 设计到 Flutter 开发交接
status: review
owner: 项目维护者
version: 1.3.0
updated: 2026-12-23
supersedes: null
tags: [design, flutter, handoff, acceptance]
---

# Android P0 设计到 Flutter 开发交接

> 状态：设计包已补齐，**视觉定稿仍待维护者审批**。审批前不开始 Flutter 产品编码。本文件是唯一设计开发交接入口。

## 1. 阅读顺序与权威边界

1. [approved.md](approved.md)：哪些方向已获批准，哪些仍待审批。
2. [DESIGN.md](DESIGN.md)：Tokens、组件、适配与 Flutter 映射。
3. [PAGES.md](PAGES.md)：页面 ID、路由、操作、状态与返回行为。
4. [FLOWS.md](FLOWS.md)：五条主流程及异常分支。
5. [MOTION.md](MOTION.md) 与 [A11Y.md](A11Y.md)：专项行为和验收。
6. [UX.md](UX.md)：跨页状态和产品交互原则。
7. [prototype.html](prototype.html)：页面、状态与流程演示。

Tokens 以 [tokens.json](tokens.json) 为准，[tokens.css](tokens.css) 为原型镜像。旧 `exploration/`、`UX-desktop-baseline.md` 和旧歌词预览只作历史参考。

## 2. 不可自行改变的决定

- 精简 P0；专辑、文件夹、歌词、完整队列管理、M3U、深色模式后置且不留空入口。
- 208dp 固定三槽底座，无迷你栏；56dp 中央按钮上凸 8dp、唱片 24 秒一圈持续旋转。详情页为首页/播放暂停，播放页为 48dp 纯图标上一首/56dp 播放暂停/48dp 纯图标下一首，三键水平排列、垂直中心对齐。
- 启动即请求权限，同意立即扫描全部音频，拒绝才显示首次使用页；设置仅外观→本地备份与恢复→关于。无 30 秒过滤、后台播放和减少动态开关，来源异常从失败摘要或歌曲信息进入。
- 360–480dp 手机竖屏，覆盖系统大字体与 2.0× 压力测试。
- 多值流派允许多类归属；手动分类支持多选；分类计数按每类去重歌曲数。
- 保留下一首播放/添加到队列及操作附近内嵌反馈和撤销；全应用不使用 Toast/Snackbar，不提供队列页面。
- 本地备份包含收藏、歌单、手动分类、最近播放和设置；恢复为整包替换，先差异预览并成功安全备份，失败回滚。

## 3. 页面与原型完成矩阵

| 页面 ID | 路由 | 文档 | 原型 |
| --- | --- | --- | --- |
| PAGE-ONBOARDING | `/onboarding` | 已定义 | 可演示 |
| PAGE-LIBRARY | `/library` | 已定义 | 可演示 |
| PAGE-ARTISTS | `/artists` | 已定义 | 可演示 |
| PAGE-ARTIST-DETAIL | `/artists/:artistId` | 已定义 | 可演示 |
| PAGE-GENRES | `/genres` | 已定义 | 可演示 |
| PAGE-GENRE-DETAIL | `/genres/:genreId` | 已定义 | 可演示 |
| PAGE-SEARCH | `/search` | 已定义 | 可演示 |
| PAGE-MINE | `/mine` | 已定义 | 可演示 |
| PAGE-FAVORITES | `/favorites` | 已定义 | 可演示 |
| PAGE-RECENT | `/recent` | 已定义 | 可演示 |
| PAGE-PLAYLISTS | `/playlists` | 已定义 | 可演示 |
| PAGE-PLAYLIST-DETAIL | `/playlists/:playlistId` | 已定义 | 可演示 |
| PAGE-PLAYER | `/player` | 已定义 | 可演示 |
| PAGE-TRACK-INFO | `/tracks/:trackId` | 已定义 | 可演示 |
| PAGE-SETTINGS | `/settings` | 已定义 | 可演示 |
| PAGE-SOURCES | `/sources` | 已定义 | 可演示 |
| PAGE-BACKUP | `/settings/backup` | 已定义 | 可演示 |
| PAGE-RESTORE | `/settings/restore` | 已定义 | 可演示 |

## 4. 原型使用

- 直接用支持 JavaScript 的现代浏览器打开 `prototype.html`，或在项目根目录运行 `python -m http.server 8765 --bind 127.0.0.1` 后访问 `http://127.0.0.1:8765/docs/design/prototype.html`。
- 左侧选择 18 个页面；顶部选择五条流程；状态下拉切换空/加载/错误/离线；另有 360dp、2.0× 字体和减少动态开关。
- 歌曲更多、多选、分类、加入歌单、确认对话框和恢复步骤均可点击。
- 原型是视觉交互演示，**不执行真实音频、文件或备份操作**，不能作为 Android 真机证据。

## 5. 设计资产与 Flutter 映射

- 色彩、字体、间距、圆角和阴影：`tokens.json` → `ThemeExtension`，页面禁止散落色值。
- 图标：原型内为 SVG 语义示意；实现时按 DESIGN 的名称清单整理到 `assets/icons/`，不锁定具体图标包。
- 封面：原型为匿名 SVG 演示；实现时读取真实封面，44dp 列表尺寸和播放页圆形裁切，缺失保持占位。
- 导航：自定义 `FloatingNavBar`，处理系统 `viewPadding`、内容底部留白与播放快照；固定三槽跨路由保持同一 widget/布局锚点，详情页中央播放暂停，播放页不重复创建切歌或主播放按钮。
- 路由：使用 PAGES 稳定路径；路由参数由实际稳定 ID 提供，不使用数组下标作身份。
- 列表：虚拟化、按尺寸缓存、离屏取消；状态规则由领域层提供，UI 不自行推断。
- 动效与无障碍：共享同一状态机的正常/reduced-motion 分支，TalkBack 与字体测试进入验收。

## 6. 当前预览

- [音乐库](previews/library.jpg)
- [正在播放](previews/player.jpg)
- [设置](previews/settings.jpg)
- [空状态](previews/empty.jpg)

## 7. 验证与开工门禁

- 文档一致性：项目根目录运行 `python scripts/validate_design.py`，须退出 0。
- 已有验证记录：[2026-12-23 设计原型验证](../qa/reports/2026-12-23-design-prototype.md)；[2026-12-23 紧凑导航与原位播放控制验证](../qa/reports/2026-12-23-compact-persistent-player-nav.md)；[2026-12-23 上下文底部控制与无 Toast 播放页验证](../qa/reports/2026-12-23-contextual-player-controls.md)；[2026-12-23 播放区、启动与设置精简验证](../qa/reports/2026-12-23-player-density-startup-settings.md)。
- 开工前：维护者明确批准本设计包；随后按 `docs/eng/PLAN.md` 和测试策略实施。
- 实现验收：页面矩阵逐项对照，五条流程、异常分支、360/390/480dp、系统大字体、2.0×、TalkBack、reduced-motion 均有证据。
- 仍需真机验证：扫描、权限、格式、播放、后台、设备断连、覆盖更新和备份恢复。未完成前不得标为已支持。
