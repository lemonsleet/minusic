---
id: QA-REPORT-2026-12-31-HYPEROS-CHARGING-RING
title: 播放页唱片区域替换为 HyperOS 全息玻璃充电环（HolographicChargingRing）实施与验证报告
status: verified-pending-owner-visual-review
owner: 项目维护者
version: 1.0.0
updated: 2026-12-31
supersedes: null
tags: [qa, player, hyperos, holographic-ring, shader, impeller, device-verified]
---

# 播放页唱片区域替换为 HyperOS 全息玻璃充电环：实施与验证报告

> **最新追加（2026-12-31 D7 维护者反馈修订，优先级最高）**：维护者对视觉效果反馈「效果可以了」，但要求解决手机发烫问题并去掉中间的百分比和充电信息。本轮已完成**去文字 + 深度功耗重构**，并在小米真机同亮度、同 USB 充电条件下做了严格 A/B 温控实测（原始 CSV 已归档至证据目录）：

## 0. D7 实装功耗与去文字专项验证（真机实测硬数据）

### 0.1 变更内容（已落到代码与测试）
- **彻底移除充电文字**：组件、Demo、播放页删除 `percentText` / `powerText` / `showBoltIcon` / `fontFamily` / `textColor` 及 `HolographicTextOverlayPainter` / `HolographicBoltPainter`；环心恒为清澈玻璃。全仓 Dart 检索确认相关参数 0 残留；真机纯净截图中心（`r/W < 0.13`）白色像素比例实测为 **0.0**。
- **真正的全链路 30 FPS 预算（不只是 CustomPaint 限帧）**：首版限帧用 `AnimationController.repeat()` 节流 `_framePulse` 时，虽然着色器降到 30 次/秒，但活跃 Ticker 仍让 Flutter 合成器以 ~120fps 空跑合成帧（`FrameTiming` 测得 117fps）。最终改为 **`Timer.periodic` 精确帧间隔驱动连续虚拟时间 + 重绘脉冲**（入场/淡出曲线保留 `AnimationController` 但绘制同样只由受控脉冲触发），Flutter 合成器也不再空转；暂停/后台/reduced-motion 时直接取消 Timer（零计时器、零绘制）。
- **图层隔离**：环的 `CustomPaint` 外单独包 `RepaintBoundary`，重绘不会连带重录页面文字与背景图层。
- **Shader 单遍精确解析梯度（光学参数与 v7 保持一致）**：从 5 次有限差分（每次含三角函数、4 次 `exp` 和 `pow`）改为**单次链式求导**（切比雪夫谐波无 `atan`；高斯波包复用同一次 `exp` 同时求值与导数；细波 1 `sin`+1 `cos`），并把光源瓣中心角、驻波谐波系数、波包 `rk/invWk/env` 在 Dart 每帧算一次经预缓存 `UniformVec4Slot` 写入；角度瓣与光晕改用匹配 FWHM 的有理钟形核；粒子先做包围盒粗剔除再做哈希与生命周期计算；高光保留精确半角向量点积 `pow`（由 Dart 预计算半角向量 uniform）。并移除了原每帧 `TextPainter.layout()` 的 CPU 开销。

### 0.2 旧版 vs 最终版温控 A/B 实测（同一台小米 2201122C、屏幕固定亮度 14、USB 充电状态不变、纯净视图连续跑）

> 测试方法：每次测试前先 force-stop App 并熄屏冷却 3 分钟，然后拉起 Demo 进入纯净视图，临时将 `screen_off_timeout` 设为 600s 防息屏（测后已恢复用户原值 `60000`），每 10s 记录一次 `dumpsys battery` 温度与 `/sys/class/thermal/thermal_zone*` 的 `gpuss-0/gpuss-1`（GPU）及 `cpu-1-1`（CPU）温度。原始逐行数据：`docs/qa/evidence/2026-12-31-hyperos-charging-ring/thermal_old_unthrottled_90s.csv` 与 `thermal_optimized_30fps_120s.csv`。
> 说明：USB 充电本身给电池带来约 39.6–42.5°C 的暖底，因此 GPU/CPU 热区温度最能反映 Shader 负载本身；两轮均如实给出起始温度与相对跑前冷却态的升幅。

