---
id: QA-DEVICE-TEST-NON-TABBAR-20261227
title: 非 Tab 栏原型样式与 v1.12 弹窗 Android 实机测试报告
status: completed
owner: 项目维护者
version: 1.0.0
updated: 2026-12-27
supersedes: null
tags: [qa, device-test, android, prototype, overlay, non-tabbar]
---

# 非 Tab 栏原型样式与 v1.12 弹窗 Android 实机测试报告

## 1. 结论与范围

- 结论：在真实手机 **Xiaomi 2201122C（zeus，Android 15 / SDK 35，系统 `OS3.0.3.0.VLBCNXM`，分辨率覆盖 1080×2400、密度 420dpi，逻辑宽 411.4dp，系统字体缩放 1.0）** 上完成了非 Tab 栏模块与 v1.12 Toast/Dialog 的真机覆盖安装、页面交互与截图/像素/媒体状态实测。**整理后的有效断言 53 项全部通过（53 passed / 0 failed）**；实机过程发现并修复了 3 个此前模拟器/单元测试未捕获的真实缺陷。
- **Tab 栏模块仍严格未动**：`app/lib/shared/widgets/floating_nav_bar.dart` 与 `app/lib/core/router/app_shell.dart` 相对 `main` 保持 0 字节改动；实机截图中底部仍是旧 `FloatingNavBar`（含文字标签「音乐 / 我的」与播放页旧壳上下一曲/中央钮），这是按要求保留的现状而非缺陷。
- 数据安全：覆盖安装统一使用 `adb install -r`（保留数据，未卸载、未清数据）；测试临时歌单 `QaTempList`、`DupTest` 均已通过 UI 删除清理干净（实测残留计数 0，原歌单「灵笼」未动）；主题已恢复测试前「浅色」（恢复后背景像素均值 `[228.5, 232.8, 234.9]`），播放状态恢复暂停、模式恢复顺序播放。

## 2. 环境与构建物

