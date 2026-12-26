# 项目跨会话交接

> 更新时间：2026-12-26。任何 Agent 接续前先读本文件、`docs/STATUS.md`、`docs/INDEX.md` 与 `AGENTS.md`，再按任务读对应权威文档。

## 1. 当前工作状态
- **主干 `main` = `ecb949d`**（已含 M1 Task 1–7、M1.1、Flutter 3.50.4 升级与 v1.11.0 视觉定稿 `7b20ab8`/`ecb949d`）。本地分支不止 `main`（另有 `design/mine-2221`、`design/circular-home-redesign`、`design/mine-settings-v111`），以 `git branch --list` 实时结果为准。
- **维护者 2026-12-26 已确认 v1.11.0 视觉定稿**（「可以了，同步文档然后提交合并到main」，视觉设计已合 `main`；Flutter 按模块分批落地）。
- **当前实现分支 `design/mine-settings-v111`**（自 `main` 切出，未合入 `main`）：已完成「我的 + 设置」组落地，并在维护者指示「开始修吧」后修复了审查发现的全部阻断缺陷与规格/文档不一致项。本地 Flutter 3.50.4 实测 `format` 0 changed、`analyze` 0 issues、`flutter test` **314/314 通过**、`validate_design.py` 退出 0。具体完成项、验证数字与未闭合边界见 `docs/STATUS.md` 与 `docs/superpowers/plans/2026-12-26-mine-settings-v111-repair-plan.md`。
- **tag、GitHub Release、正式分发、合并 `main` 均需维护者当次批准**，冻结中。

## 2. 工具链与本地环境事实（避免踩坑）
- SDK：Flutter 3.50.4 / Dart 3.14.4，位于工作区 `.tools/flutter-3.50.4`（默认 `pwsh` PATH 里没有 `flutter`/`dart` 命令，需用绝对路径 `E:\deepseek-harness\work-workspace\.tools\flutter-3.50.4\bin\flutter.bat` 与 `dart.bat`；旧 3.35.7 保留在 `.tools/flutter`）。
- **多会话/后台测试踩坑（2026-12-26 实测）**：PowerShell 后台任务被 `job_kill` 或包装进程被杀时，子进程 `flutter_tester.exe`、`dartvm.exe`（`flutter_tools.snapshot test`）、`dartaotruntime.exe`（`frontend_server`）可能继续存活并**锁住 `app/build/native_assets/windows/sqlite3.dll`** 或占用测试端口，导致后续测试假死、10 分钟超时或 DLL 删除失败。重跑测试前先清理残留 `flutter_tester` 及测试 `dartvm` 进程并用独占打开 DLL 验证无锁。
- **测试 teardown 顺序（2026-12-26 实测）**：`testWidgets` 的 `postTest` 不变量检查先于 `addTearDown` 运行；带 Drift `.watch()` 的页面测试若只 `addTearDown(db.close)` 而先 `container.dispose()` 或不卸载 widget 树，会卡死或报 pending timer。所有相关测试 harness（`settings_page_test`、`app_shell_test`、`backup_app_router_test`、`backup_pages_test`、`widget_test`、新增专辑/外观测试）已统一为 LIFO 顺序：**先 `pumpWidget(SizedBox.shrink())` 卸载 + `pump(100ms)`，再 `container.dispose()` / `router.dispose()`，最后 `db.close()`**。测试 `MaterialApp`/`MinusicApp` 已显式指定 `locale: Locale('zh')` 或 `localeOverride`（因测试平台默认 `en_US` 会命中官方生成的 `en` locale）。
- Android：Gradle 9.5.0 + AGP 9.3.1 + KGP 2.4.20 + `compileSdk 37`。**原生 Gradle 构建必须设 `JAVA_HOME=E:\deepseek-harness\work-workspace\.tools\jdk-21`**；建议 `GRADLE_USER_HOME=E:\deepseek-harness\work-workspace\.tools\gradle-upgrade-home` 避免守护进程争用（详见 `docs/eng/SDK-UPGRADE-3.50.md`）。
- `GeneratedPluginRegistrant.java` 为 gitignored 生成文件：release 构建前须跑带 pub 的 `flutter build apk --release` 重写，避免 dev 依赖 `integration_test` 混入 release 编译失败。
- 项目代码保留 `package:flutter/material.dart` 并加行级 `// ignore: deprecated_member_use`（Flutter 3.50 库级弃用指向 `material_ui`，未立项迁移）。

