# AGENTS.md — 本地音乐播放器项目协作规范

> 本文件是 Agent 工作约定。产品以 docs/product/PRD.md 为准，视觉以 docs/design/IMPLEMENTATION-HANDOFF.md 为准，技术以 docs/arch/ARCHITECTURE.md 为准，任务与验收以 docs/eng/PLAN.md、TEST-PLAN.md 为准。

## 1. 当前项目与首发边界

本项目是 Android 本地音乐播放器，目标是简约、稳定、流畅且可持续演进。M1 Task 1–7 与 M1.1 体验救火已完成，正等待维护者真机 dogfood 反馈；合并 main 与发布冻结中。`m0-android-probe` 仅提供验证经验，不直接扩成产品。

### 1.1 当前 Android P0

- 启动即请求音频权限；同意立即扫描全部共享音频，拒绝才显示首次使用与权限页，支持手动 SAF 补充。
- 歌曲、歌手、分类、流派（原始标签只读）、专辑浏览与搜索；收藏、最近播放、歌单、多类归属、来源异常与恢复。
- 播放/暂停、上一首/下一首、定位、顺序/随机/列表循环/单曲循环、后台与系统媒体控制。
- 分组设置：个性化与语言（外观、多语言）→播放体验（歌曲淡入淡出）→数据与备份（本地备份与恢复）→关于（关于与第三方许可原地展开）；备份含收藏、歌单、手动分类、最近与设置（含外观/材质/配色、淡入淡出与多语言），支持恢复预览、安全备份、整包替换与回滚。
- 浅色/深色/跟随系统与多语言（跟随系统/简/英/繁）、360–480dp 竖屏、底部控制三态目标（首页/我的 Tab 栏，其他非设置页仅小唱片与进度环，设置页无底部控件）、弹窗按 v1.12 设计（轻操作原地反馈、顶部重要/底部消息 Toast 浮层、无撤销横幅）、系统减少动态。当前落地进度以 docs/STATUS.md 与 IMPLEMENTATION-HANDOFF.md 为准。

### 1.2 后置功能

歌词、歌手头像、完整队列管理页、文件夹浏览、M3U、EQ、双路交叉淡化等按 docs/product/FUTURE-PAGES.md 和 ROADMAP 后排期，不在 P0 留空入口，不擅自提前实现。暗色、多语言、外观材质配色、专辑与流派浏览、歌曲淡入淡出已于 v1.11.0（2026-12-26）纳入首发 P0，不再属后置。

## 2. 权威文档与接续

开始任何工作前先阅读 docs/INDEX.md、STATUS.md、HANDOFF.md，再按任务读取：

- 产品与范围：docs/product/PRD.md、REQUIREMENTS.yaml、CHANGES.md、FUTURE-PAGES.md。
- 页面/交互：docs/design/DESIGN.md、PAGES.md、UX.md、FLOWS.md、MOTION.md、A11Y.md。
- 技术/数据/接口：docs/arch/ARCHITECTURE.md、DATA.md、API.yaml。
- 实施/测试：docs/superpowers/specs/2026-12-23-flutter-technical-design.md、docs/superpowers/plans/2026-12-23-flutter-technical-implementation.md、docs/eng/TEST-PLAN.md。
- 多 Agent 并行：docs/eng/MULTI-AGENT-WORKFLOW.md、docs/superpowers/plans/2026-12-25-multi-agent-parallel-waves.md（均待批准）。

历史探索稿、旧桌面基线、旧编号路径、早期技术候选方案不得覆盖当前权威文档。发现冲突时先指出影响并提出解决方式，重要决定等待维护者确认。

## 3. 工作原则

### 3.1 先方案、后编码

- 产品、视觉和技术方案必须先形成自包含文档并经维护者确认，不能跳过方案直接写探针或产品代码。
- 新功能、布局、导航、动效路径或技术选型变化，先修改并确认相应方案；细节手感可在已批准范围内校准。
- 未获批准不得把候选能力写成已确定需求，也不得把原型、模拟器或静态演示当成真实功能。

### 3.2 按需选择 Skill

