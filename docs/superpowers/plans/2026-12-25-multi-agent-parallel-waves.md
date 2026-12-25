# 多 Agent 并行开发波次计划（M2 首批候选）

> **For agentic workers:** REQUIRED SUB-SKILL: subagent-driven-development 或 executing-plans；并行隔离、所有权与集成规则以 [MULTI-AGENT-WORKFLOW.md](../../eng/MULTI-AGENT-WORKFLOW.md) 为准。Steps 用 checkbox（`- [ ]`）跟踪。
> **状态：review。** 维护者批准范围与各包设计前，不派发实现任务。候选来源 FUTURE-PAGES.md 本身是 proposed，不代表已批准排期。

**Goal:** 在 M1.1 验收后的基线上，以“串行地基 → 三包并行 → 串行集成”交付 M2 首批候选：歌词视图、专辑元数据与封面、外观与语言设置。

**Architecture:** 控制者独占共享区（数据库/路由/DI/原生桥/依赖）；W0 先交付暗色 Tokens 与多语言框架并冻结接口；W1 三个实现者在独立 worktree 中按不相交文件所有权并行；控制者串行集成并跑全量门禁。

**Tech Stack:** Flutter/Dart、Riverpod、go_router、Drift；既有 Kotlin MediaStore 扫描桥与 MetadataReader；just_audio 播放栈不变。

**Spec:** [FUTURE-PAGES.md](../../product/FUTURE-PAGES.md)（候选与待设计项）、[ARCHITECTURE.md](../../arch/ARCHITECTURE.md)、[API.yaml](../../arch/API.yaml)、[IMPLEMENTATION-HANDOFF.md](../../design/IMPLEMENTATION-HANDOFF.md)。

## Global Constraints

- feature-first：`features/<feature>/{data,domain?,ui}`；UI → 可选 domain → Repository → Drift/平台适配，只允许相邻层依赖。
- Repository 是数据单一事实来源与唯一写入口；collections 写队列只经 player QueueService、写分类只经 library ClassificationService。
- 全应用无 Toast/Snackbar；反馈内嵌于操作附近；撤销只回退最后一项。
- Drift schemaVersion 变更必须有迁移计划与迁移测试；生成文件不手改，build_runner 失败即阻断。
- 360/390/480dp 竖屏、2.0× 字体、48dp 触控、TalkBack、系统减少动态是验收要求。
- 单浅色中文是 P0 现状；暗色/英文仅在本计划 W0 获批后引入，不提前散落。
- 不新增未批准依赖；新增依赖必须说明必要性、替代方案与兼容验证。
- 不合并 main、不打 tag、不正式分发，直到维护者明确批准；提交即 push 按全局授权。
- 任何通过声明附实际命令输出与退出码；未执行标未测。

## Review Focus

- 无歌词、损坏 LRC、乱序时间戳、超长歌词行：歌词视图不崩、有占位与降级（W1-LYR 测试钉住）。
- 无 album 标签、合辑 albumArtist 不一致、同名专辑不同歌手：专辑聚合不串、不丢曲（W1-ALB 测试钉住）。
- 语言切换时正在播放：播放不中断、界面字符串即时更新、语义标签同步（W0/W1-SET 测试钉住）。
- 暗色下封面占位、内嵌反馈、进度条对比度达标（W0 测试钉住）。
- 含新偏好（主题/语言）的备份恢复到不含该偏好的旧版本：明确拒绝或兼容策略，不静默丢数据（W1-SET + 控制者集成测试钉住）。

## 前置门槛（不满足不派发）

| 门槛 | 内容 | 判定 |
|---|---|---|
| G0 | 维护者完成 M1.1 三分钟 dogfood 清单并反馈通过 | STATUS.md / HANDOFF.md |
| G1 | 维护者批准本计划与首批包范围（可只批准部分包） | 维护者明确回复 |
| G2 | 各包设计稿获批：歌词交互（来源优先级/字号/热区/手动滚动恢复）、暗色对比度与语言切换策略、专辑入口形态 | 对应设计文档 approved |

- main 是否解冻单独决定。未解冻时集成分支用 `integration/m2-wave1`（自 `feat/task-7-release-candidate` 切出）；M1.1 若再落修复，控制者负责把基线合入各 worktree。
- 台账与简报目录：`.superpowers/sdd/2026-12-25-multi-agent-parallel-waves/`（progress.md、<包号>-brief.md、<包号>-report.md、diff 文件）。

---

## Wave 0 — 串行地基（1 个实现者 + 控制者串行插槽）

### W0 暗色 Tokens 与多语言框架

