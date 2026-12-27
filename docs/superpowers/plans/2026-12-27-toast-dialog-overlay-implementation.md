---
id: PLAN-TOAST-DIALOG-OVERLAY-20261227
title: 弹窗系统（Toast 与 Dialog）Flutter 实施方案
status: review
owner: 项目维护者
version: 1.0.0
updated: 2026-12-27
supersedes: null
tags: [plan, flutter, toast, dialog, overlay, implementation]
---

# 弹窗系统（Toast 与 Dialog）Flutter Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在不改播放引擎、数据库与第三方依赖的前提下，把已确认的 v1.12.0 双通道 Toast（顶部重要、底部消息，明暗两套 token）与 Dialog（四类模板）落地到 Flutter `app/lib`，移除全应用撤销横幅与文档流内嵌错误横幅，并用自动测试与真机证据验收。

**Architecture:** 在 `MaterialApp.router` 的 `builder` 根部挂载 `AppOverlayHost`（`Stack` 浮层位于 root Navigator 之上，Toast 天然位于 `showDialog`/`showModalBottomSheet` 之上），用两个独立 Riverpod `NotifierProvider` 分别管理顶部与底部槽位；模态弹窗沿用 `showDialog(useRootNavigator: true)` 获得模态遮罩与返回栈语义，内部统一渲染 `AppDialogShell`；Toast 不使用 `ScaffoldMessenger`/`SnackBar`，也不手写插入 `OverlayEntry`，全部走普通 Widget 树以简化生命周期与测试。

**Tech Stack:** Flutter 3.50.4 / Dart 3.14.4、`flutter_riverpod` 3.5.x、`go_router` 18.2.x、Flutter 自带 `Timer`/`Dismissible`/`Semantics`/`PopScope`/`AppLifecycleListener`，**零新增第三方依赖**。

**Spec:** [docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md](../specs/2026-12-27-toast-dialog-system-design.md)（`DOC-OVERLAY-TOAST-DIALOG-SPEC`，已批准）

**Plan 状态：** `review`（文档已完整并合入 `main`；编码由维护者指定的接手人执行。开始 Task 0 编码前先向维护者确认 §2 的 D1–D4 四个前置决策门）。

---

## 1. 现场核验摘要（基于真实 `main` `ecb949d` 源码核对）

1. 应用入口 `app/lib/main.dart` → `MinusicApp`（`app/lib/app.dart`）：当前 `MaterialApp.router` **只设了 `theme: AppTheme.light`**（第 45 行），**没有 `darkTheme`、没有 `themeMode`**；外观页文案 `appearanceNote` 为「浅色主题，跟随系统显示设置」，v1.11 外观模块的深色开关尚未在 Flutter 实现。
2. 底部小唱片定位（`app/lib/shared/widgets/floating_nav_bar.dart:81`）使用 `bottom: 12 + MediaQuery.viewPaddingOf(context).bottom`，因此底部 Toast 在小唱片上方留白必须叠加 `MediaQuery.viewPaddingOf(context).bottom`（系统手势导航条高度），不能只写死屏幕底 124dp。
3. 设置路由不在根 `/settings`，而在两条 `StatefulShellBranch` 下：`/library/settings` 和 `/mine/settings`（`app_router.dart` 的 `branchRoute` 复用，子路由还有 `about/backup/restore`）。判断「设置页底距 32dp」不能匹配 `/settings` 精确值，必须匹配 `RegExp(r'^/(library|mine)/settings(/|$)')`（同时兼容根 `/settings`）。
4. 撤销机制分两套：
   - 全局 `shared/feedback/undo_controller.dart`（`undoControllerProvider` / `UndoAction` / `UndoTone`）+ `shared/widgets/inline_feedback.dart`（`UndoFeedback` + `InlineFeedbackBanner`），被 13 个 `lib` 文件引用（含 `backup_providers.dart:73` 的 `.clear()` 和 `queue_launcher.dart` 的 `ProviderContainer` 非 Widget 调用）。
   - 播放页自有 `playerUiControllerProvider` 状态字段 `state.actionFeedback` / `state.canUndo` / `undo()`（`player_page.dart:119-132`），独立于 `undo_controller.dart`。本模块只在 UI 层去掉其横幅与撤销按钮，**不改 `player_providers.dart` 的播放状态机**。
5. 现有 `showPlaylistNameDialog<T>`（`playlists_page.dart:42`）签名已是 `Future<T?> showPlaylistNameDialog<T>(BuildContext context, {required String title, required String confirmLabel, String initialName = '', required Future<T> Function(String name) onSubmit})`，内部已捕获 `CollectionsFailure` 并用 `_failureText` 在框内显示 `playlistNameTaken`/`playlistNameEmpty`。**只替换外壳与按钮布局，保留签名与异常映射**。沿用现有已批准文案 `playlistNameTaken`（「已有同名歌单，请换一个名称。」），不另造重复 key。
6. `showConfirmDialog`（`shared/widgets/confirm_dialog.dart`）签名为 `Future<bool> showConfirmDialog(BuildContext context, {required String title, required String message, required String confirmLabel, bool danger = false})`，3 个调用点（`recent_page.dart:106`、`playlist_detail_page.dart:261`、`sources_page.dart:218`）保持调用不变即可自动升级外观。
7. `library_page.dart:672` `_showFailures` 用 `AlertDialog` + `ListView.builder` 展示扫描失败明细列表——按规格「Dialog 不塞长列表」，改为 **`showModalBottomSheet` 底部明细面板**，不塞进 320dp Dialog。
8. 设置页恢复结果（`settings_page.dart:21-108`）已有 `_bannerResult`、`lastRestoreResultProvider.consume(result)`、`isCurrent`/`_shownWhileCurrent` 防重复消费机制；迁移时**保留这套一次性消费机制**，只把 Column 里的 `InlineFeedbackBanner` 改为一次性 Overlay 提示，防重建重弹。
9. `app_zh.arb` 可复用现有 key：`cancel`、`close`、`retry`（重试）、`resume`（继续播放）、`viewDetails`（查看详情）、`trackViewSources`、`playlistNameTaken`、`playlistNameEmpty`。只新增代码确实引用到的少量 key（`view`=查看、`gotIt`=知道了、`batchPartialFailedTitle`=部分操作未完成）。生成配置在 `app/l10n.yaml`（输出到 `lib/l10n/` 且**生成文件已检入 Git**），新增 key 后必须运行 `gen-l10n` 并提交生成后的两个 `app_localizations*.dart`，禁止手改生成文件。

## Global Constraints

- 位置精确值：消息 Toast 底距 `max(base + viewPadding.bottom, viewInsets.bottom + 8)`（有底部小唱片 `base=124`，设置页 `base=32`）；顶部重要卡顶距 `MediaQuery.paddingOf(context).top + 8`、左右各 `16`。
- 尺寸精确值：消息 Toast 圆角 `24`、最小高 `48`、内边距左右 `18` 上下 `11`、最大宽 `min(屏宽 - 32, 360)`；顶部重要卡圆角 `20`、左红条 `4`、右上关闭按钮实际热区 ≥`48×48`、动作胶囊视觉高 `34` 且有效热区 ≥`48dp`；Dialog 外层左右各留 ≥`24`、宽度上限 `320`、圆角 `24`、内边距 `24`、双按钮高 `48` 等宽、间距 `12`。
- 颜色精确值：消息浅色底 `#FFFFFF` 字 `#172027` 图标/动作 `#477585` 边 `#E4E9EC`；消息暗色底 `#24323B` 字 `#ECF2F5` 图标/动作 `#8CCBDC` 边 `#3A4C58`；顶部重要浅色底 `#FFFFFF` 红条 `#B4483C`，暗色底 `#24323B` 红条 `#D97568` 错误图标/暗色错误字 `#F3B7B0` 动作底 `#2F4350` 动作字 `#8CCBDC`；暗色 Dialog 面 `#1C252B`、遮罩浅色 `rgba(23,32,39,.32)`（`0x52172027`）暗色 `rgba(0,0,0,.55)`（`0x8C000000`）、危险钮 `#B4483C` 白字、普通主钮 `#477585` 白字、暗色焦点环 `#8CCBDC`。
- 寿命与并发：消息 Toast 纯文本 `3s`、带动作 `4.5s`，按住/悬停/应用退后台暂停计时，新换旧重置，横滑可关；顶部重要卡**不自动消失**，×/横滑/错误解除收起，同一 `dedupKey` 手动关后未解除不重弹；两槽位独立可同时存在；模态 `AppDialog` 打开期间非关键底部消息 Toast **抑制且不补发**，全局顶部重要异常仍可显示在 Dialog 之上。
- 行为红线：**零撤销按钮**（不恢复 `UndoFeedback`）、**不使用 `SnackBar`/`ScaffoldMessenger.showSnackBar`**（已有测试里 `expect(find.byType(SnackBar), findsNothing)` 全部保留作防回归断言）、所有弹层**不占页面文档流**、默认实色底不开 `BackdropFilter`、轻操作（收藏/切模式/歌曲菜单勾选）继续原地反馈不弹 Toast。
- 动效精确值：消息/顶部提示进入 `180ms` `Cubic(0.23, 1, 0.32, 1)`（位移 8dp + 淡入），退出 `140ms`；Dialog `160ms` easeOut 淡入（可带 4dp 上移，无弹跳缩放）；`MediaQuery.disableAnimationsOf(context)` 为 true 时**只做 `100ms` 纯淡入淡出、零位移**；数据与回调立即执行，不等动画结束。
- 工程约束：不改 `pubspec.yaml` 依赖、不改 Drift schema/迁移、不改 Kotlin 原生桥、不改 `player_providers.dart` 状态机。沿用仓库 `package:flutter/material.dart` 文件顶部 `// ignore: deprecated_member_use — 待设计重做迁移 material_ui` 惯例（不迁 `material_ui`）。所有 Notifier 内 `Timer` 在 `ref.onDispose` 取消；外部回调跨 `await` 后不读已销毁的 `ref`（用预先捕获的 `ProviderContainer` 并 `try/catch StateError`，或先查 `context.mounted`）。
- Git 纪律：实现分支按任务小步本地 commit；按维护者全局授权提交后 push（本机代理会重置常规 `git push` 上传时的备用推送方式见「工具链与命令约定」）；**不合并 `main`、不打 tag、不发 Release、不改写历史、不 `git reset --hard`**。

## 2. 前置决策门（维护者批准本方案时一并确认的 4 件事）

- **D1 实现分支与 worktree（推荐）**：本设计文档与计划已合入 `main`（原设计分支 `design/toast-dialog-system` 已删）。实现时先对齐 `origin/main`（必须包含 `441d565` 弹窗设计提交），从 **`main`** 切实现分支 **`feat/toast-dialog-overlay`**，新建独立 worktree **`E:/deepseek-harness/work-workspace/lmp-overlay-impl`**；**不从另一个未验收的 `circular-home-v2` 切**。
- **D2 `design/circular-home-v2` 处理（推荐不并入）**：本轮不合并 `circular-home-v2` 到 `main` 或本实现分支。理由：① 它带 v1.10 底栏几何与圆形首页改动，混入会干扰已确认的 v1.11/v1.12 底栏契约；② 它删除 `undo_controller`、改 25 个反馈文件，与本模块 Task 5–7 高度重叠，由本模块一并完成去撤销与迁移最干净。若维护者明确要求先合 `circular-home-v2` 再做本模块，需单独授权合并并先解完冲突再执行 Task 0。
- **D3 文件删除清单（仅在 Task 7 执行，Git 分支内完全可恢复）**：当 Task 5–6 完成且 `git grep` 确认全库 **0 引用**后，删除以下 3 个 Git 已跟踪文件（执行前打印绝对路径核对，回退命令 `git checkout 441d565 -- <相对路径>`）：
  - `E:/deepseek-harness/work-workspace/lmp-overlay-impl/app/lib/shared/feedback/undo_controller.dart`
  - `E:/deepseek-harness/work-workspace/lmp-overlay-impl/app/test/shared/feedback/undo_controller_test.dart`
  - `E:/deepseek-harness/work-workspace/lmp-overlay-impl/app/lib/shared/widgets/inline_feedback.dart`