- 分支：`design/prototype-align-v112`（从 `main` `f3e965a` 切出）。
- 本地构建：`flutter build apk --release`（Flutter 3.50.4 / Dart 3.14.4，JDK 21），release 正式签名证书 SHA-256 为 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`（与官方指纹一致）。
- 分阶段 APK（对应测量阶段）
  - APK-1（初始分支版，SHA-256 `35E53F61…725C5`）：初轮曲库/搜索探测，发现搜索键盘收起漂移。
  - APK-2（含键盘视口修复，SHA-256 `38608DCE…16C50`）：P1 曲库/搜索全部 10 项验证在此版通过。
  - APK-3（菜单文案对齐 `手动分类`/`选择歌曲`，SHA-256 `76047380…6D0`）与 APK-4（播放页图标按钮语义去重，SHA-256 `B404802F…2AB22`）：分类/歌手/菜单/沉浸详情各阶段测量。
  - **最终 APK（含全部实机修复，SHA-256 `43486C97BDA3E0E38A414C3EEDA785B78B8173038A0A7837F8372EE1BF4BA274`）**：播放页真播放/转子/唱臂测量、全部弹窗与删除 Toast 验证、重名框内错误与深色 Toast 验证、恢复清理均在此版实跑通过。

## 3. 实机发现并修复的 3 个真实缺陷（均已补自动测试回归）

1. **键盘收起导致搜索页搜索框位置漂移（违背「位置尺寸不变」契约）**：真机上按系统返回先收起键盘时，`CustomScrollView` 视口高度随键盘收放动画变化，内部偏移被修正，搜索框从 `cy=359px` 漂移到 `cy=197px` 且标题被滚走。修复：`SearchPage` 用 `OverflowBox` 锁定滚动视口高度为屏高减状态栏高度（不随键盘 inset 变化），并设 `keyboardDismissBehavior: onDrag`。真机复测 `beforeCy=359 → afterKbdCy=359`、标题仍在（见 `03_search_after_keyboard_close.png`）。新增 Widget 回归用例 `keyboard inset changes do not drift search box position`。
2. **删除歌单完成 Toast 刚弹出即被路由跳转清掉**：`PlaylistDetailPage._delete` 原先先 `messageToastProvider.show(...)` 再 `context.go(...)`，而 `AppOverlayHost` 按契约在路由路径变化时清理旧底部消息 Toast，导致删除完成提示一闪即灭。先用新增 `test/features/collections/ui/playlist_delete_toast_test.dart`（挂完整双路由与 `routeListenable` 的 `AppOverlayHost`）复现红灯（跳转后找到 0 个 Toast），再改为先 `context.go` 在 `addPostFrameCallback` 中发出完成 Toast，测试转绿。真机实测跳转回歌单列表后白色胶囊可见（`19_playlist_deleted_toast_after_nav.png`，底距 141.3dp 含底部安全区，符合 124dp+安全区契约）。
3. **播放页模式/收藏/更多按钮产生两份同名无障碍节点**：外层 `Semantics(label:)` 叠加内层 `IconButton(tooltip: label)` 在 UIAutomator 树中每个按钮出现两份同名标签（读屏重复）。改为外层单一 `Semantics`（带 `label/onTap/selected/enabled`）+ 内层 `ExcludeSemantics` 的 `InkWell`；真机复测模式按钮语义节点数由 2 降为 **1**。
- 附带按原型原文对齐菜单文案：「编辑分类」→「手动分类」（复用 `genresPanelTitle`），「选择」→「选择歌曲」（新增三语 ARB `selectSongLabel`），均已在真机菜单顺序断言中核对。

## 4. 关键实机测量结果（53/53 通过，完整数据见证据 JSON）

| 分组 | 通过/总数 | 代表性实测数值（逻辑像素换算 1dp=2.625px） |
|---|---|---|
| P1 曲库与搜索 | 10/10 | 搜索框高 52.19dp、宽 375.62dp（=411.4−36）、左内边距 17.9dp；无排序控件；当前曲封面遮罩内白色律动像素 >700；未滚动进入搜索 `cy` 359→359（差 0px）；吸顶 `cy` 196 → 搜索页 197（差 **0.38dp**）；键盘收起后仍为 `cy=359` 且标题在；`全部` 范围搜 `Old` 命中 `Old City / Old City Market`；歌手范围多选不进入；左返回恢复曲库吸顶 `cy=196`（差 0px） |
| P2 菜单、分类、歌手与沉浸详情 | 25/25 | 菜单 7 项 Y 坐标严格递增（收藏→下一首播放→添加到队列→加入歌单→手动分类→选择歌曲→歌曲信息）；下一首/队列开关 ON/OFF 原地切换且不关菜单、无撤销横幅；收藏切换后恢复；分类卡横向边框像素高度约 88dp、卡距 100.2dp（88+12）；歌手圆图项高 **156.2dp**；详情返回/搜索圆钮 48dp（`[47,123,173,249]`、`[907,123,1033,249]`）；44% 头图底 1056px（=2400×0.44）标题底精确 **998px**；底部渐变均值 RGB `[30.8,41.3,46.7]`；0 选批量按钮 `enabled=false` 高 48dp，内联面板非模态；全选后按钮启用、加入播放队列出底部消息 Toast 且退出多选；页内搜索空词零内容、取消恢复详情 |
| P3A 播放页黑胶与真实播放 | 4/4 | 唱机 Semantics 尺寸精确 **240.0×240.0dp**；唱机底到工具行间距 **112.0dp**、进度滑杆顶与工具行底间距 **0.0dp**；用 `dumpsys audio` 的 `AudioTrack state:started` 驱动状态（避开旧壳小唱片常转导致 `uiautomator` 10s 空闲超时）：播放态两帧黑胶标签像素差 **6434**（旋转），暂停态两帧黑胶标签像素差 **0**（冻结）；唱臂框播放 vs 暂停像素差 **11741**、暂停 vs 暂停差 **0** |
| P3B 弹窗与浅色 Toast | 7/7 | 输入歌单 Dialog 卡片宽 **320.0dp**、取消/创建按钮均 **128.8×48.0dp** 等宽差 0px、输入框自动聚焦、键盘弹出时创建钮底 1371px 不被遮挡；D1 删除确认文案准确、按钮 48dp 等宽、危险按钮填充像素 RGB **`[180, 72, 60]`（精确 `#B4483C`）**；点取消后歌单保留；确认删除后回列表底部完成 Toast 正常保留可见 |
| P3C 重名错误、深色 Toast 与恢复 | 6/6 | 重名提交后 `已有同名歌单…` 错误显示在弹窗内部、弹窗保持打开、输入框保留 `DupTest`（见 `23_dialog_duplicate_inline_error.png`）；外观切深色即时生效（背景均值 `[41.0,51.4,58.2]`）；深色消息 Toast 匹配到 `#24323B` 像素 **16854 个**、亮色文字像素 1990 个（`24_dark_message_toast.png`）；主题恢复原浅色、测试歌单残留 0、播放恢复暂停与顺序模式 |

