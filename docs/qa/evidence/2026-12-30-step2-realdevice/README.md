# 第 2 步真机自测证据清单（2026-12-30）

## 关联与元数据
- 关联任务：维护者第 2 步需求（媒体控制切歌、设置子页隐藏小唱片、播放体验完整 UI、自建 UI 库、剩余设计页 Flutter 落地）。
- 生成时间：2026-12-30 11:53–12:45（Asia/Shanghai）。
- 测试设备：小米 2201122C（代号 zeus），Android 15（SDK 35），ADB 序列号 `ae7b51b1`；屏幕 override 1080×2400 @ 420dpi（1dp = 2.625px，宽 411.4dp）。
- 测试包：`app-release.apk`（`flutter build apk --release`），包名 `com.lemonsleet.minusic`，versionName `0.2.0` / versionCode `8`；APK SHA-256 `CB7313AC9B283F40B24F7699BEAAA3958861062F3CFC6E9623F7BB05D5A0F186`；签名 SHA-256 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`（CN=minusic，与覆盖安装前一致，`adb install -r` 一次 Success，未清数据）。
- 对应源码：GitHub `lemonsleet/minusic` main 提交 `03c4aba`（代码提交 `3550dd3`）。
- 取证方式：`adb exec-out screencap -p` 原始字节截图 + `uiautomator` 语义树几何/状态断言（过滤 `package="com.lemonsleet.minusic"`，避免其他窗口干扰）+ 系统媒体会话 `dumpsys media_session` 状态/元数据断言。
- 覆盖测试报告：`docs/qa/reports/2026-12-30-step2-realdevice.md`。

## 截图与验证项对照
| 文件 | 对应验证项 | 关键结果 |
|---|---|---|
| `00-home.png` | 覆盖升级后首页原数据保留 | 收藏 3 首、51 位歌手、67 张专辑、歌单完整保留 |
| `10-notification-shade.png` | 通知栏媒体会话卡片 | 卡片含上一首/播放(暂停)/下一首三键，session queue size 非 1 |
| `20-favorites-page.png` | 收藏页 Spotify 模板（普通态） | `歌单 · 3 首`、播放全部与选择入口、无路由文字 |
| `21-notification-shade-actions.png` | 通知栏按钮操作后状态 | 下一首/暂停/播放按钮点击后媒体会话状态同步切换 |
| `30-settings-home.png` | 设置主页隐藏小唱片/底栏 | 无小唱片、无 Tab 栏 |
| `31-appearance.png` | 外观子页隐藏小唱片/底栏 | 无小唱片、无 Tab 栏 |
| `32-settings-about-expanded.png` | 关于展开态隐藏小唱片/底栏 | 无小唱片、无 Tab 栏 |
| `33-backup.png` | 本地备份子页隐藏小唱片/底栏 | 无小唱片、无 Tab 栏；页面明示不含音频/缓存/播放队列 |
| `34-restore.png` | 恢复备份子页隐藏小唱片/底栏 | 无小唱片、无 Tab 栏 |
| `35-playback-initial-top.png` | 播放体验页初始态 | 5 个 Switch 全部 `enabled=true`；过渡五项默认自然衔接，滑杆显示 3 秒 |
| `36-playback-transition-off.png` | 过渡选「关闭」后滑杆收起 | 关闭选中，滑杆消失 |
| `37-noise-on-level.png` | 唱片底噪开启后强度滑杆与分档 | 开关可开，展开强度滑杆与 `30%` / `微弱` 分档文案 |
| `38-fade-on-slider.png` | 播放淡入淡出滑杆展开 | 开关开启后展开时长滑杆，测试后恢复关闭 |
| `40-artists.png` | 歌手 B 画廊网格 | 3 列布局（首行 3 个 cell 横向均布），搜索入口，无 `/artists` 路由文字 |
| `41-artist-detail-real.png` | 歌手详情普通态 | 38dp 播放全部与选择入口 |
| `41-artist-detail.png` | 歌手详情早期帧（辅助） | 辅助截图，正式断言以 `41-artist-detail-real.png` 与 XML 断言为准 |
| `42-artist-detail-multi.png` | 歌手详情多选态 | 多选隐藏小唱片与底栏，底部四项浮动操作按钮 |
| `43-albums.png` | 专辑 B 画廊网格 | 2 列布局（首行 2 个方图 cell），搜索入口，无 `/albums` 路由文字 |
| `44-album-detail.png` | 专辑详情普通态 | 播放全部按钮实测 38.1dp 高，曲序编号行、无时长显示 |
| `45-favorites-multi.png` | 收藏页多选浮动条 | 四等分按钮（宽度 242–243px 均分）：加入播放列表/加入歌单/取消收藏/删除；隐藏小唱片与底栏 |
| `46-track-edit-dark.png` | 深色编辑歌曲页 | 隐藏小唱片与底栏，无 `/tracks/` 文字，保存按钮高 40.0dp；像素采样确认深色背景 |
| `47-track-edit-lyric-sheet.png` | 编辑页歌词 bottom sheet | 打开后含歌词 EditText、选择歌词文件/清空/确定、`0 行 · 0 字` |
| `48-after-sheet-close.png` | 关闭歌词 bottom sheet 后 | 抽屉收起回到编辑页（与编辑页截图一致大小系静态背景） |
| `50-player-from-mini-disc.png` | 小唱片纯进播放页 | 小唱片点击进入播放页，不改变播放状态 |
| `51-player-to-track-edit.png` | 播放页进入深色编辑页 | 播放页菜单→编辑歌曲成功打开编辑页并隐藏底栏；返回后回到播放页 |
