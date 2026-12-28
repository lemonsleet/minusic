---
id: QA-TABBAR-PROTOTYPE-PARITY-20261227
title: Tab 栏原型还原、小唱片点击续播与飞入变形自动化验收报告
status: device-smoke-verified
owner: 项目维护者
version: 1.1.0
updated: 2026-12-27
supersedes: null
tags: [qa, tabbar, widget-test, prototype, device-smoke]
---

# Tab 栏原型还原、小唱片点击续播与飞入变形验收报告

## 1. 结论与范围

- 分支：`feat/tabbar-prototype-parity`，独立 worktree `E:\deepseek-harness\work-workspace\local-music-player-tabbar`，自 `main` `673e675` 切出。
- 首版（versionCode 5）于 2026-12-27 20:06 在 Xiaomi 2201122C（Android 15 / API 35）覆盖安装并由维护者实机体验。实机反馈：未播放状态点小唱片没有播放音乐；进入播放页后不应再显示小唱片，应为纯色播放/暂停按钮；点击小唱片应有小唱片移动放大成为大唱片、原位置变成播放/暂停按钮的动画。
- 据此修订：① 非播放页点小唱片，正在播放只打开播放页不暂停；暂停/错误/设备断开且已有当前歌曲时先恢复播放再打开；无当前歌曲时按当前模式从全部音乐起播再打开；② 播放页底部改为 56dp 纯色 accent 播放/暂停按钮（无封面、无进度环）；③ 新增 420ms 小唱片→大唱片飞入放大过渡，原锚点按钮立即显示，飞行期间真实大唱片隐藏且不进入读屏，减少动态跳过飞行。
- 本轮修订代码已通过本地全部门禁，并已构建最终 `0.2.0+7`（versionCode 7）签名包覆盖安装到 Xiaomi 2201122C。真机验证：暂停态在「我的」页点击小唱片（命中点 540,2165）后 `AudioTrack state:started` 出现，截图 02 显示已进入播放页且底部锚点为纯色 accent 按钮（区域 `[466,2090][614,2237]` 内 accent `#477585` 像素 16388/21756、白色图标像素 236，无封面/进度环）。同时发现并修复小唱片上半圆超出 62dp 底座父容器导致点击未命中的问题（v6 上点按未响应）；修复后外层命中区扩为 90dp 并补回归测试。飞入动画的逐帧真机观感、减少动态、TalkBack 等仍待维护者体验验收，不宣称可发布。
- 未修改播放引擎、曲库扫描、数据库；未修改原型文件。（2026-12-28 更正：本轮改动已提交 `5637654` 并合入 main `d2f580d`，下文未提交/未合并为当时状态。）

## 2. 环境与工具链

- 系统：Windows；Flutter 3.50.4 / Dart 3.14.4（`E:\deepseek-harness\work-workspace\.tools\flutter-3.50.4`）。
- 工作目录：`E:\deepseek-harness\work-workspace\local-music-player-tabbar\app`。
- 依赖：`flutter pub get` 退出 0。
- 设计校验：`python scripts\validate_design.py` 在 worktree 根目录执行。

## 3. 自动化结果（2026-12-27 修订后本地实跑）

| 门禁 | 命令 | 结果 |
|---|---|---|
| 格式 | `dart format --output=none --set-exit-if-changed lib test` | `Formatted 166 files (0 changed)`，exit **0** |
| 静态分析 | `flutter analyze --no-pub` | `No issues found!`，exit **0** |
| 全量测试 | `flutter test --no-pub -r compact` | **359/359 全部通过**（`All tests passed!`），exit **0**（01:30） |
| 底栏组件测试 | `flutter test --no-pub test/shared/widgets/floating_nav_bar_test.dart` | **5/5 通过**，exit **0** |
| 起播顺序测试 | `flutter test --no-pub test/features/player/domain/playback_start_order_test.dart` | **4/4 通过**，exit **0** |
| Shell 测试 | `flutter test --no-pub test/features/shell/app_shell_test.dart` | **39/39 通过**，exit **0** |
| 备份路由回归 | `flutter test --no-pub test/features/backup/ui/backup_app_router_test.dart` | **2/2 通过**，exit **0** |
| 设计校验 | `python scripts\validate_design.py` | `DESIGN VALIDATION PASSED`，exit **0** |

## 4. 覆盖范围

### 4.1 几何、绘制与主题（`floating_nav_bar_test.dart`）

- `buildNavShellPath()` 边界 208×62（±0.05dp）、R34 凹槽内部不填充、槽底以下填充、左右肩弧与圆角区域填充。
- `NavShellPainter` / `NavProgressRingPainter` 的 `shouldRepaint` 输入比较。
- 进度环真实像素采样（`PictureRecorder.toImage`，在 `tester.runAsync` 中执行）：顶部 accent、底部/左侧不透明白轨道、圆心透明——验证 r30.5 / 轨道 3.6 / 进度 2.6。
- 默认亮/暗、拟态亮/暗、玻璃亮/暗六组底座填充/描边颜色精确值；亮/暗进度环轨道色。
- 播放页模式：仅 `navPlayerButtonKey` 56×56 accent 纯色圆形按钮；无 `navDiscSurfaceKey` / `navDiscProgressKey` / `navDiscCoverKey`；语义标签为「暂停」。

