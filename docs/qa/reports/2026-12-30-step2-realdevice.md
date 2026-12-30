# 第 2 步需求真机自测报告（2026-12-30）

## 1. 环境、包与安装结论
- **结论**：release 包已成功覆盖安装到维护者手机并通过本批自测；核心四项链路（系统媒体控制、设置子页显隐、播放体验 UI 与持久化、新设计页面 Flutter 落地）在真机上均验证通过，测试期间 `FATAL EXCEPTION` / `ANR` 计数为 **0**。
- 设备：小米 2201122C（zeus），Android 15（SDK 35），序列号 `ae7b51b1`，屏幕 override 1080×2400 @ 420dpi。
- 构建：`flutter build apk --release`（release 签名 keystore `minusic-release-2026.jks`）。
- 安装：`adb install -r` 返回 `Success`（MIUI 未触发需手动点击同意的限制弹窗；自动安装监听脚本就位但未需介入）。签名证书 SHA-256 与手机原安装包一致，**保留全部原有曲库、收藏、歌单与设置数据**（升级后实测收藏 3 首、歌手 51 位、专辑 67 张、歌单 1 个完整保留）。`lastUpdateTime = 2026-12-30 11:53:09`。
- 代码版本：main `03c4aba`（功能实现提交 `3550dd3`）。
- 证据目录：`docs/qa/evidence/2026-12-30-step2-realdevice/`（含 25 张有效截图与逐项 README 映射）。

## 2. 需求① 系统媒体控制切歌 — 通过（模拟媒体键与通知栏按钮链路）
| 场景 | 真机结果 | 说明 |
|---|---|---|
| MediaSession 注册与媒体按键路由 | PASS | `dumpsys media_session` 中系统 `Media button session` 指向 `com.lemonsleet.minusic/media-session`，`mediaButtonReceiver` 为 `com.ryanheise.audioservice.MediaButtonReceiver`；队列发布到系统会话的 `queue size=60`（修复旧版单曲 `MediaItem` 导致的切歌键缺失） |
| 前台媒体键 `KEYCODE_MEDIA_NEXT` / `PREVIOUS` | PASS | 在可播放曲目队列中：下一曲《01.夜曲》→《arctsound...》切歌成功且保持 PLAYING；上一曲在位置 <3s 时切回上一首（与 App 内上一曲按钮逻辑一致，`QueueEngine.previous` 在 >3s 时重播当前曲） |
| 后台（Launcher 前台）媒体键切歌/暂停 | PASS | App 退到后台播放中，发送 `KEYCODE_MEDIA_NEXT` 曲目从《01.夜曲》切到下一首并继续 PLAYING；`KEYCODE_MEDIA_PLAY_PAUSE` 成功暂停 |
| 通知栏「下一首 / 暂停 / 播放 / 上一首」按钮 | PASS | 点击通知栏下一首：《七里香》→《Old City Market》且 PLAYING；点击暂停：变为 PAUSED；点击播放：恢复 PLAYING；上一首两次快速点击（<3s）切回《七里香》并 PLAYING |
| 熄屏状态媒体键切歌与暂停 | PASS | 屏幕 `mWakefulness=Asleep` 时发送媒体键 NEXT：《七里香》→《Old City Market》且 PLAYING；随后发送媒体键 PLAY_PAUSE 成功变为 PAUSED |

**行为说明（非媒体控制缺陷）**：
1. 模拟按键使用 ADB `input keyevent` 注入系统媒体按键分发链路，与有线/蓝牙耳机的媒体按键在 Android 系统层走同一 `MediaSession` 分发；但**未在物理有线耳机/蓝牙耳机硬件上插拔测试**（需真人插线/配对耳机）。蓝牙断连自动暂停（`becomingNoisy` → `deviceLost`）沿用既有音频会话逻辑，未在本轮重新拔插耳机验证。
2. 测试中发现列表随机队列里下一首若是加密 `.kgg` 文件（如 `Bo Peep - 七月末.kgm`），ExoPlayer 报 `None of the available extractors could read the stream`，App 按既定「手动切歌到不可解码源失败 → 恢复旧源并暂停」策略回滚——用收藏中 3 首可播放音频重测同一媒体键路径即 100% 切歌成功。手动切坏源的行为与产品确认过的手动点歌语义一致（`自动跳过错误音乐` 针对自然播放结束失败）。
3. `audio_service` 原生 `AudioService.java` 的 `onMediaButtonEvent` 会把实体 `KEYCODE_MEDIA_PLAY`(126) / `KEYCODE_MEDIA_PAUSE`(127) 统一映射为 `MediaButton.media`（翻转语义，面向单键耳机挂钩）；锁屏/通知栏上的显式播放与暂停按钮使用 BYPASS 通道调用 `play()`/`pause()`，为幂等切换且已在真机验证。

## 3. 需求② 所有设置页隐藏小唱片与底栏 — 通过
逐页进入并检查语义树：设置主页、外观子页、本地备份子页、恢复备份子页、关于原地展开态——**全部无小唱片、无底部 Tab 栏**。底部 32dp 留白由已通过的单测 `appearance_page_test` / `about_page_test` / `app_shell_test`（651 项全绿）与 CI 覆盖，真机无遮挡项。

