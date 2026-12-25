---
id: DOC-PLAN-M11-UX-FIX
title: M1.1 体验救火冲刺方案（扫描状态机、点歌队列与首屏收敛）
status: completed-dogfood-pending
owner: 项目维护者
version: 1.0.0
updated: 2026-12-25
supersedes: null
tags: [ux-firefighting, scanning-state, queue-launcher, dogfooding]
---

# M1.1 体验救火冲刺方案（2026-12-25 维护者回复「同意」批准）

> 实施与真机 dogfood 包已完成：`0.2.0+4` 已覆盖安装；287 Flutter 测试、33 原生 XML 单测与 lint/release 构建通过。验证证据见 `docs/qa/reports/2026-12-25-m11-ux-firefighting.md`，等待维护者实际手感反馈。

> 状态：`review`。本方案需维护者明确回复确认后才进入编码（严格遵守“先方案后编码”规则）。确认前**不改任何产品代码，不动已批准 PRD/PAGES/UX 正文**。

## 1. 目标与原则：未发布、无人用，用最快最省的方式修主干

因为 `main` 未合入、App 未发布、无外部用户，我们**不背历史包袱**：
1. **不推倒重写**：保留已验证的数据库（Drift v7，不做表迁移）、MediaStore/SAF 原生桥、播放内核与后台媒体服务、备份安全恢复、release 签名门禁。
2. **最快迭代路径**：直接在当前工程 `feat/task-7-release-candidate` 分支继续增量修改（保留 Flutter/Gradle 编译缓存），改完用 `adb install -r` 直接覆盖到手机（不清数据、不重新授权），用户拿到即试；不等 CI 才给用户装机。
3. **先做减法、收敛主干**：首页第一眼就是歌，先把「打开 → 点哪首响哪首 → 下一首不乱跳 → 切后台回来还能接着点歌播」做到绝对可靠，再谈周边花哨功能。
4. **TDD 底线保留**：对每一个本次确认的 Bug 先写一个能复现它的失败测试（红）再修到通过（绿），防止下次又复发。

## 2. 根因与对应修法（共 4 刀，刀刀砍在病灶上）

### 刀 1：扫描状态机“非破坏化”（修切回 App 歌变“离线”不能播）
- 病灶（已证实）：`DriftLibraryRepository.scanAll()` 开头调用 `setSourceAvailability('media-store', 'offline')` 把全部文件标离线，扫到再写回可用；中途取消后未扫到的文件永久残留 `'offline'`；而首页 `_onTrackTap` 遇到非 `'available'` 直接拒绝播放。
- 修法：
  - 修改 `scanAll()`：去掉开头的 `setSourceAvailability('media-store', 'offline')`。改为：开始扫描时记录本次扫描会话标识，扫描过程中正常 upsert 扫描到的文件（保持/置为 `available`），**未扫到的文件保持原有 `available` 状态不动**。
  - 仅当扫描**成功完整结束（非取消、非整体异常）**时，才把本次确实未被 MediaStore 报告的已有 `media-store` 文件标记为 `offline`（复用现有 `markUnseenFilesOffline(sourceId, seenFileIds)` 或等价事务，已经扫到但个别读失败的坏文件不误伤可用状态，与原 Task 2 坏文件规则一致：扫描失败记录 failure，不清除可用状态）。
  - 扫描中途取消/异常：什么都不标离线，原可用歌曲一首不少照常可播。
  - `sources.status` 只在权限被撤销时设为 `'revoked'`，不再因扫描进行中被改成 `'offline'` 触发首页“来源已离线”大横幅。

### 刀 2：砍掉“切后台回来自动全库扫”和重扫风暴
- 病灶（已证实）：`app.dart` 在每次 `AppLifecycleState.resumed` 调 `refreshAfterResume()` → `scanAll()`；`onLibraryChange` 500ms 防抖又调 `scanAll()`；`LibraryController._start` 遇到新扫描会 `cancelScan(previousRequestId)` 把前一次扫一半的扫描取消重来，造成反复重扫、列表进度条乱跳。
- 修法：
  - `StartupController.refreshAfterResume()` 删除每次切回前台自动 `scanAll()` 的逻辑（权限状态仍照旧 `refreshFromSystem()` 刷新；若权限从 denied 变为 granted 已由 `onPermissionChanged` 处理扫描）。
  - `onLibraryChange`（外部媒体库文件增删事件）不再直接调破坏性 `scanAll()`，改为防抖后走增量/对账（优先直接复用 `DriftSourcesRepository.reconcile` 的 pending 恢复保护路径，或触发非破坏版 `scanAll()`）。
  - `LibraryController._start`：若当前已有同来源扫描在进行中且非用户手动强制重扫，**合并/忽略重复请求**而不是取消正在跑的扫描重来；只有用户在“来源页”手动点“刷新/重扫”或权限刚授予时才显式发起新扫描。