- **D4 暗色弹窗生效边界（不越权提前实现外观模块）**：本模块交付完整的 `AppOverlayColors.light` 与 `AppOverlayColors.dark` 两套 token 和暗色组件渲染能力，并在 `AppTheme.light.extensions` 注册 `light`。**不擅自给 `MinusicApp` 加 `darkTheme` 或提前实现外观页深色开关**（那属于外观模块，且避免浅色页面弹深色 Toast 的混搭）。当前 App 主题为浅色时弹窗就是白 Toast；任何子树或测试处于暗色 `ThemeData` 时弹窗自动用暗色 token；`AppOverlayColors.of(context)` 在扩展未注册时按 `Theme.of(context).brightness` 回退到 `light`/`dark` 常量，保证未来外观模块接入 `darkTheme` 后弹窗零改动自动变暗。若维护者要求本轮顺带接通全 App 深浅主题开关，需单独扩大授权范围。

## File Structure（文件白名单与职责）

**新建（lib）：**
- `app/lib/core/theme/app_overlay_colors.dart`：`AppOverlayColors extends ThemeExtension<AppOverlayColors>`（字段、`copyWith`、`lerp`、`light`/`dark` 常量、`of(context)` 解析回退）。
- `app/lib/shared/overlay/overlay_models.dart`：`MessageToastData`、`ImportantAlertData` 不可变模型（含 `copyWith`）。
- `app/lib/shared/overlay/overlay_providers.dart`：`messageToastProvider`、`importantAlertProvider`、`activeDialogCountProvider` 三个 Notifier 及纯函数 `isSettingsLocation`、`computeMessageBottom`、辅助函数 `showBatchResultFeedback`。
- `app/lib/shared/overlay/toast_widgets.dart`：`MessageToastCard`、`ImportantAlertCard` 纯视觉组件（不访问仓库、不做路由跳转）。
- `app/lib/shared/overlay/app_overlay_host.dart`：`AppOverlayHost` 根 Stack 容器（挂两个提示、算键盘/安全区避让、监听应用生命周期暂停消息计时、保证底层触控穿透）。
- `app/lib/shared/overlay/app_dialog.dart`：`AppDialogShell`、`AppDialogPrimaryTone`、`AppDialogSummaryBox`、`AppDialogErrorBox`、`showAppDialog`（管理 `activeDialogCount`）、`showAppErrorDialog`。

**新建（test 与脚本）：**
- `app/test/core/theme/app_overlay_colors_test.dart`
- `app/test/shared/overlay/overlay_providers_test.dart`、`toast_widgets_test.dart`、`app_overlay_host_test.dart`、`app_dialog_test.dart`
- `scripts/overlay_behavior_check.mjs`：零外部依赖（Node 内置模块 + 全局 `WebSocket` 直连无头 Chrome CDP）的弹窗原型行为检查脚本，替代依赖外部 `agent-browser` 且已过时的旧脚本。

**修改（lib）：**
- `app/lib/core/theme/app_theme.dart`（`AppTheme.light` 的 `extensions` 加 `AppOverlayColors.light`）
- `app/lib/app.dart`（`MaterialApp.router` 加 `builder` 挂 `AppOverlayHost`，保留 `theme: AppTheme.light`）
- `app/lib/shared/widgets/confirm_dialog.dart`（保留签名，内部用 `showAppDialog` + `AppDialogShell`）
- `app/lib/shared/playback/queue_launcher.dart`、`app/lib/features/backup/ui/backup_providers.dart`
- `app/lib/shared/widgets/track_actions_sheet.dart`、`playlist_picker_sheet.dart`、`genre_picker_sheet.dart`、`batch_genre_sheet.dart`
- `app/lib/features/collections/ui/`：`favorites_page.dart`、`recent_page.dart`、`playlists_page.dart`、`playlist_detail_page.dart`
- `app/lib/features/library/ui/`：`library_page.dart`、`search_page.dart`、`filtered_tracks_page.dart`、`sources_page.dart`
- `app/lib/features/settings/ui/settings_page.dart`、`app/lib/features/backup/ui/backup_page.dart`、`restore_page.dart`、`app/lib/features/player/ui/player_page.dart`
- `app/lib/l10n/app_zh.arb` + 生成文件 `app_localizations.dart`、`app_localizations_zh.dart`

**修改（test 与文档/脚本）：**
- `app/test/shared/playback/queue_launcher_test.dart`、`app/test/shared/widgets/batch_genre_sheet_test.dart`、`app/test/features/shell/app_shell_test.dart`、`app/test/features/collections/ui/collection_pages_test.dart`、`app/test/features/library/ui/browse_pages_test.dart`（执行时以 `git grep` 实际旧断言引用为准补齐）。
- 根 `AGENTS.md` 已收敛为指挥规则与指针，不再承载旧零 Toast/内嵌反馈文字（v1.12 契约以 `docs/design/DESIGN.md`、`MOTION.md` 与 `docs/product/CHANGES.md` 为准）；`docs/INDEX.md`、`docs/STATUS.md`、`docs/HANDOFF.md`、`docs/product/CHANGES.md`、`CHANGELOG.md`、`docs/eng/TEST-PLAN.md`、`docs/design/DESIGN.md`（补「普通确认弹窗统一以取消按钮或系统返回关闭」实施备注一行）。
- 新增实施验证报告 `docs/qa/reports/2026-12-27-toast-dialog-flutter.md`。旧 `scripts/prototype_behavior_check.js` **不删**，在 `docs/INDEX.md` 标 `superseded` 归档保留。

**禁改区：** `app/pubspec.yaml` 与 `pubspec.lock` 版本声明、`app/lib/core/database/**`（含 `.g.dart`）、`app/android/**`（`local.properties` 仅本地存在不入库）、Kotlin 原生桥、`app/lib/features/player/data/**`、`app/lib/features/player/ui/player_providers.dart`（完全不改）。

## Review Focus（最容易出事故的 5 类边界，均有对应任务测试钉住）

1. **0.5s 播放进度刷新反复触发同一错误提示**：播放器进度 ticker 每 0.5s 触发 `ref.watch` 重建。→ Task 6 用 `ref.listen` + `select` 元组（不含 position）+ Notifier `dedupKey` 去重；Task 6 测试「手动关掉错误卡后连续泵 3 次进度 tick 不重弹，直到 error 变 null 解除再变非 null」。
2. **跨 `await` 后 ProviderScope 或页面销毁**：恢复、批量入库、点歌准备引擎都跨异步。→ 非 Widget 函数沿用 `queue_launcher.dart` 现有 `try/catch StateError`，页面异步后先查 `context.mounted`；Task 2、Task 4、Task 5 均有 dispose 后触发回调不抛 `StateError` 的测试。
3. **中文输入法组字与快速输入时光标/选区丢失**：`TextField` 若因父层 `setState` 重建丢 `controller` 会坏 IME。→ controller 在 `State.initState` 创建、`dispose` 释放；Task 4 测试带 `composing` 区间的 `TextEditingValue` 在错误文案更新后选区/组字区间完全不变。
4. **Stack 上层透明容器挡住底层按钮或路由 z 序被 Dialog 盖住**：→ Task 4 测试「Toast 显示时点击未被卡片覆盖的左下角按钮计数仍 +1」和「打开真实 `showDialog` 模态时顶部重要卡仍显示在最上层、点其关闭按钮能命中」。
5. **旧 Timer 迟到清掉新消息或 dispose 后 Timer 泄漏**：→ Notifier 用单调递增 `serial` 校验回调归属 + `ref.onDispose` 取消 Timer + 生命周期暂停锁；Task 2 测试「旧 Timer 到期点过后新消息仍在」和「dispose 后泵 5s 无 pending Timer 异常」。

## 工具链与命令约定（所有 Task 通用）

PowerShell 下按 `docs/HANDOFF.md` 记录用 `dart.exe` 直调 `flutter_tools.snapshot`，避开 `flutter.bat` 卡锁：

```powershell
$SDK  = 'E:/deepseek-harness/work-workspace/.tools/flutter-3.50.4'
$DART = "$SDK/bin/cache/dart-sdk/bin/dart.exe"
$TOOLS = "$SDK/bin/cache/flutter_tools.snapshot"
$TSCFG = "$SDK/packages/flutter_tools/.dart_tool/package_config.json"
$env:JAVA_HOME = 'E:/deepseek-harness/work-workspace/.tools/jdk-21'
$env:GRADLE_USER_HOME = 'E:/deepseek-harness/work-workspace/.tools/gradle-upgrade-home'
function Fw { param([Parameter(ValueFromRemainingArguments=$true)][string[]]$Rest) & $DART --packages=$TSCFG $TOOLS @Rest }
# 所有 Fw 子命令在 <实现worktree>/app 目录下执行，例如：Fw test test/shared/overlay/overlay_providers_test.dart
# Dart 格式化用 & $DART format <files>
```

- `app/android/local.properties` 为 gitignored，从 `E:/deepseek-harness/work-workspace/local-music-player/app/android/local.properties` 原样复制（`sdk.dir` 指向 `C:/Users/cried/AppData/Local/Android/sdk`，`flutter.sdk` 指向 `.tools/flutter-3.50.4`），**不提交 Git**。
- 本机代理（`127.0.0.1:7897`）会重置常规 `git push` 上传：本地 commit 正常执行；push 优先试 `git -c credential.helper= -c credential.helper='!gh auth git-credential' push -u origin feat/toast-dialog-overlay`，若仍被代理 reset，改用已验证的 Git Data REST API（`api.github.com` + `curl.exe` 显式 `Content-Type: application/json`、forward-slash 临时配置文件路径、patch 分支 ref），保证远端 commit SHA 与本地一致且不打印 token。

---
## Task 0: 建实现 worktree、本地配置与基线测试（批准本方案后才执行）

**Files:**
- Worktree（Git 创建）：`E:/deepseek-harness/work-workspace/lmp-overlay-impl`，分支 `feat/toast-dialog-overlay`
- Copy（gitignored 不入库）：`app/android/local.properties`

**Interfaces:**
- Consumes: 已合入 `main` 的设计基线（包含提交 `441d565`，`main` 分支）。
- Produces: 可运行测试的实现 worktree；后续 Task 相对路径均相对 `lmp-overlay-impl`。

- [ ] **Step 1: 创建 worktree 并准备 SDK 指向**

```powershell
$mainRepo = 'E:/deepseek-harness/work-workspace/local-music-player'
if (Test-Path 'E:/deepseek-harness/work-workspace/lmp-overlay-impl') { throw 'target worktree path already exists' }
git -C $mainRepo worktree add 'E:/deepseek-harness/work-workspace/lmp-overlay-impl' -b feat/toast-dialog-overlay main
Copy-Item 'E:/deepseek-harness/work-workspace/local-music-player/app/android/local.properties' 'E:/deepseek-harness/work-workspace/lmp-overlay-impl/app/android/local.properties'
Set-Location 'E:/deepseek-harness/work-workspace/lmp-overlay-impl/app'
Fw pub get
python ../scripts/validate_design.py
```

