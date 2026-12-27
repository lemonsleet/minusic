# 面板手势、歌曲编辑与歌曲详情/播放页现代化改造方案

> 日期：2026-12-27  
> 分支：`design/sheet-song-edit-player`（从本地 `main` `f3e965a` 切出，与 `origin/main` 一致）  
> 状态：已实现并通过本机自动门禁与 Android 15 真机验收（验收报告：`docs/qa/reports/2026-12-27-sheet-song-edit-player.md`），待维护者决定是否合入 main  
> 关联：`docs/product/CHANGES.md`、`docs/design/IMPLEMENTATION-HANDOFF.md`

## 1. 依据与范围边界

- 维护者明确要求：从主分支切设计修改分支；所有 bottom sheet 可在面板内容区域向下滑动关闭；列表项图标在左、文字紧接右侧；每个歌曲菜单增加「歌曲编辑」并进入修改页；修改基本信息、粘贴歌词或选择歌词文件；歌曲详情页增加编辑入口并重做视觉；播放页参考网易云音乐加大并调整黑胶、下移进度区，歌曲名不加粗、歌名第一行/歌手第二行；所有地方不得保留默认样式。
- 明确保留后置项：本次只交付歌词文本的录入、导入、持久化与详情预览，不提前实现播放页滚动歌词/逐字同步视图（仍在 `FUTURE-PAGES.md`）。
- 元数据写入边界：标题、歌手、专辑与歌词作为应用内持久数据写入 Drift，重扫不覆盖；不改写原音频二进制标签，避免 MediaStore 写权限、格式损坏与多文件副本一致性问题。手动分类继续复用 `ClassificationService` 唯一写入口。
- 本分支基于 `main`，不引入尚未合入主干的 `design/prototype-align-v112` 分支文件。

## 2. 视觉与交互契约

### 2.1 统一 Bottom Sheet

- 唯一入口 `showAppBottomSheet<T>` + 容器 `AppBottomSheet`，替换 `app/lib` 全部直接 `showModalBottomSheet` 调用。
- 视觉：顶部 R28 连续圆角、语义 surface 底色、柔和顶部阴影、36×4 自定义抓手、R16 分组行、明暗主题与材质 token 一致；遮罩、返回键、关闭按钮、抓手点按/读屏均可关闭，拖动不是唯一关闭方式。
- 面板内下拉：非滚动区域由参与手势竞技场的 recognizer 认领（按钮/列表正常输掉竞技场并取消 tap）；列表区域保留列表自身 recognizer 主导，列表到顶后的下拉 overscroll 通过 OverscrollNotification 接力驱动面板位移；通过 BottomSheet.onDragStart/onDragEnd 线性化并 Split 重绑曲线，松手按位移阈值 0.5 或下甩速度 700px/s 关闭，否则回弹，走原生 onClosing；反向动画中或第二指按下时不误写控制器。
- 列表行：`AppSheetActionRow` 使用左侧 40×40 圆角图标底盒 + 14dp 间距 + 紧邻右侧文字（可选副标题/尾部状态）；排序保留 `RadioGroup/RadioListTile` 语义并改 `controlAffinity: leading`，标题内放置排序图标紧邻文字；分类复选行统一 leading 控件与圆角选中底色。输入框统一 `appInputDecoration`（自定义填充、聚焦 accent 边框、内联错误，禁止默认 OutlineInputBorder）。

### 2.2 歌曲菜单与编辑页

- 所有歌曲菜单均出现 `歌曲编辑`：共享 `TrackActionsSheet`、播放页「更多」菜单、歌单条目快捷菜单。路由在 `/library` 与 `/mine` 分支下均为 `tracks/:trackId/edit`，返回使用 `Navigator.pop`。
- 编辑页：沉浸浅色/深色渐变背景、顶部返回 + 标题、实时预览卡（封面/标题/歌手/专辑）、基本信息分组卡（歌曲名称必填、歌手、专辑、分类入口与 Chips）、歌词分组卡（多行编辑、选择本地歌词文件、清空、LRC/纯文本识别、行/字数统计、文件名徽标）、重扫保留说明、底部主保存按钮。
- 表单规则：外置可见 label（非 placeholder-only）；保存时校验空标题并在字段下方显示错误、聚焦标题；异步保存期间防重复提交；失败保留全部输入并显示内联错误；成功刷新 `trackDetailProvider` 并返回上一页。
- 歌词文件：Android SAF `ACTION_OPEN_DOCUMENT`，MIME `text/*`、`application/octet-stream`、`application/x-lrc`；后台线程最多读取 2 MiB；支持 UTF-8 BOM、UTF-16LE/BE、严格 UTF-8 与 GB18030 回退；内容复制进数据库，不依赖临时 URI 权限。

### 2.3 歌曲详情页