| 指标 | 旧版未优化（120 FPS + 有限差分重 Shader，90s） | 中间过渡版（仅 CustomPaint 节流 30 FPS，GPU 52°C 平台，90s） | **最终优化版（Timer 全链路 30 FPS + 解析梯度，120s）** |
|---|---|---|---|
| 真实着色器重绘率 | ~120 FPS（饱和运行） | 30 FPS（但合成器仍 ~117 FPS 空跑） | **着色器实测 `30fps`**（45 档实测 46fps、60 档实测 62fps）；光栅 `p50 2.17ms / p90 2.56ms`（注：含面板定时统计帧的合成开销均值参考，纯净无面板态更低） |
| 跑前熄屏冷却基线 GPU | 46.5°C（CPU 51.3°C / 电池 42.8°C） | 44.8°C（电池 39.9°C） | **44.8°C**（CPU 54.4°C / 电池 39.9°C） |
| 0s（刚进入纯净态） | 电池 42.5 / GPU 61.9 / CPU 61.5°C | 电池 39.9 / GPU 51.3 / CPU 57.4°C | **电池 39.6 / GPU 46.1 / CPU 54.7°C** |
| 60s | 电池 43.0 / GPU 65.7 / CPU 63.9°C | 电池 40.1 / GPU 52.0 / CPU 53.3°C | **电池 39.6 / GPU 45.1 / CPU 48.5°C** |
| 90s | 电池 43.3 / **GPU 67.0（仍上升中）** / CPU 64.3°C | 电池 40.1 / GPU 52.0 / CPU 53.7°C | **电池 39.6 / GPU 44.8 / CPU 49.2°C** |
| 末次（120s） | （未跑到，曲线仍在上升） | （未跑到） | **电池 39.6 / GPU 45.5 / CPU 50.3°C** |
| 相对各自跑前冷却基线的 GPU 升幅 | **+20.5°C（46.5 → 67.0°C，未收敛）** | +7.2°C（44.8 → 52.0°C 平台） | **+0.7°C（44.8 → 45.5°C，基本处于冷机基线）** |
| 电池温度变化 | +0.8°C（42.5→43.3） | +0.2°C | **0.0°C（120 秒每一采样点均为 39.6°C，结束时反而低于跑前 39.9°C 基线）** |
| 系统温控电池冷却介入 `mValue` | 13 → 14 | 稳定 11 | **全程稳定 11（未触发额外热节流介入）** |
| 动画运行时 `uiautomator` 空闲态 | 报 `could not get idle state`（管线打满） | 可获取（轻载） | **动画运行中也可正常获取 idle state** |

结论：在**保留用户已认可的全息玻璃视觉效果与光学折射/色散/虹彩/星点**的前提下，最终版连续运行 2 分钟 GPU 与电池温度几乎不偏离冷机基线（GPU 45.5°C 对比旧版 67.0°C，低 **21.5°C**），发烫问题在实机数据上已解决。

### 0.3 尚未执行的耐久项
### 0.4 30 分钟「真实无损音乐播放 + 玻璃环常亮动画」长时 soak 实测（2026-12-31 13:50–14:20 补做完成）

> 本节补齐了此前唯一标注「未做长时耗电 soak」的耐久项。测试在代码基线提交 **`ac7d3bb`**（构建时 HEAD 为干净工作区提交 `e4ba2fc`，其 `app/` 代码与 `ac7d3bb` 零差异）上用 `--profile` 完整播放器（`-t lib/main.dart`）以 `--android-project-arg=ringDemoApplicationIdSuffix=ringdemo` 构建并安装到隔离包 `com.lemonsleet.minusic.ringdemo`，走 §0 的设备锁协议独占真机，结束后自动还原息屏超时与屏幕设置并释放设备锁。正式包 `com.lemonsleet.minusic` 全程未更新（测试后仍 `versionCode=9`、`lastUpdateTime=2026-12-30 16:54:27`）且媒体会话保持 `PAUSED`。

- **测试现场条件**：小米 2201122C，屏幕固定亮度 14、息屏超时临时调为 40 分钟（测试后还原为 60000ms），USB 连接供电（31 个采样全部 `USB powered: true`），播放真实无损曲目 `S-FMT-ALAC`（FLAC/ALAC 无损解码路径）同时保持舞台玻璃环在屏 30 FPS 连续动画。采样间隔 60 秒，共 31 个采样点（t=0..1800s）。
- **原始 CSV**：`docs/qa/evidence/2026-12-31-hyperos-charging-ring/thermal_30min_playback_soak.csv`（SHA-256 `CB80C8F1FC1E7A6AD75696DE07458673617942CA3CCB3EFFE30791D942D6255B`）。

