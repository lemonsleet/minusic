# 项目跨会话交接

> 更新时间：2026-12-27。任何 Agent 接续前先读本文件、`docs/STATUS.md`、`docs/INDEX.md` 与 `AGENTS.md`，再按任务读对应权威文档。

## 1. 当前唯一工作状态
- **弹窗系统 v1.12.0 设计与 Flutter 实施计划（已合入 `main`）**：设计已批准并合入 `main`（原 `design/toast-dialog-system` 分支与 `lmp-toast-dialog` worktree 已合并后清理删除）。后续编码由维护者指定的人直接从最新 `main` 拉实现分支执行。维护者已确认弹窗设计（原话「可以了，就这样定下来」）：① **重要 Toast 顶部悬浮**（状态栏下 8dp、左红条 20dp 卡、亮白暗 `#24323B`、不自动消失、×/横滑/恢复收起、不拦截系统返回）；② **消息 Toast 底部悬浮**（小唱片上方 124dp / 设置页 32dp / 键盘上 8dp、24dp 胶囊、亮白 `#FFFFFF` 暗 `#24323B`、3s/带查看 4.5s 自动消失、默认无撤销）；③ 双槽位可同时存在，全部 Overlay 浮层**不占文档流**，废止旧「全应用零 Toast」与文档流内嵌错误横幅；④ Dialog 明暗两套三模板 + 阻断式错误框（≤320dp、R24、48dp 等宽双按钮、默认焦点取消、busy 锁关闭、框内报错不外溢）。自包含规格：`docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md`；Flutter 实施计划已编写待批准（未写代码）：`docs/superpowers/plans/2026-12-27-toast-dialog-overlay-implementation.md`（`review`），验证报告：`docs/qa/reports/2026-12-27-toast-dialog-design.md`。Flutter `app/lib`、根 `AGENTS.md` 与 `scripts/prototype_behavior_check.js` 未改，待模块实施授权；不合并 main。
- **`main` 已合入全部已完成工作**：`main = f2d3b8d`（由 `feat/task-7-release-candidate` fast-forward 合入并 push `origin/main`），本地仅保留 `main`，远端 `origin/feat/*` 分支未删。
- **维护者历史反馈体验不满意**，随后逐模块重做视觉设计；2026-12-26 维护者已对 `docs/design` v1.11.0 视觉定稿回复「可以了，同步文档然后提交合并到main」确认设计（Flutter 实现本身仍未按新设计落地）。
- **下一阶段真正的工作**是把 `docs/design` v1.11.0 已确认的新设计落地到 Flutter 代码（当前 `app/lib` 仍是旧 UI 与旧底部三槽实现），并同步 `AGENTS.md` 与旧手动脚本 `scripts/prototype_behavior_check.js`；`scripts/validate_design.py` 已在本次同步并退出 0。
- **tag、GitHub Release、正式分发仍冻结**，等维护者当次批准。

