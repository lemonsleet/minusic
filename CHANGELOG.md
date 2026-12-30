# Changelog
格式 Keep-a-Changelog；版本 SemVer。
## [Unreleased]
### Fixed
- exact-head CI 收口：最终提交 `606c80c` 远端 CI run `52714375414` `success`（`head_sha` 一致），同 commit release APK 已装小米 12 Pro，纯物理点按冷/热态 10/10 首点进播放页。
- P0 UX 批次（分支 `fix/p0-ux-batch-2026-12-30`，2026-12-30）：首页 `Minusic`+右上设置、去排序/计数/时长行；Tabbar 不随键盘上弹、来源页隐藏小唱片、歌手/专辑底部净空、非黑待机小唱片与四态起播；通知条下移 64dp/5s 自关/左右横滑；播放页单颗 56dp 播放键四键平行无背景、下箭头与下拉关闭、唱臂落盘切下一曲（支点 352,214）；配色联动页面背景、英文 4×2 全名与横滑过渡卡、44dp 滑动分段、BottomSheet 去右上叉号且 `opaqueSurface`；多语言改 `app_en.arb` 模板（默认仍跟随系统、未知语言回退英文）；Lucide 图标并入 `MinusicIcons` 零 `Icons.*`；新增 `player_open_route.dart` 分支 Navigator 直压栈与路由刷新抑制根治小唱片进页偶发失效（BUG-039~050）。门禁：format/analyze/全量 688 测试/原生单测/设计校验全过；小米 12 Pro（Android 15，0.2.0+9）真机实测通过。
- 补1处（同分支，基线远端 `46b59a5`）：设置主页播放体验备注在自动歌词开时追加待接入（中「自动歌词开（待接入）」/英「Auto lyrics on (pending)」，DESIGN 同步），补中英 widget 断言；本地 analyze No issues、全量 test 478/478、validate_design PASSED；真机未测。
- Lily 打回 6 条修复（同分支，基线 `3328adb`）：①七色按 tokens.json 落 soft/dark-soft/dark-fg/aux/ink（AppColors accentAux/accentInk、浅色 text=ink、圆点主辅渐变、玻璃渐变用 aux，soft 精确、fg 按对比≥4.5 微调）；②自动播放 one-shot listen await 设置首帧（2s 超时回退不挂死）+ provider 测试（延迟首帧/关/不重复）；③分区标签改「材质/配色」；④拟态选中卡保留主色描边；⑤节奏融合卡灰显+「待接入」角标、设置主页备注追加待接入；⑥CI 口径更正：上轮 exact-head CI 指功能提交 `f914398` run 52475900200，其后文档提交 `3328adb` 不冒充 exact-head 证据。TODO 记录：过渡引擎/歌词获取/唱片底噪/节奏融合 DSP 仍待接入（UI 已标注），tabbar/唱臂不在本批。本地 analyze No issues、全量 test 476/476、validate_design PASSED；真机未测。
- Lily 复审测试覆盖补强（分支 `fix/main-health-2026-12-28`，未合并 main，真机未测）：代码 6 条已通过，只补测试——迟到 pause 用例先完成 pause 再放 gated play 并断言 settle 补 pause；排队 discard 经 play/pause retag 后 restored 成功（恢复 gated）；入源 loading 中失效且 load 成功不 commit、报 decode_failed；discard 排队期间 explicit play 恢复后照常续播。本地 analyze No issues、全量 test 464/464、validate_design PASSED。P2-2 workflow 仍未推送（无 workflows 权限）。
- Lily 复审打回 6 条并发残留（分支 `fix/main-health-2026-12-28`，未合并 main，真机未测）：discard 所有权改 committed-source 身份，play/pause/seek/retag 不再使排队 discard 假 superseded 留错源可播，invalidate/load-restore 清 previous、仅 restored/cleared retag；失效后排队 load 普通失败以 invalidation 类型包原错误上报 decode_failed、toggle 真重载；loading/commit 窗口失效事件只记标记由 load 结果统一发，不闪 error 不被丢；gated play 在失效/迟到 pause 后落地由 settle 清理补 pause；superseded discard 不覆盖新 play/pause 意图；explicit-play 计数入队捕获，排队期间显式 play 恢复后照常续播。本地 analyze No issues、全量 test 460/460、validate_design PASSED。P2-2 workflow 仍未推送（无 workflows 权限），P2-3/Toast 撤销口径待裁决。
- Lily 最终复审打回 4 条（分支 `fix/main-health-2026-12-28`，未合并 main，真机未测）：源所有权与 transport 代次分离，play/pause/拔耳机介入恢复不再绕过错源失效、并发已启动错源必停播，更新 load 在 loadChain 排队且失败不复活 discard 源；加载/起播与恢复双重失败失效停播并以 distinct exception 传控制器，改报 `decode_failed`+error+需重载、不再误发 restored-paused toast，恢复超时迟到落地不自动续播，discard 区分 restored/cleared/superseded/恢复失败；源失效发 failure 事件，控制器置 error 且 toggle 重载重试；补真播放恢复失败与恢复成功后起播失败源仍有效测试。P2-2 workflow 仍未推送（无 workflows 权限）。
- Lily 小修复审打回 3 条（分支 `fix/main-health-2026-12-28`，未合并 main，真机未测）：discard 恢复源走加载超时，挂死不再堵死 loadChain，超时/失败显式抛错并失效源、迟到落地恢复新源或 pause；迟到恢复的恢复源失败（播放/暂停态）失效错源，后续 play 不再播错源，恢复后起播失败则源仍有效；schema.sql 与 DATA.md 索引清单补 `idx_tracks_identity`；beforeOpen 幂等补建索引治存量 v10 库。P2-2 workflow 仍未推送（无 workflows 权限）。点歌加载/起播失败后恢复上一首并停在暂停态、不自动续播，toast 提示「起播失败，已恢复上一首并暂停」（简/英/繁同步，error code 映射文案不再裸露）。
- Lily 复审小修批 B1/B2/A1–A6/V1–V3（分支 `fix/main-health-2026-12-28`，未合并 main，真机未测）：play 超时/失败后清理且迟到起播不翻回状态；加载超时移 gateway 层、迟到落地恢复期望源或 pause；迁移回填 primary 申领者优先、identity 唯一才链接，union-find 不传递合并多份 available 副本，survivor/收养确定性排序，v10/onCreate 补建三索引；备份引用两路并集判歧义、restore 检查含 trackMetadata；添加歌曲行尾 playlist_add 图标与正确 semantics、面板分页 loadMore；schema.sql/DATA.md/FLOWS.md 残留与坏 SQL 修正。本地 format（生成文件除外）0 changed、analyze No issues、全量 test 424/424、`validate_design.py` PASSED。P2-2 workflow 仍未推送（无 workflows 权限），P2-3 仅升级路径，Toast 撤销口径待 lemon 裁决。
- v1.13 补做 + Lily 打回修复（分支 `fix/main-health-2026-12-28`，未合并 main，真机未测）：分类/流派整体移除（页面/路由/搜索范围/入口/歌曲菜单/批量操作/备份文案/数据模型与原生 genre 读取；Drift schema v10 删除 genre 五表、identity_key 去唯一约束，同内容双副本为两条 track；旧备份 genreOverrides 段导入忽略、新备份不再写，旧内容身份 trackId 按 identity_key 解析）；歌单内嵌我的页（四卡+歌单列表区、零歌单空态与新建 CTA、详情顶栏返回/搜索/更多、更多面板改名/添加歌曲/删除、歌单内搜索与添加歌曲面板）。打回修复：播放起播语义（等 playingStream 首个 true+超时，不再 await play() 完成）、非 crossfade 起播后代次复查、rebase 不复活已消费手动条目、起播/加载超时；哈希去重不合并可用双副本、合并 scanned 原值取新鲜 donor、恢复不损坏 scanned=null 手动编辑、裂曲多候选合并；警告态保留撤销重试、搜索入口传滚动 offset。契约文档（PRD/REQUIREMENTS/PAGES/DESIGN/FLOWS/UX/A11Y/DATA/ARCH/API）与 `validate_design.py` 同步至 v1.13 并实跑通过；本地 format 0 changed、analyze No issues、全量 test 410/410。P2-2 workflow 改动仍未推送（无 workflows 权限），P2-3 仅保留升级路径。
- 分支 `batch-b-playback`（本地提交，未推送/未合并 main，待 Lily review；真机未测）：播放 P0 竞态修复——底层 `play()` 等待真正起播并显式上报失败，gateway 代次过期改为显式失败，`_needsAudioLoad` 成功起播后才清除，seek/切模式与加载/切歌代次解耦（loading 中 seek 作用于新曲），discard 恢复被过期加载替换的旧源，点歌来源失败不污染当前曲 requestId（旧曲进度/自动切歌不失灵），`restore()` 预载音源写 MediaItem 且片尾位置归零，起播前检查 deviceLost 防拔耳机外放，duck 中断只降音量不暂停。队列边界——手动曲为当前时切回非随机模式来源游标正确重映射，「下一首播放」连点按调用顺序串行不因异步查询颠倒，`undoQueueEdit` 只撤销最近一次队列编辑（保留该 API）。补竞态单测（恢复后连点、loading 中 seek/切模式、切歌时拔耳机等）。
- main 健康批次 D（本地 `batch-d-ui`，未推送/未合并，真机未测）：版本升 `0.2.0+8`；恢复被 `-s ours` 冲掉的搜索页（OverflowBox 防键盘漂移、onDrag 收键盘、吸顶搜索框、6 范围 Chips、歌单分支、多选 PopScope、清除 tooltip）；UndoFeedback 文档流横幅改根 Overlay 消息/重要提示；页面转场 180ms 淡入淡出+reduced-motion、`/player` 按最近分支重定向、小唱片飞行看门狗、设置页底栏 140ms 淡出、全库起播 TOCTOU 重检；业务页裸 ListTile/Checkbox/Radio 与原生 AlertDialog 清零（契约行/Dialog），歌手页 120dp 圆图 2 列网格、分类四宫格卡恢复数据；AppColors 补 danger、dark accentFg 对齐 DESIGN；riverpod_lint 3.x 真启用；CI format 改纯检查且生成代码须与提交一致（注：该 workflow 改动因 GitHub App 无 workflows 权限未推送，远端 CI 仍旧版，待维护者手动应用）。Android 构建链弃用警告未修，升级路径与风险见批次 D 报告。
- 批次 A 数据层 P0（本地分支 `batch-a-data`，基线 `d2f580d`，待集成到 `fix/main-health-2026-12-28` 供 review，未合并 main）：① 扫描歌手 id 不再拼单曲哈希，改规范化歌手名聚合；② track 改独立稳定 ID，重扫经 `audio_files.id/track_id` 定位已有曲目并更新 `identity_key`，外部改标签不裂曲；③ Drift schema v9（`audio_files.track_id`、`tracks.scanned_*` 标签原值）一次性合并存量拆分歌手/裂曲并迁移收藏、歌单、分类、历史、歌词与播放快照引用；④ 清空歌手恢复标签原值（编辑页新增「恢复标签歌手」入口），歌词三态（未传不改/空串清空/文本更新）；⑤ 备份纳入手动标题/歌手/专辑与歌词，`appSchemaVersion` 对齐 DB 9 并接受 7–9 兼容区间，旧备份恢复保留当前编辑；⑥ DB 防降级守卫与提示页。验证：`dart format` 0 changed、`flutter analyze` 0 issues、`flutter test` **382/382**；`validate_design.py` 仍为基线既有 6 项 prototype 失败（与本批无关）。未真机验证。
### Added
- 我的页+设置页定版实现（分支 `feat/mine-settings-2026-12-29`，基线 `052fea9`，Lily 复审通过并合并 main，真机未测）：设置主页个性化与语言（外观备注+圆点、语言跟随系统/中文/English 无繁体）→播放体验入口（备注当前过渡）→数据与备份→关于；外观子页主题跟随系统默认、材质三卡、七套中国色+自定义 24 色段、跟随壁纸开关；播放体验子页通用三项（自动播放/跳过错误已接线、自动歌词地址与令牌填写，令牌不进备份）、过渡五项默认自然衔接（节奏融合标注待拍板暂未生效）、音效播放淡入淡出与唱片底噪（标注暂未生效），开关关滑杆不占高度。旧五色近似映射、旧繁体迁移中文。我的页 v1.13 四卡+歌单内嵌核对无缺口。tabbar/播放页唱臂不在本批。
- main 健康修复集成（分支 `fix/main-health-2026-12-28`，已推送待 Lily review，未合并 main）：四批（数据 P0/播放竞态/来源分类原生/UI 契约与 P2）集成后本地 format 0 changed、analyze No issues、全量 test 409/409，远端 CI 逐批 success（最终 run 52259060867）。真机未测；P2-2 workflow 改动因 GitHub App 权限未随快照推送，待补推。
- Tab 栏原型还原（`5637654`，已合入 main `d2f580d`）：按原型重写底栏三态——208×62dp R34 凹槽与三次贝塞尔肩弧底座、纯图标 24dp 线稿侧 Tab + 44×34 accent 胶囊、56dp 半圆外露小唱片（top -28dp）、r30.5 进度环（轨道 3.6 / 进度 2.6）、默认/拟态/玻璃明暗配色、仅播放时 24s 旋转、暂停/后台/减少动态冻结。首版实机反馈后修订：非播放页点小唱片——播放中只打开播放页不暂停；暂停/错误且已有当前歌曲先恢复播放再打开；无当前歌曲按当前模式从全部音乐起播再打开；播放页不再显示小唱片，改为 56dp 纯色 accent 播放/暂停按钮（无封面、无进度环）；新增 420ms 小唱片移动放大成为播放页大唱片的飞入过渡，原锚点同时变为纯色按钮，飞行期间真实大唱片隐藏，减少动态跳过飞行；返回暂不反向飞回。本地 `flutter analyze` 0 issues、`flutter test` 359/359、`validate_design.py` exit 0；首版 versionCode 5 已于 2026-12-27 20:06 在 Xiaomi 2201122C 安装并由维护者反馈；最终修订版 `0.2.0+7`（含小唱片上半圆命中区修复）已于 20:48 覆盖安装，真机验证暂停态点小唱片后 `AudioTrack state:started` 并进入播放页，底部原锚点为纯色 accent 按钮（截图 02）；飞入动画中间帧/减少动态/TalkBack 未逐项真机验证。
- 歌曲编辑与面板/播放页改造（`c8852a5`，已合入 main `d2f580d`）：全应用 BottomSheet 支持面板内容内下拉关闭并统一左图标右文字定制行；所有歌曲菜单与歌曲详情页新增「编辑歌曲」（Drift v8 持久化标题/歌手/专辑/歌词，重扫保留，支持粘贴歌词与 SAF 导入 `.lrc`/`.txt`）；重做歌曲详情页；播放页升级 305dp 级大黑胶与唱臂、歌名常规字重第一行/歌手第二行、进度区下沉贴近小唱片。通过 335 项 Flutter 测试、25 项原生单测、正式 release 构建及 Android 15 真机验收（详见 `docs/qa/reports/2026-12-27-sheet-song-edit-player.md`）。
- 弹窗系统设计 v1.12.0（仅设计包与原型，Flutter 未编码）：确认重要 Toast 顶部悬浮与消息 Toast 底部悬浮双通道（亮白暗深、零文档流占位），Dialog 明暗四套模板与焦点/键盘/异步失败契约；同步 `DESIGN.md`、`PAGES.md`、`MOTION.md`、`A11Y.md`、PRD/REQUIREMENTS 与 `validate_design.py`。原 2026-12-23 零 Toast 条款在设计层废止。
- v1.11.0「我的 + 设置」组实现与审查修复（原 `design/mine-settings-v111` 分支，已合并 `main`）：
  - 我的页 2-2-2-1 卡片布局（真实计数、同尺寸加载骨架与歌单卡叠放封面）。
  - 流派页按文件原始标签 `raw_tag_value` 原文聚合（与预设分类分离、多值各计一次、未标注置后、详情不受手动分类覆盖影响）。
  - 专辑列表圆图网格与 REQ-014 专辑沉浸详情（44% 头图、封面取色全屏渐变、按当前模式播放全部、0 选可进批量、加歌单/加入当前队列、页内独立搜索空词下方零内容）；流派详情复用去排序/去撤销横幅的简列表并附分类引导。
  - 设置 4 组卡片与「关于与第三方许可」原地展开；精确 `/settings` 隐藏底部控件，其余非根非播放页显示 `mode-fab` 小唱片与进度环。
  - 多语言跟随系统/简体中文/English/繁體中文（各 282 条文案，官方 `gen-l10n` 生成并增加 `zh-TW/HK/MO` locale 解析）。
  - 歌曲淡入淡出为起播淡入/暂停淡出音量包络（0.5–5.0 秒，开关记忆；修复关开关不停播、快速播放暂停竞态与断连长淡出防外放）。
  - 外观页含浅/深/跟随系统、默认/拟态/玻璃材质（材质 token 与共享卡片阴影/毛玻璃）、5 预置配色与跟随壁纸（`WallpaperColors` 经 Repository 读取与对比度归一，失败明确回退青瓷）；设置均存 `settings_entries` 随备份迁移。
  - 验证：本地 Flutter 3.50.4 实跑 `dart format` 0 changed、`flutter analyze` 0 issues、`flutter test` **314/314**、设计校验 `validate_design.py` 退出 0；GitHub CI [run 51945796505](https://github.com/lemonsleet/minusic/actions/runs/51945796505)（提交 `8e89aae`）**success**（含 `gen-l10n`、format 检查、analyze、测试、原生单测与 debug APK）。无真机安装验收，真机验收仍待维护者执行。
- 合并与工具链：M1 Task 1–7、M1.1、设计 v1.10.0 文档与 Flutter 3.50.4 / Dart 3.14.4 升级（Gradle 9.5.0 / AGP 9.3.1 / JDK 21、compileSdk 37）已全部合入 `main`；本地与远端仅保留 `main` 分支（其余历史分支于 2026-12-27 按维护者指令清理）。tag 与正式发布仍冻结。
- 项目级 Skills 治理：22 个 Flutter/Dart skill 收敛至 `.dsh/skills/`（18 个自全局迁入、4 个联网精选下载：flutter-improving-accessibility、flutter-animating-apps、flutter-performance、run-migration）；11 个不适用/冲突 skill 移出全局并归档（含需 Dart 3.13+ 的 dart-use-primary-constructors）；附 README 使用约定与 LICENSES 许可归属。
- M1.1 体验救火：非破坏扫描与缺失文件完成后对账、resume 不再自动全库重扫、在途扫描请求合并、点歌等待播放引擎并严格按当前列表顺序入队；首屏移除流派胶囊平铺，扫描/来源提示降噪。已构建 `0.2.0+4` 真机 dogfood 包，287 Flutter 测试与 33 原生单测通过。
- Task 6 精简设置与本地备份恢复：设置仅保留外观→本地备份与恢复→关于；SAF 导出/导入（32 MiB 上限、后台 I/O、单飞行选择器、宽松 MIME 过滤 + 严格格式校验）；恢复前一致快照安全备份、并发写比对与单事务回滚，缺失 trackId 拦截，权限请求标记与播放快照不随备份迁移；恢复后刷新用户数据 Provider 并在设置页一次性内嵌展示安全备份位置与待授权来源。经多轮独立复核修复全部 Critical/Important，255 Flutter 测试、原生单测、debug APK 与 CI 通过（真机矩阵留 Task 7）。
- Task 5 独立代码/设计复核：13 组 Important 已修复，包括重复歌单播放、来源对账安全、历史计时、分类/撤销竞态、稳定排序、多选返回、Provider 生命周期、长列表分页与批量反馈；205 Flutter 测试、analyze、原生单测及 debug APK 通过。
- Task 5 浏览、收藏、最近播放、完整歌单与来源恢复：歌手/分类/搜索、多值及手动分类、队列基本操作、scoped undo、失联引用保留；Drift v7 play_history/genre_overrides/genre_aliases 与迁移。180 Flutter 测试及 Android 15 collections 集成通过。
- Task 4 AppShell、固定三槽与播放页：208×62dp 底座、56dp 中央锚点、48dp 切歌、单模式循环、收藏撤销、加入歌单/歌曲信息、内嵌反馈、减少动态、360/390/480 与 2.0× 适配；独立复核 Critical/Important 已修复。
- Drift v5 favorites、v6 playlists/playlist_items 与逐步迁移；StartupController 统一权限启动与分支路由。
- Task 3 播放引擎、四态队列、后台媒体服务、通知/断连、Drift v4 快照恢复与真机测试入口；独立复核问题已修复。
- Task 3 真机验收（Android 15）全部通过：播放/切歌/恢复、坏源恢复、Home 后台、系统媒体控制、8 种格式、蓝牙耳机断连自动暂停与手动恢复；修复 BUG-005（just_audio_background 单实例，改为单播放器+失败恢复旧曲）。Task 3 完成。
- Task 2 权限四态、MediaStore/SAF、内容身份、元数据、Drift v3 曲库、keyset 分页及自动验证；真机门禁待 USB 安装授权。
- Task 2 完成：真实 SAF 导入、跨来源去重与冷启动通过；修复 SAF 恢复误取消（BUG-004）。
- 文档体系重组为 product/adr/design/arch/eng/qa/release。
- 设计系统深化稿（待审批）。
### Fixed
- main 健康修复批次 C（本地分支 `batch-c-library`，未推送/未合并）：来源状态拆分授权（revoked/removed）与对账结果（online/partial/offline 由文件可用性推导），单文件离线不再判整源不可用、单文件重扫不洗整源状态，removed/revoked 口径统一且恢复预览待授权不漏 removed；手动分类确认自动结果落库固化，unclassified 与预置流派互斥且未分类查询不混入已明确分类；原生 LibraryBridge 空 requestId 只回复一次、cancelled 集合任务结束清理、MediaStore RELATIVE_PATH 按 SDK>=29 分支（API 26–28 回退 _data 解析）。新增 Dart 回归测试与 LibraryBridgeRules 原生单测；工具链未就绪，自动验证待补跑（见 docs/HANDOFF.md）。
### Decided
- M0：Android 单平台/Flutter/签名APK/自动扫歌/时长过滤/浮动胶囊导航。

## [0.2.0] - 2026-12-25（发布候选）
### Added
- 本地完整媒体库播放体验（M1 Task 1–6）：MediaStore 扫描与 SAF 补充、跨来源去重、多值流派分类与手动分类、收藏/最近/歌单（支持重复项与撤销）、四态队列播放、后台与系统媒体控制、输出断连防外放、AppShell 固定三槽与播放页、浏览/搜索/分页、精简设置与本地备份安全恢复。
- 关于页通过 `AppVersionRepository`（MethodChannel `PackageInfo`）实时读取真实 `versionName+versionCode`，兼容 API 26 起并在异常时回退内置版本。
- 独立 release 签名配置与 fail-closed 构建门禁（禁止 release 回退 debug 签名）。

### Fixed
- 修复独立终审 Critical（`MainActivity.kt` 在 API 26–27 调用 `longVersionCode` 的 `NoSuchMethodError` 风险）与签名门禁字段/文件/任务覆盖 Important，以及 `TrackTile` 菜单按钮触控尺寸（48×48dp）、尾部文本溢出、`undo` 防重入、LIKE 通配符转义断言等。

### Verified
- 版本 `0.2.0+3` 作为发布候选：`0.2.0+2 → 0.2.0+3` 同证书覆盖升级数据保留与降级拒绝（`INSTALL_FAILED_VERSION_DOWNGRADE`）在 Xiaomi 2201122C（Android 15）通过；269 Flutter 测试、33 原生 XML 单测、lintDebug/lintRelease、release 构建与两轮独立复核（最终 Ready to release: Yes）通过。

## [0.1.0] - M0 探针
### Added
- 可行性探针：扫描/播放/后台/覆盖更新真机验证。