| 指标 | 30 分钟 soak 实测结果 | 结论解读 |
|---|---|---|
| 音乐连续播放 | **31/31 采样点全部为 `PLAYING`，恢复播放干预次数 0** | 30 分钟全程真实播放未中断（测试结束后才手动发一次暂停让手机安静） |
| 玻璃环持续运动与纯净度 | 每 5 分钟抓双帧（t=0/300/600/900/1200/1500/1800s）共 7 次：环带两帧像素差 **13.79–19.96**，内孔差全部 **0.0000** | 连续 30 分钟环动画未冻结、未卡死，环心全程清澈无文字 |
| GPU0 温度 | t=0（刚装包+冷启动瞬态）为 `57.1°C`；**从 t=60s 起至 t=1800s 共 30 个采样稳在 `44.1–48.2°C`**（绝大多数在 45.1–45.8°C），**末值 44.1°C** | 越过首分钟装包/启动尖峰后进入长时热平衡平台，29 分钟无热量累积爬升，末值比 120s 测试（45.5°C）还低 1.4°C |
| CPU 最高核温 | t=0 装包瞬态 `80.0°C`；60s 起落在 **`49.9–58.5°C`** | 核温稳态健康，无随时间上升迹象 |
| 电池温度 | `36.1°C`（起点较凉）→ `40.0°C`（末值），峰值 `40.4°C`（t=1620s 后回落）；分段升幅：前 10 分钟 **+2.6°C**、第 2 个 10 分钟 **+0.8°C**、最后 10 分钟 **+0.5°C** | 升温速率明显收敛并趋于平台（非线性失控升温）；注意本曲线包含 USB 充电输入发热与外放音乐功耗叠加，未单独分离玻璃环贡献 |
| 温控冷却档 `mValue` | 除 t=0 为 10 外，**其余 30 个采样点全部恒为 `11`**（旧版 90s 时从 13 升到 14） | 30 分钟全程无热节流压力，处于低干预档 |
| 电池电量百分比 | **`97% → 94%`**（30 分钟净降 3 个百分点，表观折合约 6 个百分点/小时） | **重要口径限制**：全程插着 USB（`USB powered: true`）电量仍净降，说明本次测试所用 USB 端口的输入电流不足以覆盖「屏幕常亮 + 音乐外放 + 玻璃环 30 FPS」合计负载（或 USB 电流协商受限），故 `-3%` 是「受限 USB 供电下的净缺口」，**不能直接当作拔线纯电池听歌时玻璃环单项的独占耗电**。精确分离玻璃环独占功耗需拔线做「同曲同音量开/关玻璃环」的纯电池 A/B 对照（本次未做，列为后续可选精度项） |

- **原始 CSV 已知字段瑕疵声明（如实披露、不篡改原始文件）**：
  - CSV 的 `battery_voltage_mv` 列在采集脚本中正则匹配 `voltage:` 时误匹配了系统 dumpsys 的 `max charging voltage: 5000000`（单位 µV），导致该列恒为 `5000000`，**无效且已从上述分析中完全排除**；
  - `battery_current_now_raw` 列因该机 `/sys/class/power_supply/battery/current_now` 节点读取为空而全部为空值；
  - 上述报告结论仅使用校验无误的列：`battery_level_pct`、`battery_temp_c`（来自 dumpsys `temperature / 10`）、`gpu0_c`、`cpu_max_c`、`cooling_mvalue_max`、`media_state` 与无损像素差字段。
- **30 分钟耐久结论**：在「真实无损音乐播放 + 30 FPS 玻璃环常亮」组合负载下连续运行 30 分钟，功能稳定（零断播、零冻结、内孔零扰动），GPU 与 CPU 稳态温度平台平坦，未出现发烫导致的温控节流升级；仅电池温度在 USB 充电叠加外放下从 36.1°C 温和升至约 40°C 平台。