Expected: `pub get` exit 0、`DESIGN VALIDATION PASSED` exit 0。

- [ ] **Step 2: 跑现有反馈相关测试基线**

Run: `Fw test test/shared/playback/queue_launcher_test.dart test/features/collections/ui/collection_pages_test.dart test/features/library/ui/browse_pages_test.dart --reporter expanded`
Expected: 全绿 exit 0；若遇已知 `appRouterProvider` 并发偶发 flake，单跑失败文件确认通过并记录输出。完成后 `git status --short` 干净（`local.properties` 与生成注册文件不入库）。

## Task 1: `AppOverlayColors` ThemeExtension（明暗 tokens、lerp 与对比度护栏）

**Files:**
- Create: `app/lib/core/theme/app_overlay_colors.dart`
- Modify: `app/lib/core/theme/app_theme.dart`
- Test: `app/test/core/theme/app_overlay_colors_test.dart`

**Interfaces:**
- Consumes: `app_theme.dart` 现有 `ThemeExtension` 模式。
- Produces:
  - `class AppOverlayColors extends ThemeExtension<AppOverlayColors>`，以下字段全为 `Color`（全 required）：
    `toastBg, toastText, toastIcon, toastAction, toastBorder, alertBg, alertBorder, alertBar, alertText, alertMuted, alertIcon, alertActionBg, alertActionText, dlgSurface, dlgBorder, dlgText, dlgMuted, dlgInputBg, dlgCancelBg, dlgCancelBorder, dlgFocusRing, dlgErrorText, dlgSumBg, scrim`。
  - `const AppOverlayColors({required ...全部字段})`、静态 `const AppOverlayColors light`、静态 `const AppOverlayColors dark`。
  - `static AppOverlayColors of(BuildContext context)`：读 `Theme.of(context).extension<AppOverlayColors>()`，为 null 时按 `Theme.of(context).brightness == Brightness.dark` 回退 `dark` 或 `light`。

- [ ] **Step 1: Write the failing test**

`app_overlay_colors_test.dart` 断言（字段名严格用上面的名字）：
- 精确 token 值：`light.toastBg == Color(0xFFFFFFFF)`、`light.toastText == Color(0xFF172027)`、`light.toastIcon == Color(0xFF477585)`、`dark.toastBg == Color(0xFF24323B)`、`dark.toastText == Color(0xFFECF2F5)`、`dark.toastIcon == Color(0xFF8CCBDC)`、`dark.alertBar == Color(0xFFD97568)`、`dark.alertIcon == Color(0xFFF3B7B0)`、`dark.alertActionBg == Color(0xFF2F4350)`、`dark.dlgSurface == Color(0xFF1C252B)`、`dark.dlgInputBg == Color(0xFF141C21)`、`dark.dlgSumBg == Color(0xFF1A2329)`、`dark.dlgFocusRing == Color(0xFF8CCBDC)`、`dark.dlgErrorText == Color(0xFFF3B7B0)`、`light.scrim == Color(0x52172027)`、`dark.scrim == Color(0x8C000000)`；`light.dlgErrorText` 为 `Color(0xFFB4483C)`。
- `AppTheme.light.extension<AppOverlayColors>()` 非 null 且等于 `light`；`lerp` 在 `t=0.5` 返回非 null 对象；未注册扩展但 `ThemeData(brightness: Brightness.dark)` 下通过 widget 测试验证 `AppOverlayColors.of(context)` 返回 `dark`（浅色回退 `light` 同理）。
- 本地 WCAG `contrast(Color a, Color b)` 辅助函数测试文字/背景配对 ≥4.5：`light` 的 `toastText/toastBg`、`toastAction/toastBg`、`alertIcon/alertBg`、`dlgErrorText/dlgSurface`，`dark` 的 `toastText/toastBg`、`toastAction/toastBg`、`alertText/alertBg`、`alertMuted/alertBg`、`alertActionText/alertActionBg`、`alertIcon/alertBg`、`dlgText/dlgSurface`、`dlgMuted/dlgSurface`、`dlgErrorText/dlgSurface`，以及白字对 `#477585`、白字对 `#B4483C`。

- [ ] **Step 2: Run test to verify it fails**
Run: `Fw test test/core/theme/app_overlay_colors_test.dart`
Expected: FAIL，`AppOverlayColors` 未定义编译错误。

- [ ] **Step 3: Implement `AppOverlayColors` 与注册**

实现全部字段、`copyWith`、`lerp`（`Color.lerp(a, b, t)!`）与两套常量：浅色其余字段取 `alertBg=0xFFFFFFFF`、`alertBorder=0xFFEFD6D2`、`alertBar=0xFFB4483C`、`alertText=0xFF172027`、`alertMuted=0xFF66727A`、`alertIcon=0xFFB4483C`、`alertActionBg=0xFFEDF3F5`、`alertActionText=0xFF477585`、`dlgBorder` 用 `0x00FFFFFF`（透明，不画额外边框）、`dlgText=0xFF172027`、`dlgMuted=0xFF66727A`、`dlgInputBg=0xFFFFFFFF`、`dlgCancelBg=0xFFFFFFFF`、`dlgCancelBorder=0xFFCFD9DD`、`dlgFocusRing=0xFF477585`、`dlgSumBg=0xFFF4F6F7`；暗色 `alertBorder=0xFF3A4C58`、`alertText=0xFFECF2F5`、`alertMuted=0xFFA5B2BA`、`dlgBorder=0xFF2D3A43`、`dlgCancelBorder=0xFF33444F`。`app_theme.dart` 的 `extensions` 改为 `[colors, AppOverlayColors.light]`（泛型用 `<ThemeExtension<dynamic>>` 若编译器要求）。

- [ ] **Step 4: Run test to verify it passes**
Run: `& $DART format lib/core/theme/ test/core/theme/` 后 `Fw test test/core/theme/app_overlay_colors_test.dart`
Expected: PASS exit 0。

- [ ] **Step 5: Commit**
`git add app/lib/core/theme/ app/test/core/theme/ && git commit -m 'feat(overlay): add light and dark overlay theme tokens'`

## Task 2: 双槽位 Notifier、批量反馈路由与纯位置函数

**Files:**
- Create: `app/lib/shared/overlay/overlay_models.dart`、`app/lib/shared/overlay/overlay_providers.dart`
- Test: `app/test/shared/overlay/overlay_providers_test.dart`

**Interfaces:**
- Consumes: `flutter_riverpod`（`Notifier`、`NotifierProvider`），`WidgetRef`（仅辅助函数用）。
- Produces（Task 3–6 严格使用以下签名）：

```dart
class MessageToastData {
  const MessageToastData({this.serial = 0, required this.message, this.actionLabel, this.onAction, required this.duration});
  final int serial; final String message; final String? actionLabel;
  final FutureOr<void> Function()? onAction; final Duration duration;
}

class ImportantAlertData {
  const ImportantAlertData({
    this.serial = 0, required this.dedupKey, required this.title, this.message = '',
    this.actionLabel, this.onAction, this.keepOpenOnAction = false,
  });
  final int serial; final String dedupKey; final String title; final String message;
  final String? actionLabel; final FutureOr<void> Function()? onAction; final bool keepOpenOnAction;
  ImportantAlertData copyWith({int? serial, String? dedupKey, String? title, String? message, String? actionLabel, FutureOr<void> Function()? onAction, bool? keepOpenOnAction});
}
// MessageToastData 同样提供覆盖全部字段的 copyWith。

final messageToastProvider = NotifierProvider<MessageToastNotifier, MessageToastData?>(MessageToastNotifier.new);
class MessageToastNotifier extends Notifier<MessageToastData?> {
  void show(String message, {String? actionLabel, FutureOr<void> Function()? onAction, Duration? duration});
  void clear(); void pause(); void resume(); void pauseForLifecycle(); void resumeFromLifecycle();
}

final importantAlertProvider = NotifierProvider<ImportantAlertNotifier, ImportantAlertData?>(ImportantAlertNotifier.new);
class ImportantAlertNotifier extends Notifier<ImportantAlertData?> {
  void show(ImportantAlertData data); void dismiss(); void resolve(String dedupKey); void clear();
}

final activeDialogCountProvider = NotifierProvider<ActiveDialogCountNotifier, int>(ActiveDialogCountNotifier.new);
class ActiveDialogCountNotifier extends Notifier<int> { void increment(); void decrement(); } // decrement 下限 0

bool isSettingsLocation(String path); // '/settings' 或 RegExp(r'^/(library|mine)/settings(/|$)')
double computeMessageBottom({required double baseBottom, required double viewPaddingBottom, required double viewInsetsBottom});
void showBatchResultFeedback(WidgetRef ref, {required String title, required String message, required int failedCount, String? actionLabel, FutureOr<void> Function()? onAction});
```

行为规则（严格按此实现）：
- `MessageToastNotifier.build()` 返回 null 并 `ref.onDispose(() => _timer?.cancel())`。`show` 首先检查 `ref.read(activeDialogCountProvider) > 0` → 直接 return（抑制且不补发）；否则 `_serial++`，`duration` 默认 `actionLabel == null ? 3s : 4.5s`，记录 `_startedAt` 与 `_remainingMs`，启动 Timer（回调只在 `state?.serial == serial` 时清 state）。
- `pause()` 幂等：cancel Timer，扣减剩余毫秒（clamp 最小 200）。`resume()` 幂等：仅当 `state != null && _timer == null && !_lifecyclePaused` 时重启剩余 Timer。`pauseForLifecycle()` 设 `_lifecyclePaused = true` 后调 `pause()`；`resumeFromLifecycle()` 设 false 后调 `resume()`（保证悬停 resume 不会绕过后台暂停锁）。`clear()` cancel Timer、清 state、复位标志。
- `ImportantAlertNotifier`：`show` 若当前 `state?.dedupKey == data.dedupKey` 或 `_dismissedKeys.contains(data.dedupKey)` 则直接 return；否则 `data.copyWith(serial: ++_serial)` 写入 state。`dismiss()` 把当前 `dedupKey` 放入 `LinkedHashSet<String>`（超 32 删最旧）并清 state。`resolve(key)` 从 `_dismissedKeys` 移除该 key，若当前 state 是该 key 则清空。`clear()` 直接清 state（不动 `_dismissedKeys`）。
- `showBatchResultFeedback`：`failedCount > 0` 时调 `importantAlertProvider.show(ImportantAlertData(dedupKey: 'batch-result-$title', title: title, message: message, actionLabel: actionLabel, onAction: onAction, keepOpenOnAction: true))`；否则 `messageToastProvider.show(message, actionLabel: actionLabel, onAction: onAction)`（actionLabel 为 null 时 3s，非空 4.5s）。

