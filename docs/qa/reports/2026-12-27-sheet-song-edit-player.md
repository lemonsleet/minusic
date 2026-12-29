---
id: QA-DEVICE-TEST-SHEET-EDIT-PLAYER-20261227
title: 面板下拉、歌曲编辑与歌曲详情/播放页现代化 Android 实机与自动验证报告
status: completed-device-verified
owner: 项目维护者
version: 1.0.0
updated: 2026-12-27
supersedes: null
tags: [qa, device-test, android, bottom-sheet, metadata-editor, lyrics, player, vinyl]
---

# 面板下拉、歌曲编辑与歌曲详情/播放页现代化验证报告

## 1. 结论

- 分支 `design/sheet-song-edit-player`（严格从 `main` `f3e965a` 切出，与 `origin/main` 一致）完成了本轮全部指定设计修改与真实数据链路实现。
- 本机自动门禁全部通过：`dart format` 与 `--set-exit-if-changed` 退出 0、`flutter analyze --no-pub` 0 issues、全量 `flutter test --no-pub` **340/340** 通过（含 Drift v1–v8 迁移与 v7→v8 数据完整性测试）、原生 `:app:testDebugUnitTest` **28/28**（7 套件 0 失败） 通过、`validate_design.py` 通过、`flutter build apk --release`（正式签名）成功。
- Android 15 真机（Xiaomi 2201122C / zeus）用正式 release 包覆盖安装（`adb install -r`，保留数据）实测：**19 项结构化断言全部通过**，保留 **8 张**验收 PNG 与 `device_results.json`，证据清单见 `docs/qa/evidence/2026-12-27-sheet-edit-player/README.md`。
- 代码与真机验证已完成，**已随 `c8852a5` 合入 main（`d2f580d`，2026-12-28 核对）、未打 tag、未发布 Release**。TalkBack 真机开启后的听播手势仍未测（已核对 UIAutomator 语义属性与去重节点）。

## 2. 交付范围明细

1. **BottomSheet 统一下拉关闭**：新增 `shared/widgets/app_bottom_sheet.dart` 的 `showAppBottomSheet<T>` / `AppBottomSheet`，`app/lib` 中原先 10 处直接 `showModalBottomSheet` 调用已全部收口（代码全局 grep 只剩该封装内部 1 处）。支持从面板空白、标题或列表项内容上往下拖动关闭；列表未在顶部时先正常滚动列表，到顶后继续下拉才驱动面板；松手按 0.5 位移阈值或 700px/s 下甩速度关闭，否则回弹；保留关闭按钮、返回键、遮罩点按、可点按/读屏抓手的替代关闭方式。
2. **列表左图标右文字与去默认样式**：新增 `AppSheetActionRow`（40×40 圆角图标盒 + 14dp 间距 + 紧邻文字）；菜单、播放更多、歌单条目菜单、歌单选择器、排序与批量分类行统一接入；排序/分类保留既有 `RadioGroup`/`RadioListTile`/`CheckboxListTile` 语义契约但改为 leading 布局与圆角 token 样式。输入框统一 `appInputDecoration`（自定义填充、聚焦边框、内联错误、去除默认 `OutlineInputBorder` 与计数器样式），主按钮统一 `appFilledButtonStyle`，编辑路由使用自定义可减弱动效的淡入上滑过渡。
3. **歌曲编辑入口与编辑页**：共享歌曲菜单、播放页「更多」菜单、歌单条目快捷菜单均有「编辑歌曲」，歌曲详情页顶部胶囊与主按钮均可进入；`/library/tracks/:trackId/edit` 与 `/mine/tracks/:trackId/edit` 均注册。编辑页含实时预览卡、标题（必填内联校验+聚焦）/歌手/专辑输入、手动分类入口（复用 `ClassificationService`）、歌词多行粘贴/编辑、SAF 选择歌词文件、清空、LRC/纯文本识别、行数/字数统计、文件名徽标与重扫保留说明。
4. **真实持久化与歌词文件导入**：Drift `schemaVersion` 升至 8，`tracks` 新增 `albumSource`、`lyricsText`、`lyricsSource`、`lyricsFileName`；`upsertAudio` 对已有曲目改为显式 `update`，保留所有 `manual` 来源字段与歌词列。手动歌手使用隔离的 `manual-artist:<规范化名>` 行（有专门测试防止被共享 artist 行重扫连带改名）。原生 SAF `pickLyricsFile` 经 `PickerSession` 单飞管理与后台读取，2 MiB 上限、支持 UTF-8/BOM、UTF-16 与 GB18030 回退；内容复制入库，不依赖临时 URI。
5. **歌曲详情页重做**：渐变背景 + 大圆角封面 Hero + 状态胶囊 + 主/次编辑按钮 + 歌词预览卡（去时间标签预览与 LRC 徽标，空歌词提供添加入口）+「音乐信息」「文件与来源」分组卡（图标+标签置于行首、路径可选中、格式/时长统计块、查看来源入口）。
6. **网易云式大黑胶播放页**：`VinylDisc` 含金属外盘、18 圈同心唱槽、60% 比例封面圆标、固定轴孔、动态金属唱针臂与高光；唱针在播放/暂停间以可打断 Tween 摆动，播放旋转（减少动态/后台停止），点击大唱片切换播放暂停。歌名第一行 22sp `FontWeight.w400`（明确不加粗）位于唱片下方，歌手第二行 15sp muted 不拼流派；模式/收藏/更多圆形 tonal 按钮在进度上方，自定义细轨+圆环滑块进度区下沉贴近底部小唱片；当前播放歌曲编辑后通过 Drift 监听流即时刷新播放页与底部小唱片。