- 头部：自定义圆形返回按钮、居中「歌曲详情」、右侧高对比胶囊「编辑」入口（图标左文字右）。
- Hero：大圆角渐变面板 + 圆角方形封面（含占位图形）+ 标题/歌手 + 时长/格式/可用状态徽标。
- 操作区：主按钮「编辑歌曲」与次按钮「编辑分类」并排（48dp 高、非默认样式）。
- 歌词预览卡：有歌词时去掉 LRC 时间标签做可读预览并显示 LRC/纯文本徽标；无歌词时给出「添加歌词」入口。
- 信息分组：「音乐信息」卡（歌手、专辑、当前分类标签、原始流派只读值、时长/格式摘要）与「文件与来源」卡（可用状态、相对路径、MIME/容器/编码、来源名称与状态、「查看来源与重连」按钮）。图标+标签置于每组行首，长路径换行，兼容 2.0× 字体。

### 2.4 播放页（参考网易云黑胶层次）

- 新组件 `VinylDisc`：尺寸 `min(屏宽×0.80, 324)`（390dp 宽为 312dp，360dp 宽为 288dp，明显大于旧上限 280dp）；金属/暗色外盘、同心密纹唱槽与高光、直径约 60% 的封面圆盘标签、中心轴孔、随播放摆动的唱针臂（减少动态/后台/暂停时停止旋转，唱臂位置用可打断 Tween）。点击大唱片切换播放/暂停，与底部小唱片并存且底部锚点不动。
- 信息顺序：黑胶下方第 1 行歌曲名（22sp，`FontWeight.w400` 不加粗、单行省略），第 2 行纯歌手名（15sp、muted、不加流派后缀、单行省略）。
- 次级操作行（播放模式、收藏、更多）放在进度区上方；进度滑杆与当前/总时长作为页面最底部内容，页底 padding 改为 `100 + viewPadding.bottom`，使时间行位于底部小唱片上方约 18dp，形成紧凑下沉重力区。
- 滑杆使用自定义 `SliderThemeData`（细轨 3.5dp、圆头滑块 12dp、强调色进度、语义对比轨道），内联反馈卡也改用主题 token 圆角样式。

## 3. 数据与技术方案

- Drift schema `7 -> 8`，`tracks` 新增 `album_source`（默认 `embedded`）、`lyrics_text`、`lyrics_source`、`lyrics_file_name` 四个可空/默认值列。执行 `drift_dev make-migrations` 与 `build_runner` 生成代码和 Schema8 快照，补 `from7To8` 迁移与 v7→v8 数据完整性测试。
- `LibraryDao.upsertAudio` 改为事务内按主键判断 insert 或 update；update 显式保留已有 `title_source/artist_source/album_source == 'manual'` 的字段，且不触碰歌词列；raw tag 表与封面/时长等技术字段照常刷新。
- `TrackDetail` 增加 `lyricsText`、`lyricsSource`、`lyricsFileName`；`LibraryDao.findTrackDetail` 读取这些列。
- `TrackEditorRepository`（feature data 层）负责事务写标题/歌手/专辑与歌词：手动歌手统一写入独立 `manual-artist:<规范化小写名>` 记录（与扫描 artistId 命名空间隔离，防止其他曲目重扫改写共享 Artists 行导致手动歌手被连带改名）；空白专辑归一为 null；空白歌词归一为 null；`saveTrackEdits` 唯一写入口。
- `LyricsFilePicker` 接口通过 Provider 注入，默认走 MethodChannel `local_music/library` 的 `pickLyricsFile`；Android 端复用 `PickerSession` 单飞状态机（新增 `LYRICS_OPEN(4105)`）和独立纯 JVM `LyricsDocumentOps` 解码器。
- `LibraryRepository.watchTrackById` 默认实现兼容测试替身，Drift 实现返回数据库监听流；播放器 UI 与底部小唱片优先显示该流中的最新标题/歌手/封面，使当前播放歌曲编辑后即时刷新。

## 4. 测试与验收门禁

- TDD：先写共享 BottomSheet 下拉/列表冲突/左图标右文字测试、编辑仓库重扫保留测试、编辑页文件导入与保存测试、详情页入口与预览测试、播放页几何/字重测试，并确认红灯原因正确。
- 验收矩阵：360/390/480dp、暗色主题、2.0× 字体不溢出、48dp 触控目标、减少动态下唱臂/唱片行为、TalkBack 语义按钮与滑杆标签、进度拖动 seek 不回归。
- 门禁：`dart format`、`flutter analyze --no-pub`、`flutter test --no-pub` 全量、Kotlin `testDebugUnitTest`（含新解码器测试）、`python scripts/validate_design.py`（若因新菜单/文案契约需更新，仅同步明确变更，不放宽检查）。
- 证据与提交：测试输出与未测边界如实记录 STATUS/HANDOFF/QA 报告；完成后按全局授权提交并 push 本分支，不合并 `main`、不打 tag、不创建 Release。