- [ ] **Step 1: Write the failing test**
全部用 `testWidgets` + `ProviderContainer`（`addTearDown(container.dispose)`），用 `tester.pump` 驱动假时钟：
1. `'message toast 3s and 4.5s durations'`：`show('A')` 在 `2.9s` 非空、`3.2s` 为 null；`show('B', actionLabel: '查看')` 在 `4.2s` 非空、`4.7s` 为 null。
2. `'new message replaces old and old timer cannot clear new one'`：`show('first')` → pump 2s → `show('second')` → pump 1.2s 仍为 `'second'` → 再 pump 1.7s 后清空。
3. `'pause resume and lifecycle hold remaining time'`：`show('x')` → pump 2s → `pause()` → pump 10s 仍非空 → `resume()` → pump 0.8s 非空 → pump 0.3s 清空；`pauseForLifecycle()` 后调用 `resume()` 仍不恢复计时，直到 `resumeFromLifecycle()`。
4. `'active dialog suppresses message without replay'`：increment count → `show('m')` 为 null → decrement → pump 5s 仍为 null。
5. `'important alert dedup manual dismiss and resolve cycle'`：同 `dedupKey` 重复 `show` 只保留第一条文案；`pump(60s)` 不自动消失；`dismiss()` 后同 key `show` 仍忽略；`resolve(key)` 后新 `show` 正常显示。
6. `'container dispose cancels timers cleanly'`：`show` 后 `container.dispose()`，再 pump 5s 无异常。
7. `'settings matcher and bottom formula with safe area and keyboard'`：`isSettingsLocation` 对 `/library/settings`、`/mine/settings/backup` 为 true，对 `/library/settingsabc`、`/mine` 为 false；`computeMessageBottom(baseBottom: 124, viewPaddingBottom: 16, viewInsetsBottom: 0)` == 140，`viewInsetsBottom: 300` 时 == 308。
8. `'showBatchResultFeedback routes failed to top and success to bottom'`：`failedCount: 1` 只写 `importantAlertProvider`；`failedCount: 0` 只写 `messageToastProvider`。

- [ ] **Step 2: Run test to verify it fails**
Run: `Fw test test/shared/overlay/overlay_providers_test.dart`
Expected: FAIL（符号不存在）。

- [ ] **Step 3: Implement models, providers and helpers**
按上面签名实现，不 import `material.dart`（只 `dart:async`、`dart:collection`、`package:flutter_riverpod/flutter_riverpod.dart`；`WidgetRef` 来自 riverpod）。`ImportantAlertData` 若需深拷贝 `onAction` 在 `copyWith` 直接透传引用即可。

- [ ] **Step 4: Run test to verify it passes**
Run: `& $DART format lib/shared/overlay/ test/shared/overlay/` 后 `Fw test test/shared/overlay/overlay_providers_test.dart`
Expected: 8 组全 PASS。

- [ ] **Step 5: Commit**
`git add app/lib/shared/overlay/ app/test/shared/overlay/ && git commit -m 'feat(overlay): add dual-slot toast notifiers with timers and dedup'`

## Task 3: Toast 视觉卡片与手势/语义组件

**Files:**
- Create: `app/lib/shared/overlay/toast_widgets.dart`
- Test: `app/test/shared/overlay/toast_widgets_test.dart`

**Interfaces:**
- Consumes: Task 1 `AppOverlayColors`、Task 2 `MessageToastData`/`ImportantAlertData`、`AppLocalizations.close`。
- Produces:
  - `const Key messageToastCardKey = Key('message-toast-card');`
  - `const Key importantAlertCardKey = Key('important-alert-card');`
  - `class MessageToastCard extends StatelessWidget { const MessageToastCard({super.key, required this.data, required this.onDismiss}); final MessageToastData data; final VoidCallback onDismiss; }`
  - `class ImportantAlertCard extends StatelessWidget { const ImportantAlertCard({super.key, required this.data, required this.onDismiss}); final ImportantAlertData data; final VoidCallback onDismiss; }`

实现要点（Task 4 外层负责进出场动画，卡片自身保持纯静态视觉，方便测试直接量几何）：
- `MessageToastCard`：`Semantics(liveRegion: true, container: true, label: data.message)` 包 `Container(key: messageToastCardKey, constraints: const BoxConstraints(minHeight: 48, maxWidth: 360), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11), decoration: BoxDecoration(color: t.toastBg, borderRadius: BorderRadius.circular(24), border: Border.all(color: t.toastBorder), boxShadow: [BoxShadow(color: isDark ? const Color(0x7A000000) : const Color(0x2E172027), blurRadius: 24, offset: const Offset(0, 10))]))`，内部 `Row(mainAxisSize: MainAxisSize.min)`：20dp `Icons.check_circle`（色 `t.toastIcon`，`ExcludeSemantics` 隐藏装饰）→ `SizedBox(width: 10)` → `Flexible(child: Text(data.message, maxLines: 2, style: TextStyle(fontSize: 14, height: 20/14, fontWeight: FontWeight.w600, color: t.toastText)))` → 若 `data.actionLabel != null`：竖向 1dp 分隔线 + `TextButton`（`foregroundColor: t.toastAction`，`minimumSize: const Size(0, 34)`，`tapTargetSize: MaterialTapTargetSize.padded`，`padding: const EdgeInsets.symmetric(horizontal: 12)`，`onPressed` 里调用 `data.onAction` 后若无 `keepOpen` 需求由本卡调 `onDismiss` 关闭——本组件行为固定为：点动作按钮先调用 `onAction` 再调 `onDismiss`，若业务不需要关可在后续扩展，当前消息卡动作只有「查看」跳转，关掉合理）。最外层包 `Dismissible(key: ValueKey('msg-${data.serial}'), direction: DismissDirection.horizontal, resizeDuration: null, background: const SizedBox.shrink(), onDismissed: (_) => onDismiss(), child: ...)`。
- `ImportantAlertCard`：`Semantics(liveRegion: true, container: true, label: data.message.isEmpty ? data.title : '${data.title}。${data.message}')` 包 `ClipRRect(borderRadius: BorderRadius.circular(20), child: Container(key: importantAlertCardKey, ...decoration: alertBg + 1dp alertBorder + 柔和 boxShadow..., child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Container(width: 4, color: t.alertBar), Expanded(child: Padding(padding: const EdgeInsets.only(left: 12, top: 6, bottom: 8, right: 4), child: Column(mainAxisSize: MainAxisSize.min, children: [上排 Row(20dp error_outline 色 alertIcon + SizedBox(8) + Expanded(Text(data.title, 14sp/20 w700 color alertText)) + IconButton(Constraints minWidth 48 minHeight 48, icon Icons.close size 18, tooltip l10n.close, color alertMuted, onPressed: onDismiss))]) + 若 data.message.isNotEmpty 或 data.actionLabel != null 下排 Padding(left:28, top:4, child: Row(若 message 非空 Expanded(Text(data.message, 12sp/18 color alertMuted)) 或 Spacer + 若 actionLabel 非空 34dp 视觉胶囊按钮(Material 背景 t.alertActionBg 圆角 17, 内文字色 alertActionText 13sp w700, 外层 InkWell/onTap + minimumSize Size(0,34) tapTargetSize.padded 保证热区 ≥48))]))) ])))`），同样外层 `Dismissible` 横滑调 `onDismiss`。若实现发现 `Row(crossAxisAlignment: stretch)` 在无界高度 `Column` 里与 `IntrinsicHeight` 组合触发约束告警，改用 `Stack` 在左侧铺 `Positioned(left:0, top:0, bottom:0, child: Container(width:4, color: t.alertBar))` + 内容 `Padding(left:16)`，更简单且无 intrinsic layout 性能开销（推荐直接用 Stack 方案）。

- [ ] **Step 1: Write the failing test**
写 `toast_widgets_test.dart`（最小 `MaterialApp` 挂 `AppLocalizations.localizationsDelegates`、zh locale、`AppTheme.light` 或带 `AppOverlayColors.dark` 的暗色 `ThemeData` 包装）：
1. `'light and dark token backgrounds and radius 24'`：亮主题卡色 `#FFFFFF`、圆角 `BorderRadius.circular(24)`；暗色卡色 `#24323B`；短文案带动作总高 `<= 56`（单行不折行）。
2. `'2.0x text scale wraps without overflow'`：`textScaler: TextScaler.linear(2.0)` + 宽 `360` 长中英文案，测 `tester.takeException()` 为 null 且卡片高明显增大、右缘不超父容器。
3. `'close target >=48dp and action pill hit outside visual 34dp works'`：`close` IconButton `getSize` 为 `Size(48,48)`；对动作胶囊视觉顶边外 `5dp` 处 `tester.tapAt` 仍能命中动作（验证热区扩展）。
4. `'horizontal swipe dismisses both cards and semantics are live regions'`：左右横滑各自触发 `onDismiss` 一次；`tester.getSemantics` 含 `SemanticsFlag.isLiveRegion` 且 label 非空。

- [ ] **Step 2: Run test to verify it fails**
Run: `Fw test test/shared/overlay/toast_widgets_test.dart`
Expected: FAIL（组件未定义）。

- [ ] **Step 3: Implement toast_widgets.dart**
按上面接口与尺寸实现，文件顶部加 `// ignore: deprecated_member_use — 待设计重做迁移 material_ui`。

- [ ] **Step 4: Run test to verify it passes**
Run: `& $DART format lib/shared/overlay/ test/shared/overlay/` 后 `Fw test test/shared/overlay/toast_widgets_test.dart`
Expected: 4 组全 PASS。

- [ ] **Step 5: Commit**
`git add app/lib/shared/overlay/toast_widgets.dart app/test/shared/overlay/toast_widgets_test.dart && git commit -m 'feat(overlay): add message toast and important alert card widgets'`

## Task 4: `AppDialog` 外壳与模态 API、`AppOverlayHost` 根挂载

**Files:**
- Create: `app/lib/shared/overlay/app_dialog.dart`、`app/lib/shared/overlay/app_overlay_host.dart`
- Modify: `app/lib/app.dart`、`app/lib/shared/widgets/confirm_dialog.dart`
- Test: `app/test/shared/overlay/app_dialog_test.dart`、`app/test/shared/overlay/app_overlay_host_test.dart`

**Interfaces:**
- Consumes: Task 1–3 全部接口与 l10n `cancel`/`close`。
- Produces:

```dart
enum AppDialogPrimaryTone { accent, danger }

class AppDialogShell extends StatelessWidget {
  const AppDialogShell({
    super.key, required this.title, this.message = '', this.labelText, this.input,
    this.bodyExtra, this.errorText = '', required this.primaryLabel,
    this.secondaryLabel, this.primaryTone = AppDialogPrimaryTone.accent,
    this.defaultFocusSecondary = true, this.busy = false,
    required this.onPrimary, required this.onSecondary,
  });
  final String title; final String message; final String? labelText;
  final Widget? input; final Widget? bodyExtra; final String errorText;
  final String primaryLabel; final String? secondaryLabel; // null 时只显示单主按钮（全宽）
  final AppDialogPrimaryTone primaryTone; final bool defaultFocusSecondary;
  final bool busy; final VoidCallback? onPrimary; final VoidCallback? onSecondary;
}

class AppDialogSummaryBox extends StatelessWidget {
  const AppDialogSummaryBox({super.key, required this.rows, this.note});
  final List<({String label, String value})> rows; final String? note; // records 语法 Dart 3.14 原生支持
}
class AppDialogErrorBox extends StatelessWidget {
  const AppDialogErrorBox({super.key, required this.text}); final String text;
}

Future<T?> showAppDialog<T>(BuildContext context, {required Widget Function(BuildContext dialogContext) builder, bool barrierDismissible = false});
Future<bool> showAppErrorDialog(BuildContext context, {required String title, required String message, String? detail, String? detailLabel, VoidCallback? onDetail, String? primaryLabel});
class AppOverlayHost extends ConsumerStatefulWidget {
  const AppOverlayHost({super.key, required this.child, this.debugLocation});
  final Widget child; final String? debugLocation;
}
```

