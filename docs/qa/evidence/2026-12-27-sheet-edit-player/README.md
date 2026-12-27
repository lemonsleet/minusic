# 2026-12-27 面板下拉、歌曲编辑与播放页改造真机证据

- 功能 / 变更范围：全应用 BottomSheet 面板内容下拉关闭与左图标右文字行、歌曲菜单「编辑歌曲」、歌曲元数据与歌词编辑、歌曲详情页重做、网易云式大黑胶播放页。
- 任务与方案编号 / 文档：`docs/superpowers/plans/2026-12-27-sheet-song-edit-player-redesign.md`；验收报告：`docs/qa/reports/2026-12-27-sheet-song-edit-player.md`。
- 生成时间：2026-12-27 16:43–17:03（Asia/Shanghai）。
- 测试设备：小米 2201122C（zeus），Android 15 / SDK 35，系统 `OS3.0.3.0.VLBCNXM`；Override 分辨率 1080×2400，密度 420dpi（1dp = 2.625px），逻辑宽 411.4dp。
- App / 构建环境：`0.2.0+4`，Flutter 3.50.4 / Dart 3.14.4 / JDK 21；正式 release 签名覆盖安装 `adb install -r`（保留应用数据）。
- 最终 APK：`app-release.apk`（64.6 MB / 67,710,432 bytes），SHA-256 `daf61ab0573e4a617689a6da507e660104e9ba84c15d155742b543f08adcca3a`。
- 签名证书 SHA-256：`8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`（与项目正式证书一致）。
- 结构化来源与结果：`device_results.json`（断言全部 `true`，含设备环境、时间、APK 哈希、测量数据与截图映射）。

> 最终复核后 APK 已再次覆盖安装实测：菜单列表内容 overscroll 下拉关闭与 `.lrc` 直接导入均通过，其中 01、08 两张截图为该最终包重新实拍，其余页面视觉代码未变。

## 保留截图（每张均为 1080×2400 原始 PNG）

| 文件 | 验证内容 | 来源与实测结果 |
|---|---|---|
| `01_song_menu_edit_entry.png` | 歌曲菜单出现「编辑歌曲」，图标在左、文字紧邻右侧 | 最终 APK 菜单实测；OCR 核对各行图标 x≈85–89px、文字 x≈202px，行 Y 递增无重叠 |
| `02_track_edit_page_initial.png` | 新版歌曲编辑页基本信息与歌词输入初态 | 从歌曲菜单点击「编辑歌曲」进入，读取到原始标题/歌手/专辑/空歌词四个真实输入框 |
| `03_lyrics_file_imported.png` | 真实 SAF 文件选择后导入 LRC 时间轴文本并显示文件名徽标 | `.txt` 内嵌 LRC 时间戳文本导入；Windows OCR 核对文件名徽标、LRC 徽标、3 行歌词与统计可见 |
| `04_track_detail_redesigned.png` | 保存后新版歌曲详情页展示新标题与歌词预览、顶部编辑入口 | 真实保存 `Old CityQA` 与导入歌词后从歌曲菜单进入详情页；标题、歌词预览、分类/格式卡片均显示 |
| `05_track_detail_restored.png` | 恢复原测试数据后的详情页 | 恢复原始标题 `Old City` 与空歌词并保存，确认 `Old CityQA` 与临时歌词不再显示 |
| `06_player_playing.png` | 播放态加大黑胶、唱臂、歌名第一行（不加粗）与歌手第二行、进度区下沉 | 新鲜曲目真实起播（`dumpsys audio` 有 AudioTrack）；大唱片外径实测 305.9dp（旧上限 280dp）；播放中标签旋转像素差 382 |
| `07_player_paused.png` | 暂停态唱片冻结与底部小唱片控制锚点保持 | 暂停后大唱片标签两帧像素差 0，底部中央按钮语义恢复「播放…」，进度时间行距小唱片顶 17.9dp |
| `08_lrc_file_imported.png` | `.lrc` 扩展名文件经 SAF 直接导入歌词编辑器 | 最终 APK 实测 `minusic_qa_lrc_test.lrc` 直接返回 App 并填充 `LRC测试歌词`，未触发「打开方式」，未保存到数据库 |

## 测试后恢复与临时文件清理

- 原播放曲目 `arctsound-arabian-cinematic-trailer-653497` 已恢复加载并处于暂停；主题未改。
- `Old City` 可见标题与歌词内容已恢复为原值；其内部 `titleSource/albumSource` 因经历手动编辑保持 `manual` 标记（可见内容与原值一致，不改写原音频文件）。
- 已删除我们推送到手机的临时文件：`/sdcard/Download/minusic_qa_lyrics.lrc`、`/sdcard/Download/minusic_qa_lyrics.txt`、`/sdcard/Download/minusic_qa_lrc_test.lrc` 及对应 MediaStore 临时索引行；校验残留为 0。
- 工作区未保留临时脚本；UI 临时 XML 每次读取后立即从 `/sdcard/` 移除。
- 清理的调试截图（无验收价值、未被证据清单引用）：绝对路径 `E:\deepseek-harness\work-workspace\local-music-player\docs\qa\evidence\2026-12-27-sheet-edit-player\06_player_playing_initial.png`（689,104 bytes）；删除前列出路径与大小。回退限制：该瞬时帧不可逐字节还原，但同场景保留有效验收截图 `06_player_playing.png`、`07_player_paused.png` 与全部测量数据。