**Files:**
- Modify: `app/lib/core/theme/app_theme.dart`（暗色 ThemeExtension 与语义 Tokens）
- Create: `app/lib/l10n/app_en.arb`、`app/lib/l10n/app_zh.arb`（ARB 权威源；生成文件由控制者跑 build_runner）
- Modify: `app/lib/l10n/app_localizations*.dart` 的接入方式、`app/lib/app.dart`（locale/themeMode 监听）
- Modify: `app/lib/shared/widgets/**` 中散落颜色收敛到 Tokens（仅颜色引用，不改行为）
- Modify: `app/lib/features/settings/data/**`（themeMode/locale 偏好持久化接口）
- Test: `app/test/core/theme_test.dart`、`app/test/l10n/locale_switch_test.dart`
- 禁改：各 feature 的 ui 业务逻辑、android/、core/database schema（偏好若需新表，提需求给控制者）

**Interfaces:**
- Produces: `AppTheme.light` / `AppTheme.dark`；`themeModeProvider`、`localeProvider`（设置读写）；`AppLocalizations` 全量字符串入口。W1 各包只消费这些接口。
- Consumes: 既有 settings Repository、备份 codec 的偏好序列化位（新偏好键名在此定死，供 W1-SET 与备份兼容测试使用）。

- [ ] Step 0: G2 设计稿（暗色对比度、默认语言是否跟随系统、切换是否立即生效）获维护者批准。
- [ ] Step 1: 写失败测试——暗色 Tokens 对比度断言；locale 切换时播放不中断（fake 播放网关断言无 stop/reload 调用）；偏好持久化往返。运行确认失败原因正确。
- [ ] Step 2: 最小实现使测试通过；全量字符串提取按 feature 分批提交，每批跑相关 widget 测试。
- [ ] Step 3: `dart format .`、`flutter analyze`、`dart run build_runner build`、全量 `flutter test`；保存输出与退出码到报告。
- [ ] Step 4: 提交并 push；控制者复核通过后冻结 theme/l10n 接口，记台账。

### S1 控制者串行插槽：原生 MetadataReader 专辑标签

- 范围：`android/` MetadataReader 增加 album/albumArtist/discNumber 等 rawTag 读取与 MethodChannel 字段；`app/lib/features/library/data/library_platform_gateway.dart` 的通道模型同步。
- 与 W0 并行不冲突（android/ 归控制者，W0 不碰）；先于 W1-ALB 集成完成。
- 门禁：原生单测 + 通道契约测试；真机抽样验证标签读取（含无标签/合辑样本）。

---

## Wave 1 — 三包并行（互不相交，同时派发）

> 基线要求：W0 与 S1 先合入集成分支；W1 三个 worktree 自集成分支当前 HEAD 切出（`git worktree add ..\lmp-w1-<slug> -b feat/w1-<slug> integration/m2-wave1`），确保消费到 W0 冻结接口与 S1 通道字段。此后基线若再前进，由控制者统一合入各 worktree。

### W1-LYR 歌词视图（features/player）