- 关联设计/技术方案（阶段一逆向分析 + 阶段二方案）：`docs/superpowers/specs/2026-12-31-hyperos-charging-ring-flutter-design.md`（`SPEC-2026-12-31-HYPEROS-CHARGING-RING-FLUTTER`，`status: approved`，含维护者「方案通过，按推荐来」确认的 D1–D6 决策记录）。
- 证据目录：`docs/qa/evidence/2026-12-31-hyperos-charging-ring/`（各文件 SHA-256、命令与语义断言见该目录 `README.md`）。
- 分支 / worktree：`feat/player-hyperos-charging-ring`，位于独立 worktree `E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring`；切出基点 `origin/main` = `83679d8c76732ce8c6cdfbddd8296ce174a7f7ad`。
- 代码与文档提交状态更新（2026-12-31）：维护者先批准本地 commit（代码基线提交 **`ac7d3bb`**），随后明确批准 push；分支 `feat/player-hyperos-charging-ring` 已推送到 `origin/feat/player-hyperos-charging-ring`（首次推送 HEAD 为 `e4ba2fc`，后续长测文档提交递增）。**未合并 `main`、未打 tag、未建 PR**。

## 1. 交付范围与修改文件边界

### 核心组件与着色器（新增）
- `app/shaders/holographic_charging_ring.frag`：GLSL Fragment Shader（Flutter runtime effect / Impeller，注册于 `app/pubspec.yaml` 的 `flutter.shaders:`）。单次 pass、单次 `drawRect` 内完成全部光学计算：
  - 主玻璃截面 dome + 4 组错峰向外推进的窄高斯玻璃波包（寿命 3.2s 错相，单脊 FWHM 约 13–21px@1200 宽度）+ 连续细径向行波（波长 0.032·S、向外推进）合成高度场 `H`；中心差分求梯度法线。
  - 固定角向光源瓣（右侧 θ≈12° 冰白主瓣 + θ≈53° 右下肩瓣、左侧 θ≈158° 青白主瓣、θ≈337° 深钴蓝瓣、顶部 θ≈299° 紫罗兰瓣与 θ≈189° 紫罗兰过渡、顶部 263° / 底部 97° 暗缺口）；驻波式低频角向形变（净角速度为 0，不整环旋转、不弹跳）。
  - 梯度耦合 RGB 色散（R/G/B 分通道沿局部折射向量差分采样）；玻璃冷蓝吸收着色与低色域冷弧虹彩（青→蓝→蓝紫→紫→粉 ping-pong 色带，抑制黄橙脏色）；Schlick Fresnel、多重内反射亮丝、全反射折射暗带（保证浅底色上也立体可见）、白热芯高光叠加、双尺度柔光与 GPU 哈希星尘粒子（锚点微漂、独立生灭闪烁、稀有星芒）。
  - 内孔零位移与零光效（纯窗口 `smoothstep` 严格趋零）与最外圈半径 `r < 0.44·S`（严格小于正方形内切圆 `0.5·S`）处完全回到原始背景，数学保证无正方形/圆形拼接边界。
- `app/lib/features/player/ui/holographic_charging_ring.dart`：
  - `HolographicChargingRing` 公共参数（按 D7 最终版）：`backgroundImage`（`ui.Image?`）、`progress`、`isAnimating`、`size`、`animationSpeed`、`intensity`、`targetFrameRate`（默认 30），四独立强度 `refractionStrength` / `dispersionStrength` / `iridescenceStrength` / `glowStrength`、`endBehavior`（`freeze` 默认 / `fadeOut`）、`backgroundMode`（`canvasImage` / `pageGradientBlend` 与页面 LinearGradient 精确融合）等。**不暴露任何充电文字参数，环心恒无文字。**
  - 性能实现（D7 最终版）：单一常驻 `HolographicRingPainter` + `CustomPaint(repaint: _framePulse)`，外层包 `RepaintBoundary` 隔离图层；连续虚拟时间由 `Timer.periodic` 以 `targetFrameRate`（默认 30 FPS）精确周期推进并发出重绘脉冲，暂停/后台/不可见/reduced-motion 直接取消 Timer；入场/淡出包络由 `AnimationController` 承担。所有 uniform 用初始化时缓存的命名 `Uniform*Slot` 写入（逐帧零 Map 查找、零新分配对象），`setImageSampler` 显式开启 `FilterQuality.low` 双线性且只在纹理实例变化时重新绑定。环内无任何文字/闪电绘制。
  - 生命周期与无障碍：后台/不可见/`TickerMode` 关闭自动停 Ticker，`MediaQuery.disableAnimationsOf` 下静止并保留玻璃质感；Shader 异步加载失败自动降级为静态多层玻璃环 CustomPainter（不黑屏）；内置静态缓存的已解析 `FragmentProgram`（不缓存跨测试 FakeAsync `Future`）。