实现细则（把容易踩坑的点提前定死）：
- **`showAppDialog` 与 busy/返回/遮罩的统一规则**：Flutter `ModalRoute.barrierDismissible` 是 final 不能中途改，所以 `showAppDialog` 默认以 `barrierDismissible: false` 弹出，`AppDialogShell` 外层包 `PopScope(canPop: !busy)`——非 busy 时允许点系统返回/ESC 关闭（`onPopInvokedWithResult` 无需额外处理，`Navigator.pop` 返回 null，`showConfirmDialog` 已 `?? false`）；busy 时物理返回、ESC 一律被 PopScope 拦截。点遮罩关闭默认关闭（不依赖 `barrierDismissible`），实现简单、行为一致、没有半开状态竞态。打开前执行 `increment`、捕获 `final container = ProviderScope.containerOf(context, listen: false)` 与 `final nav = Navigator.of(context, rootNavigator: true)`，外层 `try { return await nav.push<T>(DialogRoute<T>(context: context, barrierDismissible: barrierDismissible, barrierColor: AppOverlayColors.of(context).scrim, builder: builder)); } finally { try { container.read(activeDialogCountProvider.notifier).decrement(); } on StateError {} }`——用 `DialogRoute`（自带 160ms 淡入过渡，显式设 `transitionDuration: const Duration(milliseconds: 160)`、reduced-motion 100ms）或 `showDialog` 均可，`showDialog(useRootNavigator: true, barrierColor: ..., barrierDismissible: ...)` 最标准且自带返回栈/focus traversal，直接用它即可。
- **`AppDialogShell` 布局与焦点**：外层 `PopScope(canPop: !busy, child: Dialog(insetPadding: const EdgeInsets.symmetric(horizontal: 24), backgroundColor: Colors.transparent, elevation: 0, child: LayoutBuilder(...)))`；用 `MediaQuery.viewInsetsOf(context).bottom` 计算键盘避让：`Padding(padding: EdgeInsets.only(bottom: kb > 0 ? kb + 16 : 0))` 会重复叠加（`Dialog` 默认已应用 `viewInsets` padding！）——所以**显式给 `Dialog` 设 `insetPadding: EdgeInsets.zero` 并用全屏 `Align` 自己排**：
  `Align(alignment: kb > 0 ? Alignment.bottomCenter : Alignment.center, child: Padding(padding: EdgeInsets.fromLTRB(24, 24, 24, kb > 0 ? 16 : 24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 320), child: Material(color: t.dlgSurface, borderRadius: BorderRadius.circular(24), clipBehavior: Clip.antiAlias, child: Padding(padding: const EdgeInsets.all(24), child: SingleChildScrollView(child: 内容Column))))))`——这样键盘弹出时底部边距严格为键盘顶上方 `16dp`（测试测得准），键盘收起时垂直居中；左右各 24dp 留白自动满足窄屏 360 宽 ≤312。暗色 `Material` 外可加 1px `t.dlgBorder` 边框（`Container` decoration 包 `Material`）。按钮行用 `LayoutBuilder`：可用宽 ≥200 用 `Row` 两个 `Expanded` 高 48（间距 12），否则 `Column` 全宽各高 48（间距 8）支持 2.0× 字体折行。次按钮 `OutlinedButton` 背景 `t.dlgCancelBg` 字 `t.dlgText` 边 `t.dlgCancelBorder`；主按钮 `FilledButton` 背景 `#477585`/`#B4483C` 白字圆角 14，`busy` 时 `onPressed: null` 并在左侧加 16dp `CircularProgressIndicator(strokeWidth: 2, color: Colors.white)`。`defaultFocusSecondary` 为 true 时给次按钮设 `autofocus: true`（只在首帧生效一次，不抢后续输入焦点）；传 `input` 时调用方设 `input` 内 `TextField.autofocus = true` 且传 `defaultFocusSecondary: false`。
- `AppDialogErrorBox`：用规格 E3 错误盒配色（暗色 `Color(0xFF2B1E20)` 底 / `Color(0xFF5A3535)` 边 / `Color(0xFFF3B7B0)` 字；浅色 `Color(0xFFFBECEA)` 底 / `Color(0xFFEFD6D2)` 边 / `Color(0xFFB4483C)` 字，对比度已验），圆角 12、内边距 12、`Semantics(liveRegion: true)` 播报。`errorText` 非空时在框内以 12sp `t.dlgErrorText` + `Semantics(liveRegion: true)` 显示（绝不外溢到顶部 Toast）。
- **`AppOverlayHost` 挂法与叠放顺序**：`app.dart` 的 `MaterialApp.router` 加 `builder: (context, child) => AppOverlayHost(child: child ?? const SizedBox.shrink())`。**关键机制说明**：`MaterialApp.router` 的 `builder` 包在 `Router` 的 Navigator **之外**，所以它的 `Stack` 渲染在 root Navigator（含 `showDialog` 模态路由）**之上**，天然保证顶部重要提示卡位于 Dialog 遮罩之上，且不会被 Dialog 盖住。
  - Stack 结构：`Stack(fit: StackFit.passthrough, children: [widget.child, if (alert != null) Positioned(top: topInset+8, left: 16, right: 16, child: 入场动画(ImportantAlertCard(...))), if (msg != null) Positioned(left: 16, right: 16, bottom: bottomOffset, child: AnimatedPadding(duration: reduced ? Duration.zero : const Duration(milliseconds: 180), curve: Curves.easeOut, padding: EdgeInsets.only(bottom: bottomOffsetForChild?) —— 注意 AnimatedPadding 与 Positioned.bottom 不要重复叠加：固定 Positioned bottom: 0 改成外层 Align(alignment: Alignment.bottomCenter) 配 Padding(padding: EdgeInsets.only(bottom: bottomOffset, left:16, right:16)) 外套 AnimatedPadding？底部槽位最简结构：Positioned(left: 16, right: 16, bottom: 0, child: AnimatedPadding(duration: reduced ? Duration.zero : const Duration(milliseconds: 180), curve: Curves.easeOut, padding: EdgeInsets.only(bottom: bottomOffset), child: Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: 入场动画(MessageToastCard(...))))))`。这样位置平滑跟键盘且卡宽正常。
  - 入场动画组件：单卡用 `TweenAnimationBuilder<double>`（`key: ValueKey(serial)`，`tween: Tween(begin: 0, end: 1)`，`duration: reduced ? 100ms : 180ms`，`curve` 在 builder 内用 `CurveTween` 或 `CurvedAnimation` 太重直接用 `t` 插值在 `transform` 中乘以曲线计算后的值——最标准写法：`TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: ..., curve: reduced ? Curves.linear : const Cubic(0.23, 1, 0.32, 1), builder: (ctx, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, reduced ? 0 : 8 * (1 - t)), child: child)), child: card)`）。
  - 路径监听：通过 `GoRouter.maybeOf(context)` 拿 router，非 null 时用 `ListenableBuilder(listenable: router.routerDelegate, builder: ...)` 读 `router.routerDelegate.currentConfiguration.uri.path`（注意在 `MaterialApp.router` builder 里 `GoRouter.maybeOf(context)` 因为 builder 在 Router 之外可能拿不到 router！所以：**不要依赖 `GoRouter.maybeOf` 在 builder 里拿上下文**。改用更可靠的办法：在 `AppOverlayHost.build` 中把底部偏移判断交给 `debugLocation ?? ref.read(overlayCurrentLocationProvider)` 不可靠——最干净且零耦合的做法是 `AppOverlayHost` 底部槽位底部默认始终按 `isSettings` 判断，而判断页面路径用一个 **`RouteObserver`** 或在 `app.dart` 的 `builder` 外层用 `MaterialApp.router` 的 `routerConfig` 读 `router`？在 `app.dart` 的 `_MinusicAppState.build` 里我们已有 `final router = ref.watch(appRouterProvider)`，直接把 `router.routerDelegate.currentConfiguration.uri.path` 传不进去因为不监听它变化。解决：用 `ListenableBuilder(listenable: router.routerDelegate, builder: (context, _) => AppOverlayHost(location: router.routerDelegate.currentConfiguration.uri.path, child: child ?? ...))` **放在 `app.dart` 里直接写**，并保留 `AppOverlayHost({this.location})` 参数接路径字符串（比 `debugLocation` 更干净）。这样无论 `GoRouter.maybeOf` 在哪一层都可靠，无路由时（纯组件测试）`location` 为空或测试传入 `'/mine/settings'`。）
  - 动作按钮回调：消息 Toast 动作回调调用 `await data.onAction?.call()` 后 `notifier.clear()`（保护 `if (!mounted) return`）；顶部重要卡动作回调 `await data.onAction?.call()`，若 `!data.keepOpenOnAction` 则 `notifier.dismiss()`，`keepOpenOnAction` 为 true 时（重试类）留给重试成功后的 `resolve` 收起。横滑/点 ×：顶部调 `notifier.dismiss()`，底部调 `notifier.clear()`。
  - 生命周期：`AppOverlayHost` 的 State 在 `initState` 创建 `AppLifecycleListener(onStateChange: ...)`（`AppLifecycleState.resumed` → `resumeFromLifecycle()`，其余 `inactive/hidden/paused` → `pauseForLifecycle()`），`dispose` 时 dispose listener。
- `showConfirmDialog` 改造（`shared/widgets/confirm_dialog.dart`）：签名不变，内部用 `showAppDialog<bool>(context, builder: (ctx) => AppDialogShell(title: title, message: message, primaryLabel: confirmLabel, secondaryLabel: l10n.cancel, primaryTone: danger ? AppDialogPrimaryTone.danger : AppDialogPrimaryTone.accent, onPrimary: () => Navigator.of(ctx).pop(true), onSecondary: () => Navigator.of(ctx).pop(false)))` 然后返回 `result ?? false`。

- [ ] **Step 1: Write the failing test**
`app_dialog_test.dart`（包 `ProviderScope` + `MaterialApp` + 本地 zh l10n delegates）：
1. `'D1 default focus cancel, 48dp equal buttons, radius 24 and Escape pops false'`：触发 `showConfirmDialog`（`danger: true`）→ `pumpAndSettle` → 存在 `AppDialogShell`，两个按钮 `getSize().height == 48` 且宽相等，`Material` 圆角 24，遮罩色非默认 `barrierColor` 白；`tester.sendKeyEvent(LogicalKeyboardKey.escape)`（`import 'package:flutter/services.dart'`）→ `pumpAndSettle` → Future 结果为 false。
2. `'busy locks system back and disables buttons'`：用 `showAppDialog` 弹一个可通过外部按钮把 state 切为 `busy: true` 的壳 → busy 时两按钮 `onPressed` 为 null → `tester.binding.handlePopRoute()` + pump → Dialog 仍在；切回 busy false 按返回即关。
3. `'input keeps composing selection on error update and sits 16dp above keyboard inset'`：带 `TextEditingController` 与 `FocusNode` 的输入框放进壳，`defaultFocusSecondary: false`；把 selection/composing 设在中间位置，外部 `setState` 更新 `errorText` → `focusNode.hasFocus` 为 true、controller selection 完全不变；给 `MediaQuery` 注入 `viewInsets: const EdgeInsets.only(bottom: 300)`（用 `MediaQuery(data: MediaQueryData(viewInsets: ...), child: ...)` 包裹路由或 `tester.view.viewInsets`）→ 测 Dialog 卡片 `getBottom` 距屏底 `16`（±1）。
4. `'showAppErrorDialog renders detail box and returns bool'`：带 `detail` 时 `AppDialogErrorBox` 存在，点主按钮 `gotIt`/`知道了` 返回 true。