## 3. 已合入主干与历史证据（仅作历史追溯）
- `main` 已含 M1 Task 1–7、M1.1、Flutter 3.50.4 升级（Gradle 9.5.0 / AGP 9.3.1 / JDK 21 构建门禁）与 22 个项目级 skills。
- `f2d3b8d` 历史结果：287/287 Flutter 测试、原生 `testDebugUnitTest lintDebug lintRelease`、release APK 构建与证书校验、CI `51890863121` success。**这些数字属于 `f2d3b8d`，不代表当前分支**。完整命令与退出码见 `docs/eng/SDK-UPGRADE-3.50.md` 与 `docs/qa/reports/2026-12-25-m11-ux-firefighting.md`。

## 4. v1.11.0 当前实现进度与同步状态
- 本分支已完成：我的页 2-2-2-1（7 卡骨架/叠放封面/规格字级）、原始标签流派页与详情（`raw_tag_value` 原文聚合）、专辑列表与 REQ-014 沉浸详情、设置 4 组卡片与关于原地展开、282 条三语文案（官方 `gen-l10n` 生成、孤儿 `app_localizations_zh_Hant.dart` 已删）、淡入淡出包络（起播/暂停/防外放/并发序号保护）、外观页材质与壁纸（Repository 取色 + 对比度归一 + 青瓷回退）。
- 底栏三态进度：精确 `/settings` 无底栏（留白 32dp）；除根 `/library`、`/mine` 与 `/player` 外的非设置页均已切换为 `mode-fab`（仅 56dp 小唱片 + 进度环、仅播放旋转、无底槽与侧槽）；根 Tab 栏样式与 `/player` 底栏暂留共享旧壳（与首页/播放页模块协调）。
- **文档已同步范围**：根 `AGENTS.md`（消除 §1.2 禁止暗色/多语言/专辑页提前实现等过时禁令）、`REQUIREMENTS.yaml`（修复 REQ-005/007/016 重复键并用纯 stdlib 脚本 + PyYAML 双验）、`CHANGES.md`、`FUTURE-PAGES.md`、`ARCHITECTURE.md`、`INDEX.md`、`approved.md`、`IMPLEMENTATION-HANDOFF.md`、`STATUS.md`、本文件、`CHANGELOG.md` 与 `scripts/validate_design.py`（新增 YAML 重复键与关键 P0 项校验）。
- **仍未同步/未实现**：首页圆形改版、播放页新版视觉、`/genres` 与 `/artists` 列表样式与歌手沉浸详情、根 Tab 栏 R34 底座纯图标化与 `/player` 底栏；旧手动脚本 `scripts/prototype_behavior_check.js` 未改（含旧断言、未接 CI）。

## 5. 真机与发布边界
- Flutter 3.50.4 升级与 v1.11.0 新实现均**未做 Android 15 真机安装与听感/壁纸/多语言实测**；旧 `0.2.0+4` 真机结论不能替代。千级曲库、SAF 全链路、TalkBack、实体耳机断连未重测。
- 装机受小米系统限制：先尝试自己点击同意，做不到就停下告知维护者，等回复后再装。
- tag、GitHub Release、正式分发继续冻结，等维护者当次批准。

## 6. 下一步
1. 本分支修复提交 `8e89aae` 的 GitHub Actions [CI 51945796505](https://github.com/lemonsleet/minusic/actions/runs/51945796505) 已实跑 **success**（后续纯文档同步提交用 `[skip ci]` 不触发新 run）。后续若有代码改动推送，继续用 `gh run list --branch design/mine-settings-v111 --limit 3` 核对其 CI 结果。
2. 维护者决定是否合入 `main`（需当次批准）与是否安排 Android 15 真机 dogfood（壁纸色/深浅切换/毛玻璃与拟态/繁体跟随系统/暂停淡出与断连听感）。
3. 后续模块按各自已批准方案推进：首页圆形与根 Tab 栏（含 R34 底座、纯图标胶囊、进度环与小唱片仅播放旋转全局收敛）、`/player` 播放页新视觉与三态底栏、歌手详情/歌手列表公共模板（复用已抽出的 `CategoryCoverCard`、`CircleBrowseItem`）、分类页四宫格卡片复用。
4. 多 Agent 并行规范 `docs/eng/MULTI-AGENT-WORKFLOW.md` 与波次计划仍 `review` 待批准；批准前不按该规范派发实现任务。