- 按任务阶段选择维护者已安装的 skills，遵循相应最佳实践，不无关调用，不照搬 Web 或其他框架方案。
- Flutter 工程优先使用 architecture-feature-first、riverpod、flutter-drift、flutter-setup-declarative-routing、flutter-setup-localization、accessibility、测试与静态分析相关 skills。
- 流程使用 brainstorming、writing-plans、executing-plans、test-driven-development、verification-before-completion；完成前独立复核。

### 3.3 不擅自改变范围

- 不删除已确认功能，不为了简化开发牺牲已确认体验，不添加与当前阶段无关的复杂功能。
- 新增想法先记候选清单；只有会影响当前架构时才做低成本草图，未经批准不纳入 P0。
- 不随意引入依赖；新增依赖必须说明必要性、替代方案和兼容验证。

## 4. 已确认技术约定

### 4.1 技术栈

- Flutter/Dart + Riverpod + go_router + Drift/SQLite。
- 自写 Kotlin MediaStore 桥，不重新引入已实测存在构建问题的 on_audio_query。
- permission_handler、just_audio、just_audio_background、audio_session；SAF 手动补充需真机验证。
- `JustAudioBackground.init()` 在 `runApp` 前执行，MainActivity 继承 `AudioServiceActivity`。
- AndroidManifest 声明 POST_NOTIFICATIONS、FOREGROUND_SERVICE、foregroundServiceType=mediaPlayback；Android 13+ 首次播放前请求通知权限，拒绝时内嵌说明。

### 4.2 Feature-first 结构

```text
lib/
├─ core/                 # DI、主题、本地化、共享 AppDatabase、工具
├─ shared/               # 跨功能模型、底部控制、封面、内嵌反馈
└─ features/<feature>/
   ├─ data/              # Repository、DAO、平台适配
   ├─ domain/            # 仅复杂或跨页面复用规则
   └─ ui/                # View、Notifier/Provider、Widgets
```

当前功能：onboarding、library、player、collections、settings、backup。core/shared 不得变成无关代码堆放处。

### 4.3 分层与依赖

- 调用方向：UI → 可选 use case/domain → Repository → Drift/平台适配；只允许相邻层依赖。
- Repository 是相应数据单一事实来源与唯一写入口；UI 不直接访问 Drift、MethodChannel 或插件。
- 依赖通过 Provider/构造函数注入；测试优先替换 Repository，不在 UI 创建平台单例。
- collections 只能通过 player 的 QueueService 写队列、通过 library 的 ClassificationService 写分类，不维护第二份写入口。
- 复杂队列、分类、扫描去重和备份恢复才设置 domain，简单 CRUD 不增加无意义抽象。
- 业务对象使用稳定 ID，不使用数组下标作为身份。

### 4.4 Riverpod、路由与 Drift

- ProviderScope 直接位于 runApp；顶层 final providers；build 用 ref.watch，事件用 ref.read。
- 根 ShellRoute 承载 AppShell；内部用 StatefulShellRoute.indexedStack 保持 /library、/mine 分支状态，详情与播放页仍由外层 Shell 包裹并共享中央锚点。
- AppDatabase 共享，feature DAO 归属各 Repository；曲库使用 Drift Stream，写操作使用 Drift API。
- schemaVersion 必须有迁移计划和迁移测试；执行 build_runner，生成失败即阻断，不手改生成文件。

## 5. UI/UX 与动效约定