### 独立 Demo（新增，不侵入正式 App）
- 入口 `app/lib/main_ring_demo.dart`（独立 `main()`，不修改 `lib/main.dart` 与路由，根带 `ProviderScope`）。
- 页面 `app/lib/features/player/ui/debug/holographic_ring_demo_page.dart` 与高细节程序化测试背景 `debug/holographic_demo_backgrounds.dart`（5 类可选背景：发丝/织物壁纸、网格标尺、花卉色块、极光低细节、无纹理兜底；无需原生相册权限与 asset 文件）：
  - 实时显示折射；4 个独立滑杆调节折射/色散/虹彩/光晕强度（另附整体强度、动画速度、环形尺寸滑杆与重置按钮）；
  - 播放/暂停、重播入场、结束行为（冻结/淡出）、**帧率上限三档切换（30帧省电 / 45帧均衡 / 60帧高刷）**、减少动态预览开关、纯净视图（双击屏幕恢复面板）与实测 `着色器 fps` + 光栅 `p50/p90 ms` 显示（无任何充电文字开关）。
- Android 包名隔离（D5）：`app/android/app/build.gradle.kts` 仅新增 9 行可选属性 `ringDemoApplicationIdSuffix`（需显式传 `--android-project-arg=ringDemoApplicationIdSuffix=ringdemo` 才生效）。已实测**默认 release 构建包名仍为 `com.lemonsleet.minusic`**，Demo 构建包名为 `com.lemonsleet.minusic.ringdemo`。

### 播放页集成（仅唱片区域及批准的连带落点外观）
- `app/lib/features/player/ui/player_page.dart`：
  - 仅将舞台中 `VinylDisc(...)` 替换为 `HolographicChargingRing(...)`，保留 `_discKey` 舞台测量锚点与 `_discSize` 外框尺寸（几何约束不变）、保留原 `onTap` 切播放/暂停与原 `semanticsLabel`（播放/暂停曲目读屏文案）。
  - 按 D4：折射纹理为当前曲目封面解码得到的 `ui.Image`（按 `artworkRef` 缓存、切歌换图竞态保护、旧纹理延后一帧释放；无封面或读取失败时回退纯页面渐变底光），`backgroundMode: pageGradientBlend` 使用与页面 `DecoratedBox` 完全相同的 3 色 `LinearGradient`（stops 0/0.48/1）与实测全局渐变 Rect 无缝融合；环心默认留空、不传充电文字与闪电。
  - `isAnimating: isPlaying`（音乐播放时流动，暂停时冻结当前相位）；移除了仅服务于唱臂的 `_onArmRelease` / `_armChain` / `_dragEntryId` 与下拉手势唱臂避让区（`_canPullStartAt` 仍保留进度条 Slider 避让）。顶部栏、歌名/歌手/收藏、进度条/时间、底部五键、队列 sheet 与页面背景渐变均一行未改。
- `app/lib/features/player/ui/player_disc_flight.dart`（按 D3）：仅将 `PlayerDiscFlightVisual` 飞行终点外观从小黑胶换成玻璃环（420ms 飞行时长/曲线与落点 Rect 逻辑不变），`app/lib/core/router/app_shell.dart` 一行未改。
- `vinyl_disc.dart` 文件与非播放页小唱片全部保留未动。