`app_overlay_host_test.dart`（包装 `ProviderScope` + `MaterialApp(home: Scaffold(...))`，`AppOverlayHost` 直接包在 `home` 上用于纯宿主测试，另起一组用 `MaterialApp.router` 测真实路由 overlay 层级）：
5. `'dual channels coexist, zero list shift and non-card tap passthrough'`：记录列表项 rect，推顶部+底部两条 → 两卡同时存在、`getRect` 不重叠、列表项 top 差 0；点未被覆盖的页面按钮仍计数 +1；点顶部卡「关闭」只移除顶部卡。
6. `'top alert renders above modal route while message toast is suppressed'`：用 `MaterialApp.router(builder: (c, child) => AppOverlayHost(child: child!), ...)` 挂真实路由，通过 `showDialog` 弹模态 → 推顶部与底部提示 → `importantAlertCardKey` 在屏且 `tester.tap` 其关闭按钮成功移除；`messageToastCardKey` 不在屏；关闭模态后泵 5s 消息仍不出现。
7. `'settings bottom and keyboard offset use safe area'`：传 `location: '/mine/settings'` 并注入 `viewPadding: EdgeInsets.only(bottom: 16)` → 底部消息卡底距屏底 `48`（32+16）；注入 `viewInsets.bottom: 300` → 卡底距屏底 `308`。
8. `'reduced motion uses opacity-only transition with zero offset'`：`MediaQueryData(disableAnimations: true)` → 弹出后卡片 `Transform` 平移分量为 0（或动画 widget 不做位移 tween）。

- [ ] **Step 2: Run tests to verify they fail**
Run: `Fw test test/shared/overlay/app_dialog_test.dart test/shared/overlay/app_overlay_host_test.dart`
Expected: FAIL（类型未定义）。

- [ ] **Step 3: Implement app_dialog.dart, app_overlay_host.dart, wire app.dart and confirm_dialog.dart**
按上面实现细则写。`app.dart` 里 `_MinusicAppState.build` 用：
`builder: (context, child) => ListenableBuilder(listenable: router.routerDelegate, builder: (context, _) => AppOverlayHost(location: router.routerDelegate.currentConfiguration.uri.path, child: child ?? const SizedBox.shrink()))`（对应 `AppOverlayHost` 字段名统一为 `final String? location;`，构造参数 `this.location`）。

- [ ] **Step 4: Run overlay tests to verify they pass**
Run: `& $DART format lib/shared/overlay/ lib/app.dart lib/shared/widgets/confirm_dialog.dart test/shared/overlay/` 后 `Fw test test/shared/overlay/`
Expected: 全部 PASS exit 0。（注：旧 `app_shell_test.dart` 等含撤销断言的文件在 Task 6 更新，本步先确保 `shared/overlay` 与 `app.dart` 编译无错。）

- [ ] **Step 5: Commit**
`git add app/lib/shared/overlay/ app/lib/app.dart app/lib/shared/widgets/confirm_dialog.dart app/test/shared/overlay/ && git commit -m 'feat(overlay): add app dialog shell, modal APIs and root overlay host'`

## Task 5: 共享底部面板、播放启动辅助与备份 Provider 迁移

**Files:**
- Modify: `app/lib/shared/playback/queue_launcher.dart`、`app/lib/features/backup/ui/backup_providers.dart`
- Modify: `app/lib/shared/widgets/track_actions_sheet.dart`、`playlist_picker_sheet.dart`、`genre_picker_sheet.dart`、`batch_genre_sheet.dart`
- Test（Modify）: `app/test/shared/playback/queue_launcher_test.dart`、`app/test/shared/widgets/batch_genre_sheet_test.dart`

**Interfaces:**
- Consumes: Task 2 `messageToastProvider`/`importantAlertProvider`/`showBatchResultFeedback`。
- Produces: 上述 7 个 lib 文件内零 `undoControllerProvider`/`UndoAction`/`UndoTone`/`UndoFeedback`/`InlineFeedbackBanner` 引用，无新增 SnackBar。

迁移规则（具体映射）：
- `queue_launcher.dart`：删除 `undo_controller.dart` import 与 `UndoTone` 参数，`_feedback(ProviderContainer container, String message, {required bool important})` 保留原 `try { ... } on StateError {}` 防护：
  - `important: false`（仅第 31 行 `playbackPreparing`「正在准备播放器…」）→ `messageToastProvider.show(message)`（3s 自动消失，底部消息）。
  - `important: true`（`snapshot.error`、`playbackFailed`、`availabilityRevoked` 第 53/57/75/89/93 行）→ `importantAlertProvider.show(ImportantAlertData(dedupKey: 'playback-launch', title: message, message: ''))`（顶部重要卡，仅标题一行原因可自动省掉空下排，手动关闭）。
- `backup_providers.dart:73` `container.read(undoControllerProvider.notifier).clear()` → `container.read(importantAlertProvider.notifier).clear()` 且加 `try/catch StateError`（若上下文已有安全 `try` 保持原样），或若无对应需要直接删该清理行（审查该函数：若是恢复成功后清旧提示，改为 `messageToastProvider` 不清、`importantAlertProvider.clear()`）。
- `track_actions_sheet.dart`：删第 123 行 `UndoFeedback()` 与 import；菜单内「收藏/下一首播放/添加到队列」保留现有原地勾选与文案切换（不 pop 菜单、不弹 Toast），删掉第 205–246 行 `UndoAction` push 代码（保留实际操作执行与勾选状态更新）。
- `playlist_picker_sheet.dart`：删 `UndoFeedback()`；第 237–265 行加歌单提交后原 `UndoAction`（含 `skipped`/`failed` 数）改为 `showBatchResultFeedback(ref, title: ..., message: summaryMsg, failedCount: skippedOrFailed, actionLabel: failedCount > 0 ? null : null)`（全成功走底部消息 Toast；有跳过/失败走顶部重要提示聚合 1 条，失败明细已在面板内可见的 `actionLabel` 传 null 即可，不弹冗余动作）；第 314 行 `.pushMessage(message)` 成功文案走 `messageToastProvider`、错误提示走 `importantAlertProvider`。
- `genre_picker_sheet.dart` 与 `batch_genre_sheet.dart`：删 `UndoFeedback()`（若有）与撤销 push；`batch_genre_sheet.dart:165-187` 保存结果改用 `showBatchResultFeedback`：`title` 用简短结论（全成功时由底部 Toast 直接展示汇总文案 `message`，部分失败 `title` 用新增 ARB `batchPartialFailedTitle`「部分操作未完成」，`message` 放原汇总字符串 `'成功 1 项，未变 1 项，失败 1 项'`），`failedCount: failed`。

- [ ] **Step 1: Update failing tests to new contract (RED)**
- `queue_launcher_test.dart` 第 52 行改为 `expect(container.read(messageToastProvider)?.message, contains('正在准备播放器'));`；第 73 行改为 `expect(container.read(importantAlertProvider)?.title, contains('授权已撤销'));`（或该分支 `snapshot.error` 的具体文案，先读测试 55–75 行确认触发的是授权撤销分支），并 `import 'package:minusic/shared/overlay/overlay_providers.dart';`；补一条全分支后 `container.dispose()` 无 Timer 异常保护（`addTearDown(container.dispose)` 已有则无需重复）。
- `batch_genre_sheet_test.dart` 第 91 行改为：`expect(container.read(importantAlertProvider)?.message, '成功 1 项，未变 1 项，失败 1 项'); expect(container.read(messageToastProvider), isNull);`，并补一个全成功组断言走 `messageToastProvider`。

- [ ] **Step 2: Run tests to verify they fail**
Run: `Fw test test/shared/playback/queue_launcher_test.dart test/shared/widgets/batch_genre_sheet_test.dart`
Expected: FAIL（旧实现写 `undoControllerProvider`、新断言读新 provider 为空）。

- [ ] **Step 3: Migrate the 7 lib files and add needed ARB key**
按上面规则改完；在 `app_zh.arb` 添加 `'batchPartialFailedTitle': '部分操作未完成'`、`'view': '查看'`、`'gotIt': '知道了'`（用普通双引号 JSON：`"batchPartialFailedTitle": "部分操作未完成"`），在 `app/` 执行 `Fw gen-l10n`（若 gen-l10n 生成位置不符检查 `app/l10n.yaml` 输出路径），确认 `AppLocalizations.of(context)!.batchPartialFailedTitle` 可用后替换裸中文或统一在封装内引用 `l10n`（`showBatchResultFeedback` 签名不改，调用点传 `l10n.batchPartialFailedTitle`）。

- [ ] **Step 4: Run tests to verify they pass and check zero refs in these files**
Run: `& $DART format lib/shared/ lib/features/backup/ test/shared/widgets test/shared/playback` 后 `Fw test test/shared/widgets test/shared/playback`
Expected: 全部 PASS exit 0。

- [ ] **Step 5: Commit**
`git add app/lib/shared app/lib/features/backup/ui/backup_providers.dart app/lib/l10n app/test/shared/widgets app/test/shared/playback` + `git commit -m 'refactor(feedback): route shared sheets and playback launch to overlay channels'`

## Task 6: 功能页面与播放页迁移（去内嵌错误占位、去撤销、统一 Dialog）

**Files:**
- Modify: `app/lib/features/collections/ui/`：`favorites_page.dart`、`recent_page.dart`、`playlists_page.dart`、`playlist_detail_page.dart`
- Modify: `app/lib/features/library/ui/`：`library_page.dart`、`search_page.dart`、`filtered_tracks_page.dart`、`sources_page.dart`
- Modify: `app/lib/features/settings/ui/settings_page.dart`、`app/lib/features/backup/ui/backup_page.dart`、`restore_page.dart`、`app/lib/features/player/ui/player_page.dart`
- Test（Modify）: `app/test/features/collections/ui/collection_pages_test.dart`、`app/test/features/library/ui/browse_pages_test.dart`、`app/test/features/shell/app_shell_test.dart`

**Interfaces:**
- Consumes: Task 2/4/5 已产出接口、`showConfirmDialog`（已升级外壳，调用处签名不变）。
- Produces: 全 `app/lib` 零 `UndoFeedback`/`InlineFeedbackBanner`/`undoControllerProvider`/`UndoAction`/`UndoTone` 引用（进入 Task 7 删除旧文件的硬前置）。

### 逐文件迁移清单