## 4. 需求③ 播放体验完整可操作可持久化 UI — 通过
- **初始态**：播放体验页 5 个 Switch（自动播放、跳过错误、自动歌词、播放淡入淡出、唱片底噪）全部 `enabled=true`、可点击，无灰显禁用、无「待接入/暂未生效」文案。
- **五项过渡**：依次点击「节奏融合 / 自然衔接 / 淡入淡出 / 无缝播放 / 关闭」，5 张卡 `selected` 均变为 True；非「关闭」时显示交叠时长滑杆（默认 3 秒），选「关闭」时滑杆收起为 0 个。
- **自动歌词**：开启后展开「服务地址」与「令牌」两个输入框（默认 URL `lyrics.lemonsleet.com`），令牌输入以 `••••••••••` 掩码显示（`obscureText` 生效）；关闭开关时两个输入框收起为 0 个，重新开启后输入值仍保留；杀进程冷启动重新进入播放体验页，`autoLyrics` 开关为 True、URL 与令牌值均持久化保留（令牌不随备份导出的黑名单逻辑由 `backup_codec` 单测覆盖）。
- **唱片底噪与淡入淡出**：底噪开关开启后展开强度滑杆与强度分档文字（默认 `30%` / `微弱`），关闭后滑杆收起；播放淡入淡出开启后展开时长滑杆。
- **测试现场复原**：测试完成后已将令牌清空为空、URL 恢复默认 `lyrics.lemonsleet.com`、自动歌词恢复原始关闭（False）、过渡恢复自然衔接、底噪与淡入淡出恢复原始关闭。持久化文案为 Drift 落库验证（非内存假状态）。

## 5. 剩余设计页面 Flutter 落地 — 通过
| 页面 | 真机实测值 | 结果 |
|---|---|---|
| 歌手 B 网格 | 首行 3 个并列 cell（横向 x=47/386/725，间距均匀），有搜索按钮，无 `/artists` 路由文字 | PASS |
| 专辑 B 网格 | 首行 2 个并列方图 cell，有搜索按钮，无 `/albums` 路由文字 | PASS |
| 歌手/专辑 Spotify 详情 | 专辑详情「播放全部」按钮实测高 **38.1dp**（目标 38dp），曲目行带编号且无时长；歌手详情含 124dp 头像布局文案与入口 | PASS |
| 详情多选态 | 歌手详情多选隐藏小唱片与 Tab 栏，底部出现「加入播放列表 / 加入歌单 / 收藏 / 删除」四按钮浮动条；全选与行首选择圈、计数 >0 才显示 | PASS |
| 收藏页模板与多选 | 显示 `歌单 · 3 首`、160dp 爱心方砖模板、无 `/favorites` 文字；多选隐藏小唱片与 Tab 栏，底部四按钮「加入播放列表 / 加入歌单 / 取消收藏 / 删除」实测宽度 **243 / 242 / 242 / 243px**（四等分均布） | PASS |
| 深色编辑歌曲页 | 系统浅色主题下进入编辑页，像素采样边缘色值 R89,G80,B50 / R23,G22,B19 确认为深色模糊渐变背景；隐藏小唱片与底栏；无 `/tracks/` 文字；保存按钮实测高 **40.0dp**（扁平按钮） | PASS |
| 编辑页歌词抽屉与返回 | 点击歌词入口打开 bottom sheet（含歌词 EditText、`选择歌词文件`、`清空`、`确定`、`0 行 · 0 字`），点确定正常收起；从播放页进编辑页后点返回**回到播放页**（顶部 `播放自 / 我的音乐库`），从收藏页进编辑页后保存**回到收藏页**，均未跳过来源页 | PASS |
| 播放页布局回归 | 播放页控制行五键（播放模式：列表循环 / 上一首 / 播放暂停 / 下一首 / 当前播放列表）与底部 56dp 纯色播放按钮并存；小唱片在非播放页点击只进播放页不改播放状态 | PASS |

## 6. 崩溃与稳定性
- 自测全程抽取 `logcat` 检查 `FATAL EXCEPTION` 与 `ANR in com.lemonsleet.minusic`：**0 条**。
- 覆盖安装未触发签名校验冲突、未发生降级、未清用户数据。

## 7. 未覆盖 / 仍需维护者或后续项
1. **物理有线/蓝牙耳机硬件按键与拔插**：本轮通过 ADB 媒体键注入与通知栏/系统会话链路验证，未实际插接有线耳机或配对蓝牙耳机（无法由无人物理操作完成）。建议主人戴耳机实测一下线控/蓝牙耳机键。
2. **编辑页封面点按换图**：原生尚无图片选择 `MethodChannel`，当前封面展示与 20dp 角标正常，但点按换图未实现（已在第 2 步汇报中列为遗留）。
3. **自建 UI 库存量迁移**：UI 库 `app/lib/ui/` 组件与 49 个自绘图标已由单测覆盖，但存量页面仍用既有契约组件，按 `AGENTS.md` 增量迁移，本轮不强行全量替换。
4. **Flutter 播放器唱臂几何对齐原型新参数**：原型已修为支点 (352,214)、停靠 24° 与 0°→-14° 内圈几何；Flutter 侧 `vinyl_disc.dart` 几何未在本轮调整，留待确认后同步。