- 以语义 Tokens（明暗双套与材质 ThemeExtension，含 accent/accentFg/accentSoft）为准，不在页面散落颜色、字体和尺寸；不重新创造第二套设计系统。
- v1.11.0 底部三态目标（见 IMPLEMENTATION-HANDOFF.md §2）：首页/我的显示 Tab 栏（纯图标、选中 accent 胶囊、无文字无圆点）与小唱片进度环；其他非设置页仅显示原锚点 56dp 小唱片与进度环（无底座侧槽）；设置页两者均不显示。唱片仅播放时 24 秒旋转、暂停冻结；首页/我的点小唱片进播放页，其他页点按切换播放/暂停。当前 Flutter 各页面实际落地到哪一档以 docs/STATUS.md 为准。
- 播放页只有一个模式按钮，顺序→随机→列表循环→单曲循环；进度区下沉，距中央按钮约 56dp；更多仅加入歌单和歌曲信息。
- 弹窗契约（v1.12.0 设计已批准；已在 `design/prototype-align-v112` 分支完成 Flutter 落地并合入主干前待维护者验收，`main` 合入进度见 `docs/STATUS.md`）：重要 Toast 顶部悬浮、消息 Toast 底部悬浮且亮白暗深，均走 Overlay 不占文档流、默认不带撤销；轻操作原地反馈；不使用系统 Snackbar 与撤销横幅（落地进度见 docs/STATUS.md）。
- 不设置 ±10 秒按钮；保留拖动、键盘与读屏调节。设置不显示来源扫描、30 秒过滤、后台和减少动态入口。
- 动效服务于状态与空间关系，可打断；减少动态、后台或不可见时停止旋转和非必要位移。
- 360/390/480dp、2.0× 字体、48dp 触控、TalkBack、焦点与语义是验收要求，不是后补优化。

## 6. 功能与稳定性要求

- 所有可交互控件有真实行为，不使用静态演示冒充实现；暂不实现的功能不进入当前界面。
- 扫描增量提交，坏文件不阻断成功批次；未知总数不伪造百分比；取消保留已提交。
- MetadataReader 负责常规标签、内嵌封面及 ID3/Vorbis 多值流派；内嵌标签优先、MediaStore 降级，rawTag 全保留，读不到用文件名/未知歌手/未分类。
- 新曲成功才替换旧曲；快速切歌只接受最新 requestId/queueVersion，过期回调丢弃。
- 输出断连默认暂停防外放；用户主动暂停后焦点恢复不自动外放；最近任务续播只作为可选能力。
- 重扫不覆盖收藏、歌单、手动分类、最近和设置；离线/撤权保留引用，重连只自动关联可靠唯一匹配。
- 恢复前必须成功生成当前数据安全备份；整包替换单事务，失败回滚并保留诊断，不包含音源和缓存。
- 大列表虚拟化，封面按尺寸缓存，扫描与数据库不阻塞 UI；性能以真实曲库和 Android 真机证据为准。

## 7. 测试与验收

- 新逻辑和 bug 修复先写能捕获行为的失败测试，确认失败原因，再实现并跑相关完整测试。
- 分层覆盖：Dart unit、Drift DAO/迁移、Riverpod Notifier、Widget、integration_test 和 Android 真机。
- 每任务执行 format/analyze/必要生成/相关测试；发布前增加 release 构建和独立代码/设计复核。
- 验证权限、扫描、格式、后台、断连、覆盖升级数据保留、360/390/480、2.0×、TalkBack 与减少动态。
- 任何通过声明必须有实际命令输出和退出码；未执行标未测，不把文档完成写成真机通过。

## 8. 文档与协作流程

- 新文档登记 docs/INDEX.md；状态变化同步 STATUS.md，跨会话接续更新 HANDOFF.md。
- 需求变化写 docs/product/CHANGES.md；缺陷写 docs/qa/BUGS.md；重要进展写 CHANGELOG.md。
- 文档需自包含：决策、接口、文件范围、验证结果和下一步明确，另一个 Agent 不依赖聊天记录即可接续。
- 修改已批准需求、视觉或技术方案前先说明修改位置和原因，获得维护者确认；不要顺手改写无关内容。
- Git 基线已建立（remote origin，main 与 feat/task-* 分支）。提交与推送按维护者全局授权由 Agent 判断执行，提交即 push；合并 main、打 tag、正式发布与改写历史仍需维护者当次批准。多 Agent 并行开发按 docs/eng/MULTI-AGENT-WORKFLOW.md 执行。

## 9. 用户决策与完成标准

- 用户明确要求优先；已确认范围优先于未经确认的推测。更好的方案可以提出，但不得擅自替换。
- 发现冲突、性能问题或更优实现时，说明事实、影响和替代方案，由维护者决定重要变更。
- 完成意味着：当前 P0 功能可用、测试和真机证据完整、文档与实现一致、无未修复 Critical/Important。
- 最终目标是兼具视觉品质、稳定播放、可维护架构和可持续迭代能力的本地音乐播放器，而不是功能堆叠。