1. **三处 `showConfirmDialog` 页（`recent_page.dart`、`playlist_detail_page.dart`、`sources_page.dart`）**：`showConfirmDialog` 调用不动（已自动换新外观）；删 `UndoFeedback()`；`recent_page.dart:117` `historyCleared`、`playlist_detail_page.dart:270` `playlistDeleted`、`sources_page.dart:227` `sourcesRemoved` 改 `ref.read(messageToastProvider.notifier).show(...)`（底部消息 Toast）；`playlist_detail_page.dart` 第 209/237 行 `.clear()` 删掉；`playlist_detail_page.dart:222` 移除歌单项原 `UndoAction` → 照常移除并发底部消息 Toast `l10n.playlistRemoved`（无撤销按钮）。
2. **`playlists_page.dart`**：删 `UndoFeedback()`；`_PlaylistNameDialog` 的 `AlertDialog` 换成经 `showAppDialog` 或 `Dialog` 包 `AppDialogShell`（若直接返回给外层 `showDialog` 则保留外层 `showDialog(useRootNavigator: true, barrierDismissible: false)` 并把 `activeDialogCount` 计数纳入：最简单直接改 `showPlaylistNameDialog` 内部为调用 `showAppDialog<T>(context, builder: (ctx) => _PlaylistNameDialog<T>(...))`，把计数与遮罩统一管理）。`_PlaylistNameDialog` 把 `TextField` 作为 `input` 传给 `AppDialogShell`（`labelText` 由壳渲染或 InputDecoration `labelText: l10n.playlistName` 二选一不要重复，`TextField.autofocus: true`、`defaultFocusSecondary: false`、`busy: _submitting`、`errorText: _errorText ?? ''`），保留 `_controller` initState/dispose、`_canSubmit`、`_submit` 的 `CollectionsFailure` → `_failureText` 映射，提交成功 `Navigator.of(context).pop(value)`、失败只 `setState` 更新 `_errorText` **不 pop**，确保 `重名` 内嵌显示且不外溢顶部 Toast。
3. **`playlist_detail_page.dart:65-73` 与 `sources_page.dart:120` 的 `_notice`/`_error` `InlineFeedbackBanner`**：从 Column 删除；在原 `setState` 赋 `_notice`/`_error` 的代码路径改为直接 `ref.read(importantAlertProvider.notifier).show(ImportantAlertData(dedupKey: 'page-error-<page>', title: text, message: ''))`（顶部重要提示，手动关或再次成功时 `resolve`），删除不再使用的 `_notice`/`_error` state 字段与 dismiss 回调（`_error` 若还参与逻辑分支判断，保留字段但不渲染内嵌 widget）。
4. **`favorites_page.dart`**：删第 170 行 `UndoFeedback()`；第 88 行点失联项 `pushMessage(_availabilityText(...))` 改顶部重要提示（`dedupKey: 'track-unavailable'`，`title` 为原因文案）；第 253–262 行 `unavailable > 0` 的 `InlineFeedbackBanner` 从 Column 删除，改为在 `build` 用 `ref.listen` 监听来源 `unavailable` 计数 provider（`select` 取具体 int 值，不要全对象 watch），在 `addPostFrameCallback` 里：值 >0 且与上次不同则 `show`（`dedupKey: 'favorites-unavailable'`，`title: l10n.trackCount(unavailable)`，`message: l10n.availabilityOffline`，`actionLabel: l10n.trackViewSources`，`onAction` 跳原 `context.push('$prefix/sources')`，`keepOpenOnAction: false`），值为 0 时 `resolve('favorites-unavailable')`。
5. **`library_page.dart`**：
   - 删第 264 行 `UndoFeedback()` 和 `_batchFeedback`/`_noticeText`/`sourceRevoked` 三处 `InlineFeedbackBanner` Padding 及第 324 行 `scanFailed` `ListTile` 错误行（若它占文档流高度）。
   - 批量结果 `_batchFeedback`：在原触发赋 `_batchFeedback` 处按 `_batchWarning` 分流——`false` 走底部消息 Toast `show(text)`，`true` 走 `showBatchResultFeedback`（`failedCount: 1` 即顶部重要卡）。
   - `_noticeText` / `sourceRevoked` / `scanFailed`：用 `ref.listen`（在 `build` 里对 Riverpod provider 用 `ref.listen` 合法，ConsumerStatefulWidget 用 `initState` 的 `ref.listenManual` 更稳，选 `initState` + `listenManual` 并保存 `ProviderSubscription` 在 `dispose` 关闭）分别监听对应 provider 的 `select` 值，触发时 postFrame 推顶部重要提示（`actionLabel: l10n.trackViewSources` 跳来源，或 `scanFailed` 用 `actionLabel: l10n.retry`、`keepOpenOnAction: true`、`onAction` 调 `scanAll()`；恢复后 `resolve` 对应 `dedupKey`）。
   - `_showFailures`（第 670 行 `AlertDialog` 内嵌长列表）改为 `showModalBottomSheet<void>`（`useRootNavigator: true`、`isScrollControlled: true`、`showDragHandle: true`、`backgroundColor` 取 `AppOverlayColors` 的 surface），内容带 48×48 关闭按钮和 `ConstrainedBox(maxHeight: MediaQuery.sizeOf(context).height * 0.65, child: ListView...)`；挂到扫描部分失败的顶部重要卡 `onAction`「查看」回调上（或原明细入口）。
6. **`search_page.dart` 与 `filtered_tracks_page.dart`**：删 `UndoFeedback()` 及 import；若页面内有自己的 `pushMessage`（grep 确认，无则不写）：成功转 `messageToastProvider`、失败转 `importantAlertProvider`。
7. **`backup_page.dart:77` 与 `restore_page.dart:165`**：删 Column 中的 `InlineFeedbackBanner`；在原设置 `_notice`/`_warning` 的结果赋值处改为一次性 Overlay 提示：`_warning` 为 true → 顶部重要提示（`dedupKey` 分别 `backup-notice`/`restore-notice`，`title` 短标题、`message` 详情，`actionLabel` null 由右上 × 关）；`_warning` 为 false → 底部消息 Toast `show(text)`。清理仅服务于内嵌条的 state 字段。
8. **`settings_page.dart`（一次性恢复结果）**：保留 `_bannerResult`/`listenManual`/`consume`/`isCurrent` 防重复消费机制，删除 Column 中 `shownResult != null` 的 `InlineFeedbackBanner` 块；在原本采用 `shownResult` 展示的分支里用 `WidgetsBinding.instance.addPostFrameCallback` 发一次 Overlay 提示：无待授权来源 `pendingSourceNames.isEmpty` → 底部消息 Toast `show(l10n.restoreSuccess)`；有待授权来源 → 顶部重要卡（`title: l10n.restoreSuccess`，`message: '${l10n.restorePendingSources}: ${names}'`，`actionLabel: l10n.trackViewSources`，`onAction` 跳当前 branch `/sources` 路径，`keepOpenOnAction: false`，`dedupKey: 'restore-pending-sources'`），发完立即走原有 `consume(result)` 消费（保持原有跳转/回退 `_shownWhileCurrent` 语义不被破坏，改完跑 `backup_app_router_test.dart` 与 settings 测试验证）。
9. **`player_page.dart:119-157`**：
   - 删除 `state.actionFeedback != null` 整块 `_InlineFeedback`（含 `state.canUndo` 撤销按钮）与 Column 里的 `notificationDenied` 文本块；若错误块也移出 Column，一并删除不再使用的 `_InlineFeedback` 类与 `_feedbackText` 函数及 `playerFeedbackKey`（先 `git grep playerFeedbackKey` 确认测试无引用或同步改测试）。
   - **不改 `playerUiControllerProvider`**，在 `initState` 用 `ref.listenManual`（ConsumerStatefulWidget 的 State 内可用 `ref`）监听 `playerUiControllerProvider.select((s) => (s.snapshot.error, s.snapshot.status == PlaybackStatus.deviceLost, s.snapshot.notificationDenied, s.snapshot.position))`——**不，position 字段名以 `PlaybackSnapshot` 实际定义为准且绝不能放进 select！只 select `(s.snapshot.error, s.snapshot.status == PlaybackStatus.deviceLost, s.snapshot.notificationDenied)` 三元组（records 相等按字段值比较，progress tick 不改这三项就不触发回调）**，回调里 `addPostFrameCallback` 检查 `mounted` 后：
     - `error != null`：`importantAlertProvider.show`（`dedupKey: 'player-playback-error'`，`title: l10n.playbackFailed`，`message: snapshot.error!`（为空则 message 为空串）、`actionLabel: l10n.retry`、`keepOpenOnAction: true`、`onAction` 调 `playerUiControllerProvider.notifier.retry()`）；`error == null` 时 `resolve('player-playback-error')`（监听需同时拿到当前完整 snapshot 或同时 select `s.snapshot` 中轻量布尔/字符串元组后回读 `ref.read` 拿 snapshot）。
     - `deviceLost`（且 `error == null`）：推 `dedupKey: 'player-device-lost'`、`title: l10n.deviceLost`、`actionLabel: l10n.resume`、`keepOpenOnAction: true`、`onAction` 调 `togglePlay()`，非断连时 `resolve`。
     - `notificationDenied`：true 时推一次 `dedupKey: 'notification-denied'`（`title: l10n.notificationDenied`，`actionLabel: null`），false 时 `resolve('notification-denied')`；用页面 State 局部 `bool _lastNotificationDenied = false` 记录边沿避免同值重复，初始化时读一次当前值但不要启动即把已拒绝旧状态当新事件乱弹（只响应 false→true 上升沿，测试手动触发 false→true 验证）。

- [ ] **Step 1: Update page/shell tests to fail on old behavior (RED)**
先执行 `git grep -n -E '撤销|undoController|AlertDialog|SnackBar|actionFeedback|InlineFeedback' -- app/test` 列出全部命中点再改：
- `collection_pages_test.dart`：删 3 处点「撤销」按钮恢复数据的旧断言，改为断言无撤销按钮且操作持久生效（测试重命名如 `'removing playlist item persists without undo banner'`）；第 85/88 行 `find.byType(AlertDialog)` 改为 `find.byType(AppDialogShell)`（import `app_dialog.dart`）；加一条「批量加队列完成后 `messageToastCardKey` 出现且列表首行 top 不变」断言。
- `app_shell_test.dart`：第 531–534、735 行点「撤销」断言改为「收藏只有心形状态切换、不出现撤销文本与 SnackBar」；第 563 行测试重命名为 `'playback errors and device loss use top important alert with retry/resume and never SnackBar'`，断言 `importantAlertCardKey` 出现且点卡内重试按钮触发回调、`find.byType(SnackBar)` 为 `findsNothing`、播放页 `playerTimeRowKey` 位置在提示出现前后 `dy` 不变。
- 在 `app_overlay_host_test.dart`（或 player 页面测试）补 Review Focus #1 测试 `'dismissed top error is not reshown by progress ticks until error changes'`：模拟 Notifier/Provider 驱动 error 出现 → 手动 `dismiss()` → 模拟进度值变化导致宿主重渲染 3 次 → 顶部卡仍为 `findsNothing`；随后 `error` 变 null（`resolve`）再变非 null → 卡重新出现。
- `browse_pages_test.dart:85` 若原断言找内嵌错误文案 `'授权已撤销'`，改为在 `importantAlertCardKey` 下 `find.textContaining(...)` 为 `findsWidgets`。

- [ ] **Step 2: Run tests to verify they fail**
Run: `Fw test test/features/collections/ui/collection_pages_test.dart test/features/library/ui/browse_pages_test.dart test/features/shell/app_shell_test.dart`
Expected: FAIL（旧页面尚未迁移到新断言）。

- [ ] **Step 3: Execute the 12-file migration and add any missing ARB strings**
按上面清单实现，只给代码实际引用的文案加 ARB key 并跑 `Fw gen-l10n`（复用现有 `cancel/retry/resume/viewDetails/trackViewSources/playbackFailed/deviceLost/notificationDenied` 优先）。

