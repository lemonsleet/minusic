---
id: DOC-ARCH-ARCHITECTURE
title: Android 本地音乐播放器技术架构
status: approved
owner: 项目维护者
version: 2.0.0
updated: 2026-12-23
supersedes: 1.x
tags: [flutter, feature-first, riverpod, drift, go-router, android]
---

# Android 本地音乐播放器技术架构

> 状态：维护者已批准技术方向与开工；按实施计划逐任务验收。数据与接口详见 [DATA](DATA.md) 和 [API](API.yaml)，任务见 [PLAN](../eng/PLAN.md)，验收见 [TEST-PLAN](../eng/TEST-PLAN.md)。

## 1. 目标与硬约束

- Android 单平台首发，Flutter 产品工程与 `m0-android-probe` 分离；探针仅作参考，不直接扩成产品。
- 离线、无账号、不请求网络曲库；不读取其他 App 私有缓存，不上传曲库，不修改或删除原音频。
- 启动未决定权限时直接请求；同意立即扫描 MediaStore 中全部共享音频，拒绝才显示首次使用与权限页；手动 SAF 是补充路径。
- 首发不提供后台开关或减少动态开关，减少动态只跟随系统；最短时长过滤（REQ-002，0–120 秒）与来源管理通过设置页「管理音乐」入口提供，过滤不改动已入库曲目及用户数据。
- 首发支持浅色/深色/跟随系统与多语言（跟随系统/简/英/繁），专辑浏览纳入 P0（v1.11.0 起取代旧「单浅色中文、专辑后置」约束；分类/流派已按 v1.13 移除）；歌词、歌手头像等仍后置，不在界面留空入口。
- 真机证据优先：扫描、播放、后台、格式、断连、升级保留不得以 HTML 原型或模拟器结果代替。

## 2. 技术选型与依据

| 领域 | 选择 | 依据 |
| --- | --- | --- |
| 工程结构 | feature-first | 功能内聚，页面/规则/数据/测试可独立演进 |
| 状态管理 | Riverpod + riverpod_lint | 多路异步状态、依赖覆盖测试、生命周期可追踪 |
| 路由 | go_router | 声明式返回、分支状态保持、固定 Shell |
| 数据库 | Drift / SQLite | 响应式查询、事务、迁移测试 |
| 扫描 | 自写 Kotlin MediaStore 桥 | on_audio_query 已实测存在 AGP namespace/JVM 兼容问题 |
| 权限 | permission_handler | 探针已使用；系统权限行为仍需正式工程真机验收 |
| 播放 | just_audio + just_audio_background + audio_session | 已验证出声、通知栏和 Home 后台续播 |
| 手动导入 | Android SAF（候选 file_picker） | 拒权后补充；需验证持久 URI 授权与重启行为 |

插件版本以正式工程兼容验证为准，不把探针版本号当长期锁定。`JustAudioBackground.init()` 必须在 `runApp` 之前；`MainActivity` 必须继承 `AudioServiceActivity`。

## 3. 工程结构

```text
lib/
├─ main.dart
├─ core/
│  ├─ di/                    # 顶层 providers 与共享依赖
│  ├─ theme/                 # ThemeExtension 与语义 Tokens
│  ├─ l10n/                  # ARB 与生成的 AppLocalizations
│  ├─ database/              # 共享 AppDatabase、迁移、事务边界
│  ├─ router/                # GoRouter 与 AppShell 配置
│  └─ utils/
├─ shared/
│  ├─ models/                # 跨功能领域模型与值对象
│  └─ widgets/               # 底部控制（三态目标）、材质卡、封面、内嵌反馈、通用控件
└─ features/
   ├─ onboarding/
   │  ├─ data/               # 权限 Repository 与平台适配
   │  └─ ui/                 # 启动状态与首次使用页
   ├─ library/
   │  ├─ data/               # MediaStore/SAF、曲库 Repository、DAO
   │  ├─ domain/             # 扫描去重、搜索规则
   │  └─ ui/                 # 曲库/歌手/专辑/搜索
   ├─ player/
   │  ├─ data/               # 播放适配与快照 Repository
   │  ├─ domain/             # 队列、模式、操作序号、播放状态机
   │  └─ ui/                 # 播放页与固定底部控制
   ├─ collections/
   │  ├─ data/               # 收藏、历史、歌单 Repository
   │  └─ ui/                 # 我的、收藏、最近、歌单
   ├─ settings/
   │  ├─ data/               # 外观说明与设置导航
   │  └─ ui/                 # 设置、备份入口、关于
   └─ backup/
      ├─ data/               # 备份文件与 SAF 适配
      ├─ domain/             # 差异预览、安全备份、替换与回滚
      └─ ui/                 # 导出、恢复预览与结果
```