- 结构化结果文件：`docs/qa/evidence/2026-12-27-non-tabbar/device_results.json`（53 passed / 0 failed）。
- 证据目录：`docs/qa/evidence/2026-12-27-non-tabbar/`（保留 24 张关键验收 PNG；中间诊断截图已移动归档至 `E:/deepseek-harness/_archive/2026-12-27-lmp-device-test-intermediate/unused-evidence-intermediates`，回退方式：将其移动回原证据目录即可）。

## 5. 本地自动门禁（修复合入前最后一次实测）

- `dart format` / `dart format --output=none --set-exit-if-changed lib test`：`Formatted 167 files (0 changed)`，exit **0**。
- `flutter analyze --no-pub`：`No issues found!`，exit **0**。
- `flutter test --no-pub`：**343/343** 全部通过（`All tests passed!`，含新增搜索键盘不漂移与删除 Toast 不丢失 2 个回归测试），exit **0**。
- `python scripts/validate_design.py`：`DESIGN VALIDATION PASSED`，exit **0**。
- 远端 CI：上述实机修复与报告提交 `7b5955a` 触发的 GitHub Actions [flutter-ci run 52074749316](https://github.com/lemonsleet/minusic/actions/runs/52074749316) 实跑 **success**（8m18s，format `--set-exit-if-changed`、`flutter analyze`、`flutter test`、原生 `testDebugUnitTest` 与 `flutter build apk --debug` 全部 ✓）。

## 6. 未测与剩余边界（如实声明）

- **TalkBack 真机读屏未开启实测**：本轮核验的是 UIAutomator 语义树属性（label/selected/enabled/focused 与去重后的节点数量），未开启系统 TalkBack 用手势逐项听播报；`desc` 如 `"浅色\n浅色"` 来自标签与文本合并，建议后续 TalkBack 专项时复核读屏措辞。
- **音频引擎快照恢复边角（非本轮 UI 改动范围）**：测试中发现冷启动恢复的历史暂停快照（`01.夜曲` 3:03）与系统旧 `MediaSession` 残留条目并存，点恢复态中央播放钮偶发不起播；而从列表点新鲜曲目（`playTracks`）或播放中状态切换 `AudioTrack` 均正常出声（`AudioTrack` 峰值振幅正常、非零输出）。这属于既有 `PlaybackController` / `just_audio` 恢复与 MediaSession 行为（本轮未改音频引擎），记录给后续播放专项排查。
- **Tab 栏三态与 R34 底座仍属导航模块**：本轮按要求未改，实机看到的底部旧胶囊栏即现状。
- **测试自动化环境注意事项**：旧壳 `FloatingNavBar` 暂停时也持续旋转（`app_shell_test` 的 `paused vinyl keeps rotating`），导致 `uiautomator dump` 每次等 10s 空闲超时；小米多输入设备下 `input touchscreen tap` 偶发不被路由而通用 `input tap` 稳定。后续做 Android UI 自动化时建议直接用 `input tap` 与 `dumpsys audio`/截图轮询替代长 `uiautomator` 等待。
- **临时脚本与日志归档**：本轮全部临时脚本与中间日志已整体移动归档至 `E:/deepseek-harness/_archive/2026-12-27-lmp-device-test-scratch`（工作区不保留临时调试文件；回退方式：将整个目录移动回 `E:/deepseek-harness/work-workspace/lmp-device-test-scratch`）。