### 4.2 Shell 几何、三态与动效（`app_shell_test.dart`）

- 首页/我的共用同一 208×62 底座；小唱片 56×56，顶部 = 底座顶部 - 28dp，水平居中；左右槽 56×48、内缩 8dp、顶 7dp；胶囊 44×34；激活胶囊 accent、非激活透明；切换 /mine 底座/小唱片矩形不变；无文字 Tab。
- 暂停态点小唱片：产生 1 次 toggle，状态 paused→playing，进入 PlayerPage；底部控件矩形与锚点不变，Tab 层透明度 0，小唱片/封面/进度环不再存在，只有 56×56 accent 纯色按钮，语义「暂停测试歌曲」。
- 播放中从首页、我的、详情点小唱片：只进入 PlayerPage，引擎命令为空（不暂停、不重播）。
- 播放中在详情页/悬浮态：Tab 层透明度 0、小唱片保持 vinyl 底、封面 1、无小唱片图标叠层；点按打开 PlayerPage 且不产生播放命令。
- 暂停的当前曲目在详情页点小唱片：恢复播放并进入 PlayerPage，语义变为「暂停测试歌曲」。
- 飞行测试（390×844）：点小唱片后 `navDiscFlightKey` 出现，早期宽度 > 56dp，随后宽度继续增大且 center.dy 上移，原锚点 `navPlayerButtonKey` 已存在且 `navDiscSurfaceKey` 不存在；500ms 后飞行层消失、PlayerPage 可见、真实大唱片宽度大于飞行中尺寸。
- 小唱片上半圆命中回归：点击 `navCenterKey` 中心上方 20dp（超出 62dp 底座父容器的旧命中区）仍能进入 PlayerPage 并显示纯色按钮；实现把底栏外层容器高度改为 90dp（56dp 唱片 + 28dp 上方外露 + 6dp 槽底余量）以覆盖完整唱片。
- 减少动态：跳过飞行层，PlayerPage 与大唱片直接显示，底部纯色按钮存在；大唱片转子在 1s 内角度不变。
- 播放页内点纯色按钮：1 次 toggle，playing→paused，语义变为「播放测试歌曲」；快速 5 连点产生 5 个唯一 requestId。
- 非播放页小唱片旋转：播放时角度变化；暂停后 500ms 不变；恢复播放后继续变化。
- 冷启动（无当前歌曲）在首页/详情点小唱片：调用 `playTracks` 从全部音乐按当前模式起播（顺序保持曲库顺序、随机随机首曲领起且队列覆盖全部曲目），并进入 PlayerPage。
- 空曲库：打开空播放页，不起播；冷启动连点两次只调用一次 `playTracks`。
- 播放页大唱片转子在减少动态下静止；原 360/390/480dp 与 2.0× 字体适配、进度间距、菜单等存量测试全部通过。

### 4.3 纯函数（`playback_start_order_test.dart`）

- 空库各模式为空；顺序/列表循环/单曲循环保持曲库顺序并返回新列表；随机模式把随机首曲轮转到队首且其余曲目保持相对顺序；队列引擎在 shuffle 模式下从随机首曲出发恰好访问每首一次并保持 shuffle 模式。

## 5. 视觉核对

- 临时 golden 预览检查了 `PlayerDiscFlightVisual` 四个阶段（56dp 小唱片、120dp/45%、220dp/75%、324dp 完成）与 390dp 宽下的三态底栏；确认变形过程底层大唱片不透明、无发灰；临时测试与预览 PNG 已删除。
- 首版实机截图：`docs/qa/evidence/2026-12-27-tabbar/01_installed_library_tabbar.png`（显示首版 tabbar 渲染）。
- 修订版实机截图：`docs/qa/evidence/2026-12-27-tabbar/02_v7_paused_tap_enters_player_solid_button.png`（1080×2400，673,343 bytes；暂停态在「我的」页点小唱片后进入播放页，底部为纯色 accent 播放/暂停按钮）。像素统计见 §1；飞入过渡的中间帧在真机上未逐帧抓取（420ms 过短），其几何与阶段由 Widget 测试覆盖。

## 6. 首版实机安装记录（2026-12-27 20:06，versionCode 5）