`core` 和 `shared` 只放确实跨功能的内容。各 feature 的 data 可细分 repositories/services；ui 可细分 views/notifiers/widgets。测试目录镜像 lib，集成测试位于 integration_test。

## 4. 分层与数据流

```text
View / Notifier / Provider
        ↓ 命令；状态向上只读
可选 UseCase / Domain Engine
        ↓
Repository（该领域 SSOT）
        ↓
Drift DAO / MethodChannel / Plugin / SAF
```

- UI 不直接访问 Drift、MethodChannel 或插件。
- Repository 是相应数据的唯一写入口，负责缓存、错误映射与数据转换。
- Domain 仅放扫描去重、队列、备份等复杂或跨页面复用逻辑，简单 CRUD 不增加 UseCase。
- 依赖通过 Provider/构造函数注入；测试以接口替换，不在 UI 创建平台单例。
- 跨 feature 只调用公开服务接口：collections 通过 player 的 QueueService 写入队列；不得各自维护第二份队列写入口。
- 跨层数据采用不可变快照；业务 ID 使用稳定 ID，不使用列表下标作为身份。

## 5. Riverpod 状态边界

- `ProviderScope` 直接位于 `runApp`，不嵌在 MyApp 内；启用 riverpod_lint。
- Providers 为顶层 final；Repository/Service 通过 Provider 注入。
- build 中使用 `ref.watch`；事件回调使用 `ref.read`；参数化 Provider 使用 autoDispose 和稳定相等性的参数。
- 扫描、播放、权限各自暴露明确快照；派生 UI 状态通过小型 Provider 计算，不在 Widget 中拼业务逻辑。
- 每个测试使用独立 ProviderContainer/ProviderScope；优先替换 Repository，而非 mock 所有 Notifier。

## 6. 路由与固定控制区

- 根 `ShellRoute` 使用自定义 `AppShell` 包裹全部 P0 页面；其内部以 `StatefulShellRoute.indexedStack` 保持 `/library` 与 `/mine` 两个根分支的导航/滚动状态。详情和 `/player` 仍在同一外层 Shell 内打开，共享中央锚点。
- 中央按钮不使用跨位置 Hero；路由只决定槽位语义。播放页为 48dp 纯图标切歌 + 56dp 播放暂停，详情页为首页/播放暂停/空槽。
- 播放页过渡 260ms 淡入上移 16dp；唱片 24 秒持续旋转，系统减少动态、后台或不可见时停止。
- 系统返回先关闭菜单/面板/多选，再返回来源；恢复对应滚动、筛选、排序、搜索词与焦点。

## 7. 平台与播放管线

### 7.1 启动、权限与扫描

1. 初始化 Flutter binding 与 JustAudioBackground，再 runApp。
2. 首帧后 StartupController 检查状态；undetermined 请求，granted 直接扫描，denied/permanent 进入首次使用页；路由与固定 AppShell 共享该状态。
3. Kotlin `MetadataReader` 经 ContentResolver/FileDescriptor 读取音频：MediaMetadataRetriever 提供常规标签、时长和内嵌封面；内嵌标签优先，MediaStore 字段为降级来源；读不到时标题用文件名、歌手为未知。不读取流派/分类标签（v1.13 移除），旧 payload 中的 rawGenres/mediaGenre 字段被忽略。封面优先内嵌图，再尝试 MediaStore 缩略图，最后使用占位。
4. MediaStore 桥返回稳定来源、URI 与基础字段，并交由 MetadataReader 补齐；不能声称 MediaStore GENRE 能提供多值原始标签。
5. 解析与 DAO 分批提交，UI 通过 Drift Stream 增量显示；失败项进入 scan_jobs/失败摘要，不中断成功批次。
6. ContentObserver/EventChannel 通知变更，启动/恢复做对账；扫描与手动 SAF 走同一身份去重规则。

### 7.2 播放与后台