### 存量测试迁移（按维护者 D2 显式豁免批准，未删测试文件、断言强度不降）
`app/test/features/shell/app_shell_test.dart` 中 6 处依赖播放页大黑胶/唱臂的测试等价改写为玻璃环测试（测试总数不减）：
1. 小唱片飞入播放：落点比对由 `vinylDiscKey` 改为 `holographicChargingRingKey`（仍断言飞行中途宽度递增、终点宽大于飞行中宽度等）。
2. reduced-motion 跳过飞行：仍立即显示 `holographicChargingRingKey` 且无飞行节点。
3. `reduced motion keeps the player ring still but preserves controls`：断言 `HolographicRingPainter.time` 在 1s 内保持不变，**并新增实际操作主播放键触发 `toggle:` 且状态切为 `paused` 的断言**。
4. 播放页五键平行布局：`discRect` 改取 `holographicChargingRingKey`，保留 `width ≥ 300` 与 `titleRect.top ≥ discRect.bottom` 原断言。
5. `ring stage drag with track change mid-drag commits no cut or pause`：保留原「拖拽中途切歌竞态」场景，断言零误指令（`engine.commands isEmpty`）、仍处 `playing`、播放页未被误关。
6. `tapping glass ring toggles play without cutting or seeking in loading state`：断言 loading 下点按玻璃环只产生 toggle/play/pause 类指令，绝不触发 `next:` 或 `seek:`。

新增测试文件 2 个（D7 最终版共 **8 个测试用例**，全量测试 720/720 通过）：
- `holographic_charging_ring_test.dart`（6 项）：GLSL 编译测试；外部参数透传、无充电文字叠层、RepaintBoundary 隔离与点按回调；**`targetFrameRate` 限帧断言**（30 FPS 档在 ~0.96s 内只重绘约 29 次而非 60 次，60 FPS 档约 58 次）；播放推进与暂停冻结不重置；reduced-motion 静止与生命周期暂停停表；真 Shader 初始化并离屏渲染非空像素。
- `holographic_charging_ring_render_test.dart`（2 项）：在 `flutter_tester` 中以 **1200×2608 参考原尺寸**离屏渲染无文字玻璃环，断言**外圈无缝像素差 <1、无文字内孔零扭曲差 <2、网格折射带位移差 >20**。

## 2. 本地门禁与构建验证（全部实际执行、退出码 0）

| 门禁 | 命令与环境 | 实测结果 |
|---|---|---|
| 基线测试 | 基点 `83679d8` 切出后立即跑 `flutter test`（Flutter 3.50.4） | **712/712 通过，exit 0** |
| 格式 | `dart format --output=none --set-exit-if-changed lib test`（最终代码） | **214 文件 0 changed，exit 0** |
| 静态分析 | `flutter analyze --no-pub`（最终代码） | **No issues found!，exit 0** |
| 全量 Flutter 测试 | `flutter test --concurrency=4`（最终代码） | **720/720 通过，exit 0**（基线 712 + 新增 8，存量 0 删除/0 弱化） |
| 原生 Kotlin 单测 | `app/android/gradlew.bat testDebugUnitTest`（JDK 21，Gradle 9.5） | **BUILD SUCCESSFUL，exit 0**（184 tasks） |
| Release 构建与签名校验 | `flutter build apk --release --android-project-arg=minusic.keyProperties=...`（带 pub，引用主工作区既有 keystore 绝对路径配置） | **exit 0**，产出 `app-release.apk`（64.9 MB）；`aapt` 核实包名仍为 **`com.lemonsleet.minusic`**；`apksigner verify --print-certs` 通过，证书 SHA-256 **`8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`** 与正式证书一致。**仅构建验证，未安装到手机。** |
| 设计脚本校验 | `python scripts/validate_design.py` | 文档登记后实跑 **PASSED（exit 0）**（本轮未改设计原型 HTML 与 token，因 D1 决策不动 `2f878c6` 的文档原型） |

踩坑记录（对后续会话有用）：
- release 前若刚构建过 profile，必须跑**带 pub** 的 release 构建重写 `GeneratedPluginRegistrant.java`（仓库 `HANDOFF.md §2` 已知规则，否则 `integration_test` 混入 release 编译失败）。Flutter CLI 传 Gradle `-P` 属性要用 `--android-project-arg=key=value`（直接写 `-Pkey=value` 会被 Flutter CLI 误解析为文件路径）。

## 3. 阶段三 / 四迭代记录（同尺寸渲染 + 真机 Impeller 实测指标闭环）

本会话模型不支持图像输入，因此每一轮迭代都用阶段一同口径的 NumPy 像素测量脚本自动比对（环带蓝覆盖率 `blueFrac(r)`、15° 方位亮度/色相表、FWHM 脊宽、局部 2D NCC 位移场、RGB 通道分离）：

