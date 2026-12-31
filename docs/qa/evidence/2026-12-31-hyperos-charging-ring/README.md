# 验收证据索引：播放页全息玻璃充电环（含 D7 温控优化与去充电文字最终版）

> **阅读提示**：本目录仅保留与**最终代码版本**对应的有效证据。早期含 `56%`/`100W` 充电文字的中间截图已按维护者「中间的百分比和充电信息不需要」的最新决定移出本目录（移存到仓库外 `_archive/2026-12-31-hyperos-ring-temp-debug/`，不再作为交付视觉依据）。对比图左侧是维护者原始锁屏参考图（原图自带充电文字），**右侧 Flutter 实现按维护者要求中心完全留空**。

- 关联文档：
  - 方案（含 D1–D7 审批与修订记录）：`docs/superpowers/specs/2026-12-31-hyperos-charging-ring-flutter-design.md`
  - 实施与验证报告（含 §0 温控专项 A/B 实测表）：`docs/qa/reports/2026-12-31-hyperos-charging-ring.md`
- 分支 / worktree：`feat/player-hyperos-charging-ring`（基点 `origin/main` = `83679d8`），`E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring`。代码基线本地提交 `ac7d3bb` 及文档提交已经维护者批准 push 到 `origin/feat/player-hyperos-charging-ring`（未合并 `main`）。
- 证据采集时间：2026-12-31 10:12–11:32（温控与截图证据）及 13:50–14:20（30 分钟播放 soak 证据）（UTC+8）。

## 测试环境与隔离保护

- 设备：Xiaomi 12 Pro `2201122C`（`zeus`），Android 15（API 35），系统 `AQ3A.250226.002`；override `1080×2400`、density `420`。
- 渲染后端：真机 logcat 实测 **`Using the Impeller rendering backend (Vulkan)`**（Adreno 730 Vulkan 驱动 `vulkan.adreno.so`）。
- 构建与版本：Flutter `3.50.4` / Dart `3.14.4`，App `0.2.0+9`，真机测试使用 **profile**（AOT + Impeller）。**另实际执行了最终代码的 release 构建与签名证书核验（exit 0，`app-release.apk` 包名 `com.lemonsleet.minusic`、证书 SHA-256 `8b819e97…69ce` 与正式证书一致），未安装到手机。**
- 包名隔离：所有真机安装均通过 `--android-project-arg=ringDemoApplicationIdSuffix=ringdemo` 安装到隔离包 **`com.lemonsleet.minusic.ringdemo`**。主人的正式包 **`com.lemonsleet.minusic` 全程未被覆盖更新**（`versionCode=9`、`lastUpdateTime=2026-12-30 16:54:27` 保持原值）。小米「USB安装提示 → 继续安装」弹窗由脚本自动读取按钮坐标点击同意通过。
- 模型图像能力说明：当前执行模型不支持图像输入（`read_image` 被拒），未用模型冒充肉眼审图；所有视觉判断均基于 **无损像素测量指标 + `uiautomator` 语义树断言 + `dumpsys media_session` 播放状态断言**，并生成并排对比图交维护者肉眼终审（维护者已对玻璃环本体反馈「效果可以了」）。

## 证据文件清单（仅当前有效最终文件）