- just_audio 负责解码、队列输出与定位；just_audio_background 负责通知栏/锁屏；audio_session 负责焦点和输出设备变化。
- AndroidManifest 声明 `POST_NOTIFICATIONS`、`FOREGROUND_SERVICE` 与 `foregroundServiceType="mediaPlayback"`；Android 13+ 首次播放前请求通知权限，拒绝时在播放页内嵌说明，不能把无通知当作后台媒体控制通过。权限映射另见 [SECURITY](SECURITY.md)。
- PlaybackController 暴露单一 PlaybackSnapshot：currentTrackId、status、positionMs、durationMs、queueVersion、mode、error。
- 新曲成功后才替换当前曲；每个命令带 requestId，过期加载/扫描/播放回调丢弃。播放意图代次与已提交 requestId 分离：点歌来源/加载/起播失败不污染当前曲的 requestId，旧曲 position/completed 事件继续送达；seek 与模式切换不占用加载/切歌代次，loading 中的 seek 作用于新曲起播前。底层 `play()` 必须等真正起播，代次过期为显式失败而非静默成功；单播放器音源切换串行化，过期加载由 discard 恢复被替换的旧源。
- QueueEngine 实现来源段+手动段；下一首播放插入手动段头，添加到队列追加手动段尾；队列编辑按调用顺序串行执行，连点不因异步查询颠倒；撤销只撤销最近一次队列编辑。手动曲为当前曲时切回非随机模式，来源游标按游标条目重映射。单曲循环只作用自然结束；上一首 >3 秒先回开头。
- 输出断连默认暂停防外放：断连事件不按曲目过滤（切歌 loading 中拔耳机同样生效），起播前复查断连/焦点丢失，加载完成只提交暂停态不外放；`AudioInterruptionType.duck` 只降音量不暂停，pause 型中断才暂停。用户主动暂停后焦点恢复不自动外放。最近任务划掉续播为可选能力，不冒充首发硬门禁。
- 重启恢复默认暂停并预载当前音源（写 MediaItem 供系统媒体会话），恢复位置在片尾归零；预载/起播成功前不清除待加载标记，失败可重试。

## 8. 数据、备份与恢复

- 共享 AppDatabase，feature DAO 分属各自 Repository；数据库规则见 DATA。
- 曲库写入与用户数据写入分事务；收藏/歌单/手动元数据与歌词/最近与设置在备份范围，音源和缓存不进入备份。
- 恢复先校验格式版本并展示差异，再成功生成当前数据安全备份；整包替换在同一事务完成，失败回滚并保留诊断信息。
- 文件来源权限不随备份迁移；恢复后来源可标待重新授权，用户引用不得删除。

## 9. 性能、适配与无障碍

- 大列表使用虚拟化；封面按显示尺寸缓存，离屏取消无用加载，不为等待封面推动布局。
- 扫描分批、数据库单写者；大库搜索先以索引与分页验证，必要时再引入 FTS，不预先堆优化。
- 360/390/480dp 竖屏、系统大字体和 2.0× 文本缩放，主要操作可滚动到达。
- 48dp 最小触控；按钮有动作与状态语义，空槽移出焦点和读屏；反馈内嵌且礼貌播报，无全局 Toast。
- 静态分析启用 strict-casts/inference/raw-types；生成代码不手改，生成失败是阻断项。

## 10. 实施边界与非目标

- 不写 iOS、桌面、账号、云同步、在线歌词或在线歌手头像。
- 不把 HTML 原型当真实 Android 功能证据，不把模拟器当后台/断连证据。
- 不提前实现 FUTURE-PAGES 中的功能，只保留语义 Tokens、ARB、播放页视图状态和元数据扩展点。
- 不为统一技术栈改写探针；探针已有验证记录继续作为历史证据。

### V5 歌曲过渡

队列只预览下一项，播放控制器仍负责实际推进、历史记录和媒体通知。关闭时自然结束后常规换源。无缝播放将下一项追加到同一 just_audio 播放列表，索引变化时接管新项，不重新定位。淡入淡出提前静音预载第二个播放器，在曲尾按剩余时间交叠，短歌限制为两首较短者的一半。失败时退回普通换源。手动切歌、暂停、定位、设备丢失或释放时清理交叠，音频焦点与系统媒体会话由原网关统一管理。播放及暂停淡化独立于歌曲过渡。