| 版本 | 发现的问题（实测数据） | 调整动作 | 结果 |
|---|---|---|---|
| v1（本地 `flutter_tester` 1200×2608 初版） | 测试截图在 650ms 入场完成前拍摄，`introOpt≈0.03` 导致光效几乎为零 | harness 在 Shader 就绪后再 `pump(700ms)` 测稳态 | 确认光效正常出现，并测得 `intro=1.0` 基准 |
| v2 | 环内蓝带过宽且偏奶白（r=220 蓝覆盖 0.62 vs 参考 0.28）；右侧高光瓣过宽照白了 352° 深钴蓝区；色散/折射位移已在靶区（位移中位 14–17px，R/B 差中位 6.4px、P90 11.6px） | 收紧内外包络、收窄冰白主瓣、独立深钴蓝吸收区与辉光 | 色散中位 6.4px / P90 11.6px（参考中位 1.4–8.2、P90 9.4–14.4），内孔 0 位移、外圈差 0.00 |
| v3–v4 | 37–82° 右下亮肩衰减太陡、292° 紫罗兰被硬编码蓝辉光冲成蓝色（H=218 vs 目标 252）；文字在测试环境默认 Ahem 字体下是实心方块无法比对字形 | 加 `θ≈41–53°` 肩瓣与 189° 紫罗兰过渡；新增 `fontFamily` 参数并在测试加载真实 Segoe UI Semibold TTF 校准字号 | 文字与参考像素级贴合：数字顶 1171（参考 1173）、`100W` 高 42px 中心 600.5（参考 42 / 600）、闪电框 `(579,1419,620,1491)` vs 参考 `(579,1419,620,1492)` |
| v5–v6（真机 Impeller Vulkan Demo 实测） | 真机日志确认 Impeller Vulkan 渲染，Demo 实测 **121 FPS**；播放 2s 帧间环带平均差 **30.47**、内孔差 0.14、外围差 **0.00**；主要色差：292° 紫罗兰略亮、322° 钴蓝略亮、67° 右下略暗 | 收窄紫罗兰瓣至 299° 并降权重，加大深钴蓝瓣吸收，移动肩瓣到 53° | 真机 7° 扇区：ref L=185 H=209 vs 真机 L=189 H=212；22°：179/208 vs 175/216；232° 暖色：130/30 vs 129/38 |
| v7（接入正式 PlayerPage 真机实测） | 播放器默认浅色主题（背景 L≈230），纯加色 screen 高光在亮底余量小导致玻璃偏淡（环带两帧差仅 2.9） | 加入**全反射折射暗带**（负径向坡度窄阴影带，与亮丝并存）+ 白热芯高光普通混叠，并提高 pageGradientBlend 折射系数 | 真机播放页右侧扇区径向剖面出现清晰亮脊—折射蓝带交替（L：245 → 186 → 236 → 193）；播放两帧环带差提升到 **12.45**、内孔 **0.00**；点按玻璃环真机实测 `PLAYING ↔ PAUSED` 正常切换 |

## 4. 真机验证详情（Xiaomi 2201122C / Android 15 / Impeller Vulkan）

1. **渲染后端与帧率**：logcat 实测 `Using the Impeller rendering backend (Vulkan)`（Adreno 730 Vulkan 驱动）。独立 Demo 在 120Hz 屏幕下运行，uiautomator 实测界面状态文本 **`FPS 121 · 运行中`**（跑满高刷屏，满足 60/90/120Hz 自适应目标）。点按「纯净视图」后同刻 `uiautomator` 快照只剩环语义节点 `'全息玻璃充电环演示'`，面板完全隐藏。
2. **正式播放页集成**：以隔离包 `com.lemonsleet.minusic.ringdemo` 安装 `-t lib/main.dart` profile 完整包（不触碰正式包 `com.lemonsleet.minusic`），授予 `READ_MEDIA_AUDIO` 扫描本机曲库，播放 `'01.夜曲'` 进入播放页：
   - `uiautomator` 语义树确认：舞台环为居中正方形区域（`bounds=[115,254][965,1105]`），读屏标签 `播放01.夜曲`（暂停时）正常，无任何唱臂标签；顶部返回/来源、歌名/歌手/收藏、进度、底部五键完整存在。
   - 真机点按玻璃环区域（`(540,680)`）实测可将媒体会话从 `PAUSED` 切为 `PLAYING(3)`，再点一次切回 `PAUSED` 并恢复 `'播放01.夜曲'` 标签。
   - 测试全程正式包 `com.lemonsleet.minusic` 的 `lastUpdateTime` 保持 `2026-12-30 16:54:27`、媒体会话保持原 `PAUSED(2)` position≈4182ms 未变。