- [ ] **Step 4: Verify zero old refs and run full Flutter test suite**
执行 `git grep -n -E 'UndoFeedback|InlineFeedbackBanner|undoControllerProvider|UndoAction|UndoTone' -- app/lib` → **期望无任何匹配输出（exit 1）**。
执行 `git grep -n 'AlertDialog(' -- app/lib` → 期望无业务页面直接使用 `AlertDialog`。
Run: `& $DART format lib test` 后 `Fw test --reporter expanded`（此时旧 `undo_controller_test.dart` 测的是尚未删除的旧 controller 文件，应自测仍绿）。
Expected: **全量 `Fw test` 退出码 0**（不允许带着失败测试进 Task 7；若因移除撤销合理失败的个别测试已按契约改对仍失败，查清原因修复）。

- [ ] **Step 5: Commit**
`git add app/lib app/test`（先 `git diff --cached --stat` 核对白名单）+ `git commit -m 'feat(feedback): migrate pages and player to overlay alerts and app dialogs'`

## Task 7: 删除废弃撤销文件、文档/脚本同步与全量+真机验收

**Files:**
- Delete（仅限 D3 已批准的 3 个 Git 跟踪文件，删前列绝对路径）：
  - `app/lib/shared/feedback/undo_controller.dart`
  - `app/test/shared/feedback/undo_controller_test.dart`
  - `app/lib/shared/widgets/inline_feedback.dart`
- Create: `scripts/overlay_behavior_check.mjs`、`docs/qa/reports/2026-12-27-toast-dialog-flutter.md`
- Modify: 根 `AGENTS.md`、`docs/INDEX.md`、`docs/STATUS.md`、`docs/HANDOFF.md`、`docs/product/CHANGES.md`、`CHANGELOG.md`、`docs/eng/TEST-PLAN.md`、`docs/design/DESIGN.md`（补一行「Flutter 实施中普通确认弹窗统一以取消按钮/系统返回关闭」备注）

**Interfaces:**
- Consumes: Task 1–6 已全绿实现。
- Produces: 文档、测试、原型脚本与 Dart 实现一致的交付分支 `feat/toast-dialog-overlay`，推送到远端（不合并 `main`）。

- [ ] **Step 1: Confirm zero references and git rm the 3 tracked files**
在 worktree 根执行 `git grep -n -E 'undo_controller|inline_feedback|undoControllerProvider|UndoFeedback|InlineFeedbackBanner' -- app/` → 确认 0 匹配（除了若注释里提及，则把注释也更新掉）。向日志打印 3 个绝对路径和回退命令（`git checkout 441d565 -- app/lib/shared/feedback/undo_controller.dart app/test/shared/feedback/undo_controller_test.dart app/lib/shared/widgets/inline_feedback.dart`），执行：
`git rm app/lib/shared/feedback/undo_controller.dart app/test/shared/feedback/undo_controller_test.dart app/lib/shared/widgets/inline_feedback.dart`
重跑 `Fw test` → 全量通过 exit 0（记录实际总通过数）。

- [ ] **Step 2: Sync AGENTS.md, authoritative docs and prototype check script**
- 根 `AGENTS.md` 已收敛为指挥规则与指针，不再承载具体反馈条款；v1.12 双通道 Toast（顶部重要、底部消息、无撤销、不占文档流）与 Dialog 契约以 `docs/design/DESIGN.md`、`MOTION.md`、`docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md` 与 `docs/product/CHANGES.md` 为准。
- `docs/eng/TEST-PLAN.md`：反馈行验收从旧「内嵌/撤销」更新为双通道浮层与 Dialog 焦点/锁 busy；`docs/product/CHANGES.md` 追加实施落地行（注明同步 `AGENTS.md` 与 `app/lib` 迁移）。
- `docs/INDEX.md`：把本计划状态改为 `approved` 或 `completed`（按实际完成状态）、登记新 QA 报告与新 `scripts/overlay_behavior_check.mjs`，把 `scripts/prototype_behavior_check.js` 标 `superseded`（说明含旧 v1.10 导航与撤销断言且依赖外部 `agent-browser`，仅归档保留，文件不删）。同步 `docs/STATUS.md`、`docs/HANDOFF.md`、`CHANGELOG.md`。
- `docs/design/DESIGN.md` 弹窗节补一句实施一致性备注：Flutter 模态确认弹窗统一以取消按钮/系统返回关闭（busy 时禁用返回）。
- 编写 `scripts/overlay_behavior_check.mjs`（零 npm 依赖，Node ≥22 内置 `fetch`/全局 `WebSocket`）：
  - 找 Chrome/Edge 可执行路径（优先环境变量 `CHROME_PATH`，再查 `C:/Program Files/Google/Chrome/Application/chrome.exe`、`C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe`）；
  - 临时 profile 路径用 `path.join(os.tmpdir() || 'C:/Users/cried/AppData/Local/Temp', 'lmp-overlay-check-' + process.pid)`，并**强制 `path.resolve` 校验包含盘符/根路径后才传给 `--user-data-dir`**，绝不能让字符串含 `undefined`；参数带 `--headless=new --noerrdialogs --disable-crash-reporter --disable-breakpad --no-first-run`；
  - 用动态空闲端口启动 Chrome，`try { ... CDP Runtime.evaluate 跑断言 ... } finally { kill 进程树（Windows `taskkill /PID pid /T /F`）并删除临时 profile 目录 }`；
  - 断言：`topToastHost` 与 `msgToastHost` 独立存在、顶部 `topLayout=32`、底部 `bottomGap=124`、列表 `deltaY=0`、关闭顶部不影响底部、D1 宽 320 圆角 24 按钮 48、D2 重名不外溢顶部、`validate_design.py` 也不受影响；打印 JSON 结果，有失败 `process.exit(1)`。
  - Run: `node scripts/overlay_behavior_check.mjs` → 输出全通过 JSON，exit 0。

- [ ] **Step 3: Full local quality gates (record exact exit codes)**
在 `app/` 依次执行并记录命令与原始输出摘要：
1. `& $DART format --output=none --set-exit-if-changed lib test` → exit 0。
2. `Fw analyze` → `No issues found!`，exit 0。
3. `Fw test` → 全量 PASS，exit 0。
4. `& .\android\gradlew.bat -p android testDebugUnitTest lintDebug lintRelease`（在已设 `JAVA_HOME` JDK 21 与独立 `GRADLE_USER_HOME` 下；若 PowerShell 传 `-p` 目录不对，改在 `android/` 下执行 `& .\gradlew.bat testDebugUnitTest lintDebug lintRelease`）→ exit 0。
5. `Fw build apk --release`（带 pub 重写 `GeneratedPluginRegistrant.java`，避免 release 编入 dev `integration_test`）→ exit 0；计算 APK 字节数与 SHA-256，并用 `keytool -printcert -jarfile` 或 `apksigner verify --print-certs` 确认签名证书 SHA-256 与 `docs/HANDOFF.md` 记录的官方证书 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce` 一致（不一致先停并报告，不强行改签名配置）。
6. 仓库根执行 `python scripts/validate_design.py` → exit 0（所有相对链接必须存在）。

- [ ] **Step 4: Independent read-only review and fix loop**
派 1 个独立复核 subagent（只读、不改文件），输入为本分支 `git diff 441d565..HEAD -- app/` 与本方案、批准规格路径，要求双结论：Spec 符合性（✅/❌）+ 代码质量（Critical/Important/Minor 清单）。Critical/Important 回到当前实现会话修复并重跑受影响测试 + `Fw analyze` + `Fw test` 全量，直到 **0C/0I**，把复核结论与修复 commit 哈希记入验证报告。

- [ ] **Step 5: Android 15 真机验收（严格遵守小米安装规矩）**
连接 Xiaomi `2201122C`（`adb -s ae7b51b1`）。安装时先自己尝试点击 MIUI「同意安装」（包名 `com.lbe.security.miui`）；若做不到或持续 `INSTALL_FAILED_USER_RESTRICTED`，**立即停下告知维护者，等维护者回复后再安装**，不清库（用 `adb install -r`）。
真机验证矩阵（每条留截图或录屏证据，记录功能点、拍摄时间、系统版本 `Build.VERSION.RELEASE/SDK`、APK 版本名/包名、结果与报告编号）：
1. 底部消息 Toast：批量加入队列/歌单后在小唱片上方弹出、3s（带查看 4.5s）消失，列表行零位移；设置页底部留距不压系统手势条。
2. 顶部重要 Toast：模拟来源离线/单曲不可播 → 状态栏下方左红条卡不被挖孔状态栏遮、不自动消失，「×」/横滑/重试成功收起，系统返回不被拦截。
3. 双通道同框互不遮挡；快速连续触发 10 次不同消息只显示最新一条且不闪退。
4. Dialog：删除确认（红按钮与取消默认焦点）、新建歌单真实中文输入法重名报错内嵌且键盘不遮输入框、恢复备份 busy 期间物理返回键与遮罩点击均不关框、失败留在框内提示。
5. 2.0× 系统字体与系统「减少动态效果」下无 Overflow、无位移弹跳；TalkBack 开启实测播报与焦点归还（若本机无法稳定自动读屏断言，录屏并标「需维护者耳听确认」）。

- [ ] **Step 6: Write QA report, commit and push branch**
将命令与退出码、测试通过数、独立复核 0C/0I 结论、APK SHA-256 与证书一致性、真机证据路径与未测项写入 `docs/qa/reports/2026-12-27-toast-dialog-flutter.md`（同步把文件名中的日期和 `docs/INDEX.md` 中的链接对齐为真实日期，**不要留 `2026-12-27` 占位符**），跑 `python scripts/validate_design.py` exit 0。
`git status --short` 逐项核对白名单后提交并 push `feat/toast-dialog-overlay`（按前文「工具链与命令约定」处理代理凭据/REST 备用推送；push 后 API 核验远端分支 SHA 与本地一致）。

---

## 3. 回滚与恢复方案

- 实现完全隔离在 `feat/toast-dialog-overlay` 分支和独立 worktree `lmp-overlay-impl` 中，`main` 与主工作副本 `local-music-player`（`design/circular-home-v2`）均不动，回滚影响面为零。
- 单任务回滚用 `git revert <commit>`（保留历史、不 reset）；删除的 3 个旧文件可用 Task 7 第 1 步打印的 `git checkout 441d565 -- ...` 精确恢复。若整个方案放弃，分支保留归档即可，绝不执行 `git reset --hard` 或删分支。
- 本模块不改 Drift 数据库结构与持久化格式，新版与旧版覆盖安装互不影响数据；但「去撤销」后，用户执行过的删除/移除不再提供 4.5 秒回退按钮，关键破坏性动作（删除歌单、清空最近、移除来源、备份覆盖）均有前置 `AppDialogShell` 确认或恢复前安全备份兜底。

## 4. 执行方式建议（待维护者拍板）

- 项目 `docs/eng/MULTI-AGENT-WORKFLOW.md` 仍为 **`review`（未批准）** 状态，按 `CONTRIBUTING.md` §3.1 与根 `AGENTS.md` 不能在批准前据此派发多 Agent 实现任务。
- 且 Task 1 → 2 → 3 → 4 → 5 → 6 之间接口强串行依赖（颜色 → Notifier → 卡片 → 宿主与 Dialog → 面板迁移 → 页面迁移），并行写多组代码只会争改 `l10n` 和 `app/lib` 共享文件。
- 因此推荐 **Native 串行执行（`executing-plans`）**：由维护者指定的一个会话（本会话继续，或维护者另开的独立会话读取本计划）在 `lmp-overlay-impl` worktree 内逐 Task 执行 TDD，Task 7 第 4 步再派 1 个只读独立复核 subagent 做整支双结论复核。