## 2. 工具链与本地环境事实（避免踩坑）
- SDK：Flutter 3.50.4 / Dart 3.14.4 / DevTools 2.61.0，位于 `.tools/flutter-3.50.4`；旧 3.35.7 保留在 `.tools/flutter`。CI 已同步 `flutter-version: 3.50.4`。
- Android：Gradle 9.5.0 + AGP 9.3.1 + KGP 2.4.20 + `compileSdk 37`（`platforms;android-37.0` 已安装）+ Java 17 源码级别。**构建必须设 `JAVA_HOME=E:\deepseek-harness\work-workspace\.tools\jdk-21`**（Microsoft OpenJDK 21.0.13.1，AGP 9.3.1 的 lint 调用 `List.removeLast()`，Java 17 会 `NoSuchMethodError`）；系统 Java 17 未改。
- 建议设 `GRADLE_USER_HOME=E:\deepseek-harness\work-workspace\.tools\gradle-upgrade-home`（独立守护进程与构建缓存，`modules-2`/`wrapper` 用 junction 共享只读依赖），避免多会话共享 `~/.gradle` 造成 Kotlin 守护进程死锁与增量缓存重复登记。
- `android/gradle.properties` 设 `kotlin.incremental=false` 规避 KGP 2.4.20 对 Pub 缓存插件源码的 `Could not close incremental caches`；根 `build.gradle.kts` 仅对仓库外第三方子项目禁用 lint 任务；`app/build.gradle.kts` 仅禁用 `local.properties` 的 `PropertyEscape` 误报，release 签名门禁原样保留。
- `GeneratedPluginRegistrant.java` 是 gitignored 生成文件：debug 模式 `pub get` 会写入 dev 依赖 `integration_test` 导致 release 编译失败，必须用 `flutter build apk --release`（带 pub）在 release 模式下重写。
- 49 个文件保留 `package:flutter/material.dart` 并加行级 `// ignore: deprecated_member_use`（Flutter 3.50 库级弃用，指向官方 `material_ui` 包；未迁移、未立项）。`material_ui 1.14.0` 已作为 `go_router`/`flutter_riverpod` 的传递依赖存在，项目代码 0 处直接 import。
- 命令入口：Flutter 用 `dart.exe --packages=<flutter_tools>/package_config.json <flutter_tools.snapshot> <args>` 直调，避开 PowerShell 下 `flutter.bat` 卡锁；`local.properties` 已指向 `.tools/flutter-3.50.4`。