### 刀 3：点歌“不装死” + “所见即所播”
- 病灶（已证实）：`queue_launcher.dart` 中 `engine == null` 静默 `return`（冷启动前几秒点歌无反应无提示）；`launchPlayback` 拿 `params` 重新查数据库（`limit: 100000`）当队列，与界面已加载显示的列表顺序可能不一致；`_onTrackTap` 对扫描中尚未扫到的歌一刀切禁播。
- 修法：
  - 点歌入口统一：修改 `queue_launcher.dart`，新增/改为接收调用方**当前界面已加载显示的曲目列表 `items`**（或 `TrackTile` 所在列表的当前窗口），统一走 `launchPlaybackFromTracks` 保持界面顺序。修改 3 个调用点：`library_page.dart`、`search_page.dart`、`filtered_tracks_page.dart`（收藏/歌单/最近页已经在用 `launchPlaybackFromTracks`，保持一致）。
  - 引擎未就绪不再静默丢弃：把点歌触发改成先读 `final engine = await ref.read(playbackEngineProvider.future)`（或已在就绪态直接取），在 `await` 前立即显示一个轻量、不打断的内嵌提示（如内嵌反馈 `正在准备播放器…` 或马上弹出播放页/高亮行并显示加载状态），引擎就绪后自动播放用户点的那首；若加载异常则通过既有内嵌提示告知原因。
  - 播放点击拦截放宽：只要曲目来源权限没有被撤销（不是 `revoked`），即使当前 `availability` 因历史原因显示 `pending`/`offline` 也允许尝试用本地 MediaStore/文件 URI 播放（交给播放引擎的“加载失败恢复旧曲”机制兜底报错），不再因为一次扫描标记让用户点不了歌；权限真被撤（`revoked`）时才禁用并说明去重授权。

### 刀 4：首页瘦身与降噪（首屏第一眼就是歌）
- 病灶（已证实）：首页顶部依次堆叠标题行、多个提示横幅、横向平铺的 10+ 个流派筛选胶囊、排序行，把歌曲挤到屏幕下半部。
- 修法（涉及调整已批准 `PAGES.md` 首屏流派平铺呈现，需维护者确认此处变更）：
  - 去掉首页顶部的流派胶囊区块（`_chipSection` 在首页不再平铺）。流派筛选统一收进首页已有的「分类」入口和筛选页（`filtered_tracks_page.dart` / 流派浏览页）完成；首页保留「全部歌曲」标题行（含搜索/歌手/分类入口）+ 一条干净的排序行（含多选入口，与原位置一致）。
  - 扫描进度从大号 `ListTile` 收敛成排序行旁（或标题栏下细条）的一行轻量文字提示（如 `后台扫描 120/1042 · 取消`），高度固定/不在完成时导致列表跳动（使用 `SliverToBoxAdapter` 固定占位或不占位小条）。
  - 首页“来源已离线”警告横幅只在来源 `status == 'revoked'`（权限真被撤）时显示，扫描中和普通离线单曲不挂横幅刷屏。

## 3. 文件改动范围与文档同步清单

- 代码（预计 8～10 个 Dart 文件，无数据库迁移）：
  - `app/lib/features/library/data/library_repository.dart`（scanAll 非破坏化、未扫到文件处理）
  - `app/lib/core/startup/startup_controller.dart`（resume 不再全库重扫）
  - `app/lib/features/library/ui/library_controller.dart`（扫描请求合并去重，不盲目取消重来）
  - `app/lib/shared/playback/queue_launcher.dart`（引擎未就绪等待与提示、按界面列表播放入队）
  - `app/lib/features/library/ui/library_page.dart`（去掉首屏流派胶囊平铺、瘦身扫描与横幅、点歌拦截放宽与传当前列表）
  - `app/lib/features/library/ui/search_page.dart`、`app/lib/features/library/ui/filtered_tracks_page.dart`（点歌传当前列表）
  - 测试：`library_repository_test`（取消扫描不残留离线）、`startup_controller_test`（resume 不触发 scanAll）、`queue_launcher_test`（引擎未就绪不静默丢弃、顺序与界面一致）、Widget 测试（首页不再平铺流派胶囊、点歌顺序一致）。
- 文档（生产级同步，保证跨会话自包含）：
  - 本方案确认后将 `status` 改为 `approved`，并登记 `docs/INDEX.md`。
  - `docs/product/CHANGES.md`：记录首页首屏流派平铺改为收进「分类」入口、resume 自动全扫取消的变更及维护者批准日期。
  - 同步最小必要处到 `PAGES.md`/`UX.md`/`PRD.md` 对应条款（只改冲突那几行，不顺手重写无关内容）；`STATUS.md`/`HANDOFF.md` 标明 Task 7 合并/发布冻结，当前处于 M1.1 体验救火阶段。

## 4. 验证与交付节奏（给维护者省心的闭环）

1. 维护者确认本方案后，一次性完成上述 4 刀（一个紧密集中的修改批次，不拆成多次来回折腾）。
2. 本地执行 format / analyze / 全量 Flutter 测试（含新增的红→绿回归测试）/ 原生单测 / lintDebug，全部通过后构建 release 包并 `adb install -r` **直接覆盖安装到主人的手机（保留现有曲库数据，不清库）**。若 MIUI 弹安装确认且脚本点不动，按规则停下来请主人点一次。
3. 交付给维护者一份**“3 分钟手感验收清单”**（例如：冷启动立即点歌是否秒响应；点第 2 首按下一首是不是列表第 3 首；切去微信再回来点歌能不能播；首屏是不是直接看到一排歌）。主人点头后，再跑独立只读复核与 CI 并推送 commit；主人说哪里还不顺手，继续小步快改。