3. **测试后手机状态**：最后安装回 `.ringdemo` 包名的**最新独立 Demo Lab（含最新 v7 Shader 与完整调参面板）**留在手机上运行，方便主人直接在手机上拖动折射/色散/虹彩/光晕滑杆、切换背景与对比参考图（手机上与应用抽屉中找到 `minusic` 同名隔离包，或直接由维护者用下方命令拉起）。正式 App `com.lemonsleet.minusic` 保留原样未动。

## 5. 尚未验证 / 需主人裁决的边界（如实声明）

1. **肉眼终审未闭合（最重要）**：执行模型不具备图像输入能力，无法亲自用眼睛看渲染图像或并排对比图。所有光学指标、色彩分布与位置均来自像素级定量测量且数值已非常接近参考，但「1:1 视觉还原度」最终必须由主人肉眼对照 `comparison_ref_vs_demo_v7.png` 及手机上运行的 Demo 拍板。已知数值差异（供主人看图时重点关注）：
   - 顶部 292° 紫罗兰瓣亮度仍略高于参考（L≈136 vs ref≈107）、左侧 202° 偏紫一些（H≈246 vs ref 226）；
   - 测试用「发丝/织物壁纸」是程序合成的近似壁纸，并非原锁屏那张照片壁纸本身；主人可在真机 Demo 里换不同背景看折射质感（若要完全同壁纸对比，可另传原锁屏壁纸图片）。
2. **长时发热与耗电未测**：任务书要求尽可能稳定 60/90/120 FPS；已验证稳态 121 FPS 高帧率运行，但未做 30 分钟连续运行的温升/耗电 soak 测试（按仓库性能契约，该项属长期耐久指标）。
3. **听感/节奏自适应**：本任务书未要求接入 ExoPlayer 音频 FFT/节拍分析，且维护者批准的方案未包含该原生模块，因此光环按自身统一虚拟时钟演化（随 `isPlaying` 播放/暂停联动、强度与速度外部可调），**未做鼓点自适应**（与之前并行会话 `2f878c6` 路线 B 的节拍 FFT 方案不同）。
4. **正式包切换需批准**：隔离包 `.ringdemo` 验证了完整播放器集成正确；若要让你日常使用的正式包 `com.lemonsleet.minusic` 也装上新版播放页，需用刚才通过验证的 `app-release.apk`（签名与原包一致、可保留数据覆盖安装）执行安装，届时小米可能再弹安装确认框，按主人指示再执行。
5. **分支基线**：基点为 `83679d8`，落后当前 `origin/main`（`2f878c6`）一个纯文档/原型提交；合并 `main` 时需维护者裁决 `docs/design/v1.14-player-liquid-glass-ring-spec.md` 等文档的取代关系（`app/` 代码与 `2f878c6` 无冲突）。

## 6. 如何复现与运行

在 worktree `app/` 下（Flutter 3.50.4 路径 `E:\deepseek-harness\work-workspace\.tools\flutter-3.50.4\bin`）：

- **拉起独立 Demo（隔离包名 `.ringdemo`，绝不覆盖正式 App）**：
  ```powershell
  $env:JAVA_HOME = 'E:\deepseek-harness\work-workspace\.tools\jdk-21'
  $env:GRADLE_USER_HOME = 'E:\deepseek-harness\work-workspace\.tools\gradle-upgrade-home'
  flutter build apk --profile -t lib/main_ring_demo.dart --android-project-arg=ringDemoApplicationIdSuffix=ringdemo
  adb install -r build/app/outputs/flutter-apk/app-profile.apk
  # 小米弹 USB安装提示 时点「继续安装」；然后启动：
  adb shell am start -n com.lemonsleet.minusic.ringdemo/com.lemonsleet.minusic.MainActivity
  ```
- **本地光学渲染像素回归测试**：
  ```powershell
  flutter test test/features/player/ui/holographic_charging_ring_test.dart test/features/player/ui/holographic_charging_ring_render_test.dart
  # 可选导出 1200×2608 PNG 帧到指定目录：设置环境变量 RING_EXPORT_DIR 后运行 render_test
  ```