**Files:**
- Create: `app/lib/features/player/data/lyrics_repository.dart`（内嵌歌词/外部 LRC 读取与本地匹配）、`app/lib/features/player/domain/lyric_line.dart`（LRC 解析、时间轴，纯 Dart）
- Create: `app/lib/features/player/ui/lyrics_view.dart`（滚动歌词、字号档位、手动滚动与恢复跟随）
- Modify: `app/lib/features/player/ui/player_page.dart`（唱片区域点击切换封面/歌词双状态）
- Test: `app/test/player/lyrics_parse_test.dart`、`app/test/player/lyrics_view_test.dart`
- 禁改：shared/**、core/**、其它 feature；播放引擎接口只读消费。

**Interfaces:**
- Consumes: 既有 `playbackEngineProvider` 的位置 Stream 与当前曲目 ID；W0 的 Tokens 与 l10n。
- Produces: `LyricsRepository.watchLyrics(trackId)`、`LyricTimeline`（解析结果与当前行索引）；不改播放行为。

- [ ] Step 0: G2 歌词交互设计获批（来源优先级、字号档位、热区、手动滚动恢复、无歌词提示）。
- [ ] Step 1: 失败测试——标准/乱序/重复时间戳 LRC 解析；损坏与无歌词降级；超长行不溢出；手动滚动后 N 秒恢复跟随；减少动态下无位移动效。
- [ ] Step 2: 实现解析与视图；播放页切换不改变固定三键与进度控制。
- [ ] Step 3: format/analyze/相关测试全绿；真机验证一首带 LRC 样本的同步滚动（未测标未测）。
- [ ] Step 4: 提交 push，写报告。

### W1-ALB 专辑元数据与封面（features/library）

**Files:**
- Modify: `app/lib/features/library/data/library_models.dart`、`library_repository.dart`、`browse_repository.dart`（album/albumArtist 聚合与封面关联）
- Create: `app/lib/features/library/data/album_artwork_repository.dart`（内嵌/本地关联封面读取与按尺寸缓存）
- Modify: `app/lib/features/library/ui/track_info_page.dart`（展示专辑字段；专辑列表/详情页是否新增以 G2 批准为准，未批不建页面）
- Test: `app/test/library/album_grouping_test.dart`、`app/test/library/album_artwork_test.dart`
- 禁改：android/（S1 已交付通道字段，只消费）、core/database schema（需新列提需求给控制者）、其它 feature。

**Interfaces:**
- Consumes: S1 交付的 rawTag 通道字段；既有封面缓存约定。
- Produces: 专辑聚合查询（稳定 albumKey，合辑按 albumArtist 归并规则以设计稿为准）、`AlbumArtworkRepository`。

- [ ] Step 0: G2 专辑入口形态与合辑归并规则获批。
- [ ] Step 1: 失败测试——无 album 标签归“未知专辑”；同名专辑不同歌手不串；合辑 albumArtist 规则；重扫不丢已有收藏/分类引用；无封面占位不改变行高。
- [ ] Step 2: 实现聚合与封面管道；扫描去重规则不回退（identityKey/primaryFileId 不变）。
- [ ] Step 3: format/analyze/相关测试全绿；真机抽样（含合辑样本）未测标未测。
- [ ] Step 4: 提交 push，写报告。

### W1-SET 外观与语言设置子页（features/settings）

**Files:**
- Create: `app/lib/features/settings/ui/appearance_page.dart`（主题：浅色/暗色/跟随系统；语言：中文/English）
- Modify: `app/lib/features/settings/ui/settings_page.dart`（“外观”行改为导航入口）、`app/lib/features/settings/data/**`（偏好读写实现 W0 接口）
- Test: `app/test/settings/appearance_page_test.dart`、`app/test/settings/preferences_backup_test.dart`
- 禁改：core/theme 与 l10n 接口（W0 已冻结）、backup codec（备份兼容由控制者集成时统一验证；需改 codec 提需求）。

**Interfaces:**
- Consumes: W0 的 `themeModeProvider`/`localeProvider` 与偏好键名；既有路由注册由控制者接线。
- Produces: 外观子页与偏好持久化实现；新偏好进备份的序列化样本（供集成测试）。

- [ ] Step 0: G2 语言策略获批（默认跟随系统与否、切换立即生效）。
- [ ] Step 1: 失败测试——三态主题与两语言切换即时生效；切换时播放不中断；偏好重启后保留；含新偏好的备份恢复往返；旧版本备份恢复到新版本的兼容断言。
- [ ] Step 2: 实现子页与持久化；设置页仍只含外观→备份→关于，不新增其它入口。
- [ ] Step 3: format/analyze/相关测试全绿；360/480dp 与 2.0× 字体 widget 验证。
- [ ] Step 4: 提交 push，写报告。

---

## Wave 2 — 串行集成与验收（控制者 + 独立终审）

- [ ] 按 W0 → S1 →（LYR/ALB/SET 按完成序）合入 `integration/m2-wave1`；每合入一包跑全量 Flutter + 原生测试。
- [ ] 跨包接缝抽查：路由注册、Provider 接线、暗色下三页与播放页、语言切换后语义标签、备份含新偏好的恢复/回滚。
- [ ] 全量门禁：analyze、lintDebug/lintRelease、release 构建、CI 全绿；真机矩阵按 TEST-PLAN.md §5 执行或标未测。
- [ ] 独立 whole-branch 复核（最强可用模型）；Critical/Important 清零或经维护者裁决。
- [ ] 文档同步：INDEX/STATUS/HANDOFF、CHANGES、BUGS、证据 MANIFEST；调试残留清理。
- [ ] 维护者验收；合并 main 与打 tag 仍单独等待批准。

## 待决策池（不派发、不排期）

- 歌手头像：本地图片来源未确认前不承诺自动补全（FUTURE-PAGES §3）。
- 文件夹浏览、M3U、完整队列管理、EQ：ROADMAP M2 后排，另行立项。
- 专辑列表/详情页：若 G2 未批准页面形态，W1-ALB 只交付元数据与封面管道。

## 执行交接

- 台账：`.superpowers/sdd/2026-12-25-multi-agent-parallel-waves/progress.md`（首行 `# SDD ledger — plan: docs/superpowers/plans/2026-12-25-multi-agent-parallel-waves.md`）。
- 派发示例（同一消息内并行）：W1-LYR / W1-ALB / W1-SET 各一个 subagent，派发词 = 一句定位 + brief 路径 + 上游接口 + 报告路径；显式指定模型。
- 维护者批准范围后选择执行方式：**控制者派 subagent 并行（推荐，按本计划）** 或 单会话顺序执行（退回 AGENT-WORKFLOW.md）。