## 3. 自动验证证据（本机实际执行）

| 命令 / 门禁 | 结果 |
|---|---|
| `flutter gen-l10n`（3 套 ARB 同步新增 30 条三语文案） | exit 0 |
| `dart run drift_dev make-migrations` + `dart run build_runner build --delete-conflicting-outputs` | exit 0，生成 `drift_schema_v8.json`、`schema_v8.dart` 与 `app_database` 生成代码 |
| `dart format .` 后 `dart format --output=none --set-exit-if-changed .` | exit 0（0 changed） |
| `flutter analyze --no-pub` | `No issues found!`（exit 0） |
| `flutter test --no-pub` | **340/340 All tests passed!**（exit 0） |
| `gradlew.bat :app:testDebugUnitTest --offline`（JDK 21，`GRADLE_USER_HOME` 隔离） | `BUILD SUCCESSFUL`（exit 0）；app XML 6 套件 **28 tests / 0 failures / 0 errors**（含新增 `LyricsDocumentOpsTest` 4 项与 `PickerSessionTest` 新增 1 项） |
| `python scripts/validate_design.py` | `DESIGN VALIDATION PASSED`（exit 0） |
| GitHub Actions [flutter-ci run 52089362265](https://github.com/lemonsleet/minusic/actions/runs/52089362265)（提交 `c8852a5`） | **success**（8m30s）：gen-l10n、build_runner、format、analyze、全量 test、gradlew testDebugUnitTest、debug APK 全部通过 |
| `docs/arch/API.yaml` PyYAML 解析 | 通过，`local_music/library` methods 含 `pickLyricsFile` |
| `flutter build apk --release` | `Built build\app\outputs\flutter-apk\app-release.apk (64.6MB)`（exit 0） |

补充门禁踩坑记录（与既有 HANDOFF 记载一致）：在 debug 构建后直接跑 `flutter pub get` 再跑 `flutter build apk --release --no-pub`，会因旧的 `GeneratedPluginRegistrant.java` 残留 dev 依赖 `integration_test` 引用而报 javac 包不存在；改为带 pub 步骤的 `flutter build apk --release` 后重写注册文件并成功打包。该失败未用于任何通过声明。

TDD 红绿记录：新增测试先运行失败（缺失 `AppBottomSheet`/`TrackEditPage`/仓库类型、`lyricsText` getter、`LyricsDocumentOps` 与 `LYRICS_OPEN`）；独立复核前自审又补了「共享 artist 行被另一曲重扫改名连带污染手动歌手」回归测试，先看到期望 `共享歌手` 实际变成 `改名后的歌手` 的红灯，再将手动歌手改为独立命名空间转绿。

## 4. 真机环境与关键实测数值

- 设备：小米 2201122C（zeus），Android 15 / SDK 35，`OS3.0.3.0.VLBCNXM`；1080×2400 Override、420dpi（1dp=2.625px）、逻辑宽 411.4dp；App `0.2.0+4`。
- 最终 APK SHA-256：`daf61ab0573e4a617689a6da507e660104e9ba84c15d155742b543f08adcca3a`（大小 67,710,432 bytes）；正式签名证书 SHA-256 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`。最终 APK 再次覆盖安装并完成菜单与下拉关闭冒烟。
- 菜单手势：在非抓手、非标题的「收藏」列表行中部起 `input swipe` 下拉，歌曲菜单关闭；菜单内 7+1 项行图标像素位于 x≈87px、文字位于 x≈202px（图标盒右缘到文字约 13–14dp 间距），各行 Y 坐标严格递增。
- 元数据与歌词：SAF 选择器导入带 LRC 时间戳的 UTF-8 歌词文本，文件名徽标与 3 行歌词可见；另以 `.lrc` 扩展名文件精确点击结果文件名 TextView 验证**直接导入成功且不弹打开方式**。修改标题并保存后曲库行与详情页同步更新；从详情页「编辑歌曲」再次进入、恢复原标题与清空歌词并保存后，详情页恢复为 `Old City` 且无临时歌词预览。
- 播放页：大黑胶外盘实测直径 **305.9dp**（像素 803px，较旧 280dp 上限增加 25.9dp）；进度时间行底到中央小唱片顶间距 **17.9dp**（47px）；歌名像素带 y=1237–1292、歌手像素带 y=1327–1356（独立两行，歌手行字号明显较小）；播放中标签区域两帧差异像素 **382**，暂停后同区域差异像素 **0**；`dumpsys audio` 播放期确认有 AudioTrack。

## 5. 独立代码复核与逐项处理记录

- 已委派独立只读复核 Agent（参考 code-review、gestures skills）审查 git diff main 及全部未跟踪新文件，结论 Critical 0、Important 7。高价值问题已逐项处理并补回归测试，随后重跑全量门禁并在最终 APK 上复测下拉与 `.lrc` 导入：

| 复核项 | 处理与证据 |
|---|---|
| Important 1：直写路由 controller 曲线未拉直导致非 1:1 与阈值失真 | 改走 `BottomSheet.onDragStart`（线性化 `_sheetAnimation`）与 `onDragEnd`（`Split` 按当前进度重绑退出曲线），与 SDK 原生拖拽一致 |
| Important 2：反向动画/关闭竞争、多指抢占与半开残留 | 移动前校验 `route.isCurrent` 且非 reverse；松手完全按 SDK 顺序 fling/forward → `onDragEnd` → `onClosing`；忽略第二指。下拉中途 pop 路由 + 双指对抗测试通过 |
| Important 3：Listener 在竞技场外与列表/按钮双重响应 | 非滚动区改由参与竞技场的 recognizer 认领（按钮 tap 被取消）；列表区由列表自身 recognizer 主导，到顶后 overscroll 接力驱动面板。超 slop 下拉不误触按钮、跨顶连续下拉回弹不误关、顶部再拉关闭测试均通过 |
| Important 4：`TrackInfoPage` 异步返回后用 `ref` | 改为 `ConsumerStatefulWidget`，所有 await 后先判 `mounted` 再 invalidate |
| Important 5：编辑页 invalidate 切 loading 丢滚动/焦点/输入 | 显式 `skipLoadingOnReload: true` + 持久 `ScrollController`；外部 invalidate 期间输入文字与焦点保持测试通过 |
| Important 6：Activity 重建丢结果与晚到 I/O 二次回复 | 新增 `OnceMethodResult`（AtomicBoolean）单次回复，配单测验证晚到回调被忽略；「不保留活动」连同 FlutterEngine/导航一起销毁的存量共享边界见第 6 节说明 |
| Important 7：手动改歌手留下 0 首幽灵歌手 | `watchArtists` 改 INNER JOIN；手动曲目扫描跳过重写 metadata artist；编辑事务清理无引用 artists；改名+重扫无 0 首歌手测试先红后绿通过 |
| Minor 汇总 | 修复无 BOM UTF-16（NUL 奇偶检测）与 UTF-32 BOM/奇数长度保护（6 项解码单测）；保存窗口 `PopScope` 防返回 + 字段只读 + 容器级 invalidate；手动歌手 `insertOrIgnore` 保持首设大小写；播放反馈取 live 歌名、播放歌单弹层防并发/内联错误/样式补齐；VinylDisc 生命周期初值/去 build 副作用/补 `dark` 重绘比较；抓手 `ExcludeSemantics` 包住 GestureDetector；Modal `useSafeArea: true`；Radio/Checkbox 保留语义测试契约并补齐 leading、圆角、token 字色与选中色 |

---

## 6. 数据与使用边界（重要）

1. **保存的是应用内持久元数据覆盖，不改写原音频二进制标签**：标题/歌手/专辑与歌词存入 Drift 并抗重扫；原文件标签与 `rawGenreTags` 原样保留。这样避免 Android 14/15 MediaStore 写入授权差异及 MP3/FLAC 二进制重写损坏风险。
2. **歌词编辑/手动元数据暂不包含在现有本地备份导出包中**：现有备份契约只导出收藏、歌单、手动分类、历史与设置；卸载重装或从备份恢复不会带回这些歌词编辑（已在 `DATA.md` §7 明示）。
3. **歌词播放视图仍后置**：本次实现歌词编辑、导入、持久化与详情预览，不在播放页增加滚动歌词/逐字同步空入口。
4. **现有冷启动快照恢复不起播问题仍存在（非本次引入）**：直接点恢复态旧暂停快照的播放钮偶发不启动音频（前次设备报告已记录）；真机验证旋转时按既有经验从列表新鲜点歌起播验证，测试后恢复原曲目并暂停。
5. **开发者选项「不保留活动」边界**：该选项会连同 FlutterEngine 与导航状态一起销毁重建（音频/备份存量选择器同架构），因此跨 Activity 重建自动回填不在本轮范围；正常取消/退后台/晚到 I/O 的重复回调已由 `OnceMethodResult` 防护。
6. **未测项**：未开启 TalkBack 做读屏听播手势实测；未测千级曲库性能、系统减少动态真机切换（已由自动测试覆盖 `disableAnimations`）与 2 MB 以上大歌词文件真机 DocumentsUI 慢读；远端 CI 已实跑全绿（run 52089362265）。

## 7. 并行会话未提交改动保护

- 工作期间检测到另一会话在本工作区修改了 `AGENTS.md`（收敛为常驻规则）、`docs/STATUS.md`、`docs/HANDOFF.md`、`docs/eng/MULTI-AGENT-WORKFLOW.md` 与 toast-dialog 两份文档。
- 本分支提交**不会暂存或覆盖**这些外部未提交改动；本任务的跨会话交接与状态事实完整保存在本报告、方案文档、`CHANGES.md`、`DATA.md` 与证据 `README.md` 中。
