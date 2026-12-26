# polish-log
- 轮1（v2 三初稿）：环境无看图能力，未能逐屏目视；改用 design_lint check 文本体检。待用户选定后做≥2轮目视打磨（借浏览器截图给用户看）。
- 上轮 v1 三方向被用户全否（暖纸衬线/浅色默认/紫渐变玻璃），已记入品味档案；v2 避开这些家族。
- v3 轮1：修唱片溢出/配色格渲染/封面质感；轮2：验证深浅预置。目视截图见 previews/v3-*.jpg。
- 深化轮：P0 全页面原型（列表/搜索/歌手/分类/歌单/收藏/最近/我的/播放/歌词/队列/设置/空/加载/错误）目视验收；修 .sk 无效CSS。预览 design-system/previews/。
- 2026-12-25（v1.4.0 搜索与反馈重构）：按维护者两张标注截图修改 `prototype.html` 并同步 DESIGN/PAGES/UX/FLOWS/MOTION/A11Y/IMPLEMENTATION-HANDOFF/approved 与 tokens（新增 `radius.search: 16px`）。
  - 工具方法：调用 ui-ux-pro-max 检索吸顶遮挡（固定/吸顶导航不得遮挡内容，需留白补偿）、Chips 横向溢出与标签保留、触控热区 ≥48dp 与 reduced-motion 规则；ui-radar 查 UIZZE 免费目录时两次仅返回 App 级条目（无屏幕级截图且目录仅 iOS/Web），按 skill 规则停止检索，未编造 Apple Music 截图细节，仅参考其公开的搜索范围筛选与吸顶模式。
  - 原型自检（无头 Chrome + CDP，`file://` 直接打开 `prototype.html`，视口 1264×1200，非真机）：最终 42 项布局/交互/状态断言 42/42 通过，运行期异常 0；吸顶后搜索头与滚动口顶边差值 0px、底色不透明，圆角安全区内顶缘与底缘 `elementFromPoint` 采样全部命中 `.search-wrap`（早前边角未命中项已证实为探针落在手机外框 32px 圆角弧线之外）。封面律动像素差分：播放态 360ms 间隔有变化像素（818 px），暂停态 0 像素变化，减少动态 0 像素变化。遮罩白柱最不利对比度 4.54:1。
  - 产物：`previews/` 更新 `library.jpg`（改为手机机身裁剪 2x 高清图）、`player.jpg`、`settings.jpg`、`empty.jpg`，新增 `library-scrolled.jpg`、`search.jpg`、`song-menu.jpg`。`scripts/prototype_behavior_check.js` 含旧的 `queueUndo`/`notify` 断言，因超出 `docs/design` 授权范围未改，后续授权代码同步时需一并更新。