## 3. 已合入内容与验证证据
- 代码范围：M1 Task 1–7（曲库扫描、MetadataReader、播放引擎与后台媒体服务、AppShell 与固定三槽、收藏/歌单/最近/分类、精简设置与安全备份恢复、Task 7 发布候选门禁）+ M1.1 体验救火（非破坏扫描、resume 不自动全扫、在途扫描合并、点歌等待引擎并按当前列表入队、首屏去流派胶囊）+ Flutter 3.50.4 升级 + 22 个项目级 skills。
- M1.1 独立复核历史结论：`m11-final-review` 为 Critical/Important/Minor 均无剩余、Ready for dogfood: Yes；追加修复含原生失败/空 Cursor 协议、SAF fileId、对账取消回滚与提交后补偿、picker 正反 generation 测试、ProviderContainer 生命周期与搜索反馈（基于旧 SDK 3.35.7）。
- 3.50.4 最终验证：`dart format` 141 files 0 changed、`flutter analyze` No issues found、`flutter test` **287/287 passed**（全量并发下曾出现 1 次 `appRouterProvider disposes its router with the container` 偶发 flake，单跑与复跑均通过）、原生 `testDebugUnitTest lintDebug lintRelease` exit 0、`flutter build apk --release` 成功（65,921,508 bytes，SHA-256 `5A0352139D2747FDD43CBF2119FB101E2FF88B4FD75D31C49D2B0FAE72B26175`，证书 SHA-256 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce` 与官方 keystore 一致）。
- CI：同提交 `f2d3b8d` 的 [run `51890863121`](https://github.com/lemonsleet/minusic/actions/runs/51890863121) **success**；`main` push 触发的 `51894639309` 最后查询时 `in_progress`，接续者需复核其最终结论。
- 完整升级命令、退出码、回退与未测项见 `docs/eng/SDK-UPGRADE-3.50.md`；M1.1 报告见 `docs/qa/reports/2026-12-25-m11-ux-firefighting.md`；证据清单见 `docs/qa/evidence/MANIFEST.md`。

## 4. 设计 v1.11.0 与当前实现的差异（下一阶段核心）
- 视觉定稿分支 `design/mine-2221`（自 `main` 切出）经维护者多轮确认后合入 `main`。v1.11.0 要点：
  - 「我的」2-2-2-1 布局（收藏/最近、分类/流派、歌手/专辑、歌单通栏卡，设置齿轮文档流内 48dp）；
  - 底栏三态：Tab 栏只在首页与我的显示，小唱片除设置页外始终显示并带播放进度环（播放页也只留小唱片，切歌暂走系统媒体控制）；设置页底部留白 32dp；
  - 分类与流派同为四宫格封面横卡；歌手与专辑同为去卡片圆图居中名；新增流派与专辑列表及详情路由；
  - 歌手/专辑沉浸详情（44% 头图压状态栏、吸顶返回/搜索、封面取色渐变到手机最底部、居中名、播放全部按当前模式、批量加歌单或加播放队列、页内独立搜索空词下方零内容）；
  - 设置页分组加入歌曲淡入淡出（开关 + 0.5–5s）与多语言，外观独立新页（明暗/跟随系统、默认/拟态/玻璃、5 预置色与跟随壁纸，无预览块）；黑胶唱机播放页与三次贝塞尔肩弧保留。
- 已同步范围：`docs/design/**`（版本 1.11.0、`approved.md` status 改为 `approved`）、`docs/product/PRD.md`、`REQUIREMENTS.yaml`、`ROADMAP.md`（专辑/流派浏览、深色与主题材质配色、淡入淡出、多语言纳入首发 P0 范围；文件夹/歌词/完整队列管理页/M3U 仍后置）、`docs/INDEX.md`、`docs/STATUS.md`、本文件与 `scripts/validate_design.py`（同步了 `top:-28px`、允许 `PAGE-ALBUM` 页面 ID、新底栏字面断言，官方校验退出 0）。
- **未同步范围**：Flutter 代码 `app/lib` 仍是旧 UI；根 `AGENTS.md` 与手动脚本 `scripts/prototype_behavior_check.js`（仍断言旧详情首页槽位/播放页切歌键）未改，实施前需按新设计重写并跑测试与真机证据。

## 5. 真机与发布边界
- 旧 SDK 3.35.7 下 `0.2.0+4` 曾覆盖安装到 Xiaomi 2201122C（Android 15，`ae7b51b1`），未清库；首屏无胶囊、第一首可播、下一首为列表第二首、切回不重扫。该结论不能替代 3.50.4 升级后的真机验证。
- 升级后尚未跑 Android 15 真机播放/后台/断连/权限矩阵；千级曲库、SAF 全链路、TalkBack、API 26–34 实体机也未重测，不新增通过声明。
- **不要重跑无法模拟的受保护蓝牙断连广播**（`AUDIO_BECOMING_NOISY` 不能由 `adb shell am broadcast` 模拟）；需要断连复测时用真实耳机。
- 装机受小米系统限制：先尝试自己点击同意，做不到就停下告知维护者，等回复后再装。

## 6. 下一步
1. 复核 `main` push 触发的 CI `51894639309` 最终结论；若失败先修再继续。
2. 维护者确认 `docs/design` v1.10.0 后，按模块授权同步 Flutter 实现、`scripts/validate_design.py`、`AGENTS.md` 与 `docs/product`；每模块先方案后编码、保留测试与真机证据。
3. 在 Android 15 真机做一次 3.50.4 升级后的冒烟（播放/切后台/权限/真耳机断连），有卡点直接在 `main` 上新分支小步修复。
4. 多 Agent 并行规范 `docs/eng/MULTI-AGENT-WORKFLOW.md` 与波次计划仍 `review` 待批准；批准前不派发实现任务。
5. tag、GitHub Release、正式分发仍冻结，等维护者当次批准。

## 7. 已知边界
- 49 个文件使用行级 `ignore: deprecated_member_use` 保留 `flutter/material.dart`；未迁 `material_ui`，未立项。
- `go_router 18.2.1` 在全量测试并发负载下有 1 次偶发 flake，未定位根因。
- 项目级 22 个 skill 位于 `.dsh/skills/`，仅当会话工作目录为 `local-music-player`（含 `.git`）时 DSH 才会发现它们；11 个不适用件已归档于 `E:/deepseek-harness/_archive/2026-12-25-flutter-skills-cleanup/`。