| 文件 | 大小 / SHA-256 | 对应内容与来源 | 实测结果与同步断言 |
|---|---|---|---|
| `comparison_ref_vs_demo_clean_notext.png` | 6,841,395 B / `7F267BCAB8A2643360E402BAB7BF8E90F403603A57021439E23CDC4361CDC3EB` | 左：维护者原参考截图 f0（自带锁屏充电文字）；右：Flutter 优化版玻璃环在真机纯净视图下的截图 `demo_pure_clean_1.png` 合成并排对比 | 供维护者对照玻璃本体材质（右侧中心按主人要求无文字、无闪电） |
| `demo_pure_clean_1.png` | 3,369,340 B / `2A036DFE2776B8490EC47BF6F2103E5A515CCB1E1664E0A5C2A7AF5ABAB3C0C1` | 最终 Timer 全链路 30 FPS 版 Demo 在真机纯净视图下的截图（`adb shell screencap -p` + `adb pull`，闭环确认面板隐藏后抓取） | 同刻 `demo_pure_clean_semantics.xml` 仅含环语义节点 `'全息玻璃充电环演示'`（`bounds=[0,660][1080,1740]`），不含 `'折射强度'`、`'56%'`、`'100W'` |
| `demo_pure_clean_semantics.xml` | 3,531 B / `B3112D4CA12881B1D8CFAA59DC41417495FDA68F5306DAE12C0CDBBECDC34D3B` | `demo_pure_clean_1.png` 同刻 `uiautomator dump` 语义树 | 断言纯净环存在、充电文字与调参面板均不存在 |
| `thermal_old_unthrottled_90s.csv` | 416 B / `5B0755358D5ABBB655A3FFD82EBAC2A8023F5E78A22268CDFAAAF89B9B383592` | 旧版未优化 APK（120 FPS + 5 次有限差分重 Shader）纯净视图连续运行 **90 秒**温度采样，列格式：`秒,电池°C,GPU0°C,GPU1°C,CPU°C,唤醒态` | GPU 从 61.9°C 单调升至 **67.0°C**（比跑前冷却基线 46.5°C 高 **+20.5°C**），CPU 至 **64.3°C**，电池 42.5→43.3°C，系统电池冷却档 `mValue` 13→14 |
| `thermal_optimized_30fps_120s.csv` | 315 B / `2080B298939B321B78BFD39F6AE532DC1C15235AB471E445FBFB64E88D9AB850` | **最终优化版（Timer 全链路 30 FPS + 单次解析梯度 + 预计算 uniform）**同协议连续运行 **120 秒**温度采样，列格式同上（秒,电池,GPU0,GPU1,CPU） | 电池 **39.6°C 全程 13 个采样点零变化**；GPU 稳在 **44.8–45.5°C**（120s 末 45.5°C，对比跑前冷却基线 44.8°C 仅 **+0.7°C**，对比旧版末态低 **21.5°C**）；CPU 由 54.7 降至 50.3°C；同轮实测 `着色器 30fps · 光栅p50 2.17ms` |
| `player_stage_ring_playing.png` | 483,292 B / `A6EE8CEE960B67B4ADBA30AD1BFE0E8ACC2DD32529AE913FAF3F9D8537255212` | 正式 `PlayerPage` 替换后**最终优化无文字版**在真机播放中的舞台截图（隔离包 `com.lemonsleet.minusic.ringdemo` 内运行完整 `-t lib/main.dart` profile，歌曲 `'01.夜曲'`） | 与间隔 1.5s 的另一帧对比：环带（`r/boxW = 0.2..0.4`）像素平均差 **16.55**（环随音乐播放持续演化），中心内孔 `r<0.12` 差值 **0.000**（完全无扰、无文字） |
| `player_stage_ring_paused.png` | 478,855 B / `7460857B421CE0DE03DDCDCDD9C0507F3CA6DAB7AF436D782B3851A670E47E10` | 同一正式 `PlayerPage` 玻璃环暂停态截图 | 同刻 `player_stage_paused_semantics.xml` 验证 `'播放自'`、`'播放01.夜曲'` 存在、无唱臂节点；另用 `dumpsys media_session` 实测**点按玻璃环第 1 次将隔离包媒体会话从 `PAUSED(2)` 切为 `PLAYING(3)`、第 2 次切回 `PAUSED(2)`**（不依赖 UI idle） |
| `player_stage_paused_semantics.xml` | 10,446 B / `0A2550B3E5EF9356F1F97B6804C1ED5FB34CE73411836708427FB23C934E5585` | `player_stage_ring_paused.png` 同刻语义树 | 断言舞台环、歌名/歌手、进度、底部五键存在，唱臂标签为 0 |
| `thermal_30min_playback_soak.csv` | 2,434 B / `CB80C8F1FC1E7A6AD75696DE07458673617942CA3CCB3EFFE30791D942D6255B` | 代码基线 `ac7d3bb`（构建 HEAD `e4ba2fc`）完整播放器 profile 在隔离包 `.ringdemo` 内播放真实无损曲目 `S-FMT-ALAC` + 玻璃环 30 FPS 常亮连续 **1800 秒（31 个采样点，间隔 60s）**，含每 5 分钟无损双帧像素差检测 | 31/31 `PLAYING` 零中断；7 次环带差 13.79–19.96、内孔差恒 0.0000；t≥60s 起 GPU0 稳在 44.1–48.2°C（末值 44.1°C）；`mValue` 30 点恒为 11；电池 36.1→40.0°C、电量 97%→94%（USB 供电下受限输入净缺口，非拔线独占功耗）。**字段说明**：`battery_voltage_mv` 列因脚本正则误匹配 `max charging voltage` 无效已排除，`battery_current_now_raw` 为空未采用，原始文件未篡改 |