- 设备：`ae7b51b1` / Xiaomi `2201122C`（`zeus`），Android 15（API 35）；安装前 versionCode 4。
- 构建：`flutter build apk --release --build-name=0.2.0 --build-number=5`，exit 0，产物 67,710,264 bytes，SHA-256 `339D9A377D586F2904770FF60A1FC3DDBA581A48AB1A0E37D1477CEED51E30A4`。
- 签名：`apksigner verify --print-certs` 证书 SHA-256 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`，与官方发布证书一致。
- 安装：`adb -s ae7b51b1 install -r deliverables/minusic-tabbar-parity-0.2.0+5.apk` → `Success`；`dumpsys package` 显示 versionCode=5、versionName=0.2.0、lastUpdateTime=2026-12-27 20:06:31；启动后 `topResumedActivity=com.lemonsleet.minusic/.MainActivity`。
- 实机截图可见新底栏；随后维护者反馈未播放时点击不播放、播放页应改纯色按钮并增加飞入变形，促成 §1 的修订。

## 6.1 最终修订版安装与真机验证（2026-12-27 20:48，versionCode 7）

- 构建：`flutter build apk --release --build-name=0.2.0 --build-number=7`（JDK 21，`GRADLE_USER_HOME=.tools/gradle-upgrade-home`），exit 0，产物 67,726,644 bytes，SHA-256 `80B539C6DF1E41F54559678716236671E3DBDD8EABB52D24F2C976C3E6336321`；交付路径 `deliverables/minusic-tabbar-parity-0.2.0+7.apk`。
- 签名：`apksigner verify --print-certs` 证书 SHA-256 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`（官方发布证书一致）。
- `aapt dump badging`：package `com.lemonsleet.minusic`，versionCode 7，versionName 0.2.0。
- 安装：`adb -s ae7b51b1 install -r deliverables/minusic-tabbar-parity-0.2.0+7.apk` → `Success`；`dumpsys package` 显示 versionCode=7、lastUpdateTime=2026-12-27 20:48:26。
- 真机验证步骤与证据：
  1. 启动应用，处于首页；`uiautomator dump` 显示小唱片可点节点 `content-desc=当前播放，Old City Market，已暂停，点按打开正在播放`、`bounds=[466,2090][614,2237]`。
  2. 点击「我的」Tab（718,2245）→ 进入我的页；暂停态再次确认小唱片节点 bounds 相同。
  3. 在「我的」页点击小唱片中心（540,2165）→ `dumpsys audio` 出现 `AudioTrack u/pid:10361/26632 state:started`（20:52:00 请求音频焦点）；`screencap` 截图 673,343 bytes（首页约 175KB，已进入大黑胶播放页）；`uiautomator dump` 因播放页大唱片持续旋转无法进入 idle（间接证明播放中）。
  4. 截图底部原锚点区域 `[466,2090][614,2237]` 像素统计（Pillow）：最常见颜色 `(71,117,133)` 共 16,388 像素（占 21,756 的 75%），accent 容差内像素 16,481，白色像素 236（播放/暂停图标），区域中心 (540,2163) 为 `(71,117,133)`；确认播放页底部为纯色 accent 按钮而非带封面/进度环的小唱片。截图存 `docs/qa/evidence/2026-12-27-tabbar/02_v7_paused_tap_enters_player_solid_button.png`。
  5. 验证后通过系统返回、媒体暂停键（KEYCODE_MEDIA_PAUSE）与点击「音乐」Tab 把手机停在首页暂停态（`uiautomator` 显示「当前播放，Opening，已暂停」），供维护者继续体验。
- 真机发现的问题与修复：v6（同代码但外层命中区 62dp）在暂停态点击小唱片上半部未触发。原因是小唱片 top=-28dp 上半圆超出 62dp 父容器，Flutter 命中测试被父容器裁剪；修复为底栏外层高度 90dp（56dp 唱片 + 28dp 外露 + 6dp 槽底余量），并新增点击中心上方 20dp 的 Widget 回归测试；v7 真机点击（命中点在旧 62dp 容器之上）成功续播并进入播放页，验证修复有效。
- 真机未逐项验证：飞入动画中间帧观感、减少动态、TalkBack、不同封面/无封面、错误态恢复、深色/拟态/玻璃切换。上述为后续体验验收项。

## 7. 未测与边界

1. **真机仅完成关键路径冒烟**：v7 已实机验证「暂停态点小唱片→续播+进入播放页+纯色按钮」；飞入动画的逐帧观感、不同封面/无封面、错误态恢复、减少动态与 TalkBack 尚未真机逐项验收。
2. **反向飞回未实现**：本轮只实现进入播放页的小唱片→大唱片飞入；返回时小唱片重新出现并从静止角度开始。
3. **不可播曲目**：冷启动把曲库查询结果全部入队（与既有播放全部一致），未按 `availability == 'available'` 过滤。
4. **并行工作未合并**：`design/prototype-align-v112` 的非底栏对齐改动与 `design/prototype-sheet-edit-vinyl` 的 v1.13 原型/面板/播放页改动不在本分支；集成顺序由维护者决定。
5. **未执行 release 发布、原生 Gradle 单测、CI**：未提交/推送，无远端 CI run。

## 8. 回退说明

- 代码与文档改动均未提交，位于独立 worktree `local-music-player-tabbar` 分支 `feat/tabbar-prototype-parity`；回退只需在该 worktree 丢弃未提交改动（或删除该 worktree/分支），不影响主工作区 `local-music-player` 的改动。
