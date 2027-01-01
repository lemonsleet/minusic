# 缺陷日志（与需求变更分离）
| ID | 描述 | 复现 | 严重度 | 状态 |
| BUG-001 | v3 误读三栏布局 | 见 HANDOFF | 设计 | closed(用户纠正) |
| BUG-002 | v4 中文文件名正则压同名的 | 复现:正则[^\w] | 工程 | closed(改ASCII) |
| BUG-003 | C 导航文字重复 | 截图 | 视觉 | closed |
| BUG-004 | 从 SAF 选择器返回时，持续拒绝被误判为刚撤权，导致导入被取消 | 真机 scan_jobs 两次 cancelled、tracks/sources 为空；Widget 回归复现 | 高 | closed（仅 granted→denied 取消，SAF 恢复不取消；真机导入通过） |
| BUG-005 | 播放适配器用两个 AudioPlayer 做候选交换，但 just_audio_background 只允许一个播放器实例；正式应用第二首起加载失败，系统媒体会话无状态、媒体键无效 | 真机 Android 15：首曲出声，但 media_session 为 NONE；插件源码 init 抛 single player instance；集成测试未初始化后台插件，未暴露 | 严重 | closed（382ba06：单播放器常驻，加载失败恢复旧曲与位置并保持播放/暂停；恢复事件带当前 requestId；集成测试共用后台初始化。真机切歌、Home 后台、媒体暂停/播放均通过） |
| BUG-006 | Task 5 来源对账复用普通 scanAll，会把 pending 文件提前改写为 offline，导致真正消失的文件无法识别 | DAO/Repository 回归：对账后应仅标记未重新出现的文件，并保留收藏、歌单、最近引用 | 高 | closed（新增 scanAllForReconcile 保留对账前 pending 标记，结束后 finalizePendingFiles；browse_repository_test 覆盖失联保留） |
| BUG-007 | 重复歌单项让 QueueEngine 无法唯一选择来源 | 同曲两次出现后点播或播放全部报 source_offline；重复项 QueueEngine/PlaybackController 回归 | 高 | closed（playlist itemId 贯穿启动与队列，按 occurrence 播放） |
| BUG-008 | 对账异常、取消仍 finalize pending，可能整库误离线 | 注入早期 I/O 错误、取消及未完整事件流；检查 pending 恢复 | 高 | closed（仅 isSuccessful 权威完成可 finalize；失败/取消恢复可用状态） |
| BUG-009 | 跳转到结尾误记最近，单曲循环不生成新历史会话 | seek-to-end 负例、稀疏自然完成、同 entry 第二次播放控制器回归 | 高 | closed（按真实连续收听计时；重播显式新会话） |
| BUG-010 | 自动分类撤销被写成手动覆盖，未映射 raw tag 可进入覆盖表 | auto→manual→undo→重扫；未映射标签手动分类测试 | 高 | closed（快照真实 override；可编辑集合仅预置/未分类） |
| BUG-011 | 旧撤销失败后覆盖新动作或复活已清空动作 | delayed Completer 的 push/clear 竞态测试 | 高 | closed（所有状态迁移递增 serial，失败仅恢复仍当前的动作） |
| BUG-012 | SAF 来源刷新硬编码对账 MediaStore | 两来源共存，刷新 SAF 并断言只导入其 URI | 高 | closed（sourceId 贯穿 UI/Repository，按来源类型扫描） |
| BUG-013 | 参数化搜索/筛选 Provider 永久缓存订阅 | 最后一个监听者离开后的 ProviderContainer 生命周期测试 | 高 | closed（paged/artists/trackDetail family 改 autoDispose） |
| BUG-014 | 歌单排序等待后下标错项且缺少上下移，多选缺非长按入口和 Back 处理 | 移除并发稳定邻居测试；上下移、菜单选择、三表面 Android Back Widget 测试 | 高 | closed（itemId 邻居事务、上下移、PopScope） |
| BUG-015 | 搜索 60、收藏/最近 500 后内容不可达 | 61 条搜索与 501 条收藏/最近加载更多 Widget 测试 | 高 | closed（keyset/加载窗口用户驱动分页，真实总数） |
| BUG-016 | 批量分类全失败静默关闭，加载失败永久等待 | 全失败、部分失败、加载失败及重试 Widget 测试 | 高 | closed（成功/未变/失败分项反馈，全失败留面板） |
| BUG-017 | 安全备份逐表读取非一致快照，且快照后并发写入会在整包替换时被静默覆盖 | 安全备份写出回调中并发插入历史/收藏，断言替换中止且新数据保留 | 严重 | closed（85fe48c：单读事务快照 + 写事务内 expectedCurrent 比对，冲突抛 RestoreConcurrentModification） |
| BUG-018 | 恢复已提交后读取待授权来源或执行 UI 后置步骤失败，被误报为“恢复失败，当前数据未改动” | pendingSourceNames 注入失败、提交后步骤异常测试 | 严重 | closed（85fe48c：pending 来源提交前读取，提交后零 await；UI try/catch 只包提交段） |
| BUG-019 | 恢复后部分 Future/参数化 Provider 缓存旧值；重选坏文件或取消选择后仍保留并可确认上一份预览 | 预热 favoriteCount 后恢复断言刷新；A 有效→坏 B/取消后断言确认按钮消失 | 高 | closed（85fe48c：失效派生/查询 Provider；每次 pick 开始及异常先清空预览） |
| BUG-020 | 恢复预览/结果缺歌单条目计数、时间范围、未解析 ID 或未回设置页；错误提示泛化；重复覆盖对与历史 id/同时间戳顺序丢失；codec 拒绝空设置值；设置 schemaVersion 被重置 | 编解码/服务/Widget 测试覆盖六类计数、缺引用拦截、重复覆盖对与历史 id、空值与 schemaVersion 往返 | 高 | closed（85fe48c、484e091） |
| BUG-021 | 恢复提交时页面已退出仍使用已卸载 WidgetRef 抛 StateError 丢结果；上次恢复成功横幅在后续失败或离开重进设置页后复现 | 安全备份挂起期间卸载 RestorePage 后放行提交；成功 A→失败 B→返回；底部导航离开后经 Mine 齿轮重进 | 高 | closed（484e091、08cb66f：ProviderContainer 收尾；一次性横幅本地接管与消费） |
| BUG-022 | 备份整表导出并覆盖 settings，把 audio_permission_requested / notification_permission_requested 带到新设备，导致系统音频/通知权限不再弹窗或重复弹窗 | 预置两个权限标记与外观设置，导出与恢复后断言标记保持本机值 | 高 | closed（484e091：权限请求标记导出/解码/替换双侧排除） |
| BUG-023 | SAF 打开严格限定 application/json 选不到被报为 text/plain 的备份；持久权限失败阻断临时授权读写；主线程执行最大 32 MiB SAF I/O；写入侧无 32 MiB 上限 | 原生 JVM 测试覆盖 MIME 白名单、flags 交集、编码超限抛 BackupDocumentTooLarge；代码审查核对后台 executor 与尽力持久化 | 高 | closed（484e091） |
| BUG-024 | 用户主动取消安全备份却显示“安全备份失败”告警；安全备份阶段的 picker_active 等 typed SAF 原因丢失；picker_start_failed 误提示检查存储权限 | 分别模拟取消安全备份、安全备份抛 picker_active/backup_io_error 与 picker_start_failed，断言各自文案 | 中 | closed（484e091：SafetyBackupCancelled 独立类型、SafetyBackupFailed 保留 cause、补 picker_start_failed 映射） |
| BUG-025 | 关于页初版硬编码 `0.1.0+1`/在 StatefulWidget 内直连 MethodChannel；修正时原生 `getAppVersion` 又在 minSdk=26 下无判断调用 API 28+ `longVersionCode` 且无 try/catch | 代码审查 + 独立复核 `MainActivity.kt:33`；若真机为 API 26–27 将抛 `NoSuchMethodError` | 严重 | closed（`d0a76bf`：新增 `AppVersionRepository` 经 Provider 注入，UI 改 ConsumerWidget；原生补 API 26–27 `versionCode` 分支、API 33 `PackageInfoFlags.of(0)` 与 `version_unavailable` catch，Dart 侧 `is String`/`is int` 防 TypeError；真机 `0.2.0+2`/`0.2.0+3` 关于页均显示真实版本） |
| BUG-026 | release 签名门禁只看 `key.properties` 是否存在，缺字段或 keystore 丢失时报错含糊，钩子只覆盖部分打包任务 | 独立复核 `build.gradle.kts`；三种坏配置实测 `./gradlew :app:packageRelease` | 严重 | closed（`d0a76bf`：校验四键非空且 keystore `isFile`，统一 `rootProject.file` 解析，覆盖 `packageRelease`/`packageReleaseBundle`/`signReleaseBundle`/`bundleRelease` 等 `doFirst` 阻断；实测三种坏配置 release 构建 exit 1 输出 `Refusing debug-signed release`，debug 单测仍 exit 0；同日双 release 同证书 `adb install -r` 覆盖成功） |
| BUG-027 | `TrackTile` 更多操作按钮在部分主题下高度不足 48dp（360dp 矩阵实测高 25.5dp），`trailingText` 无宽度限制；`undo()` 无防重入、`addToPlaylist` 未清 `_undoAddedAt` | 真机 360dp 矩阵扫描 `a11y_matrix_results.json` + 独立复核 Minor | 中 | closed（`d0a76bf`：IconButton `minimumSize: Size(48,48)` + `padded`；`trailingText` `maxWidth: 96` 单行省略；补 360dp+2.0× 共存 Widget 测试与 `_favoritePending` 互斥；终审后真机矩阵可见行菜单全部 `48.0×48.0dp`、360/390/480×1.0/2.0 溢出 0） |
| BUG-028 | 每次 resume 与 `scanAll()` 预先全库 offline 叠加，扫描取消后未扫到歌曲残留不可播 | 维护者实测体验差；代码复核 `app.dart`/`startup_controller.dart`/`library_repository.dart` 证实；M1.1 取消扫描回归测试先失败后通过 | 严重 | closed（M1.1：resume 不自动扫描、仅在权威完整完成后对账缺失文件，取消/异常不标离线） |
| BUG-029 | 播放引擎未就绪时点歌静默 return；点歌重新查库使下一首可能不跟随当前列表 | 代码复核 `queue_launcher.dart` 与首页/搜索/筛选调用点 | 高 | closed（M1.1：等待引擎 future 并仅未就绪时内嵌提示；当前可见列表直接传 `playTracks`，真机第一首→第二首媒体元数据验证） |
| BUG-030 | 首页平铺流派胶囊与扫描/来源横幅挤压歌曲，扫描中布局易位移 | 首屏语义与页面结构检查 | 中 | closed（M1.1：流派收进分类入口，扫描提示轻量行，首页来源横幅只在 revoked 显示；首屏直接展示歌曲） |
| BUG-031 | 原生异常/query null 曾被当权威成功，单文件失败被误当消失；对账取消可在检查与写入之间发生 | 独立复核；补原生 isSuccessful、MediaStore/SAF fileId、目录/文件 null 与空 Cursor 测试、事务内取消与提交后补偿 | 严重 | closed（M1.1：真实成功协议、失败文件保留 available、对账事务回滚/按 ID 补偿恢复并恢复 source online） |
| BUG-032 | picker 旧操作可在新扫描后返回并覆盖；代次校验初版曾使合法 import 自我失效 | 独立复核队列交错场景；正反 generation 测试 | 高 | closed（M1.1：picker generation 入队与执行后复核，仅无显式 generation 时自增；合法 import 与取消前次扫描后导入均正向通过） |
| BUG-033 | 点歌跨 await 读 WidgetRef，页面卸载后可能 StateError；搜索页无内嵌反馈 | 独立复核生命周期路径 | 高 | closed（M1.1：同步捕获 BuildContext 的 ProviderContainer，_feedback 捕获容器销毁 StateError；搜索页补 UndoFeedback） |
| BUG-034 | 扫描歌手 id 拼入单曲全文哈希（`metadata-artist:<identityKey>`），同一歌手拆成 N 个同名歌手 | gateway 解码两首同歌手不同哈希 + DAO 聚合测试 | 严重 | closed（批次 A：歌手 id 改规范化名 `metadata-artist:<规范化名>`，v9 迁移合并存量拆分行） |
| BUG-035 | tracks.id 等于全文哈希，外部改标签重扫裂成两条，收藏/歌单/分类/历史/歌词引用丢失 | 同 externalId 改 identityKey 重扫真实链路测试 | 严重 | closed（批次 A：独立稳定 track id + audio_files.track_id 链接定位，identity_key 随重扫更新；v9 合并存量裂曲并迁移引用） |
| BUG-036 | 清空歌手永久钉死手动「未知歌手」；只改标题/专辑误清歌词 | 编辑器三态与恢复标签测试 | 高 | closed（批次 A：清空/恢复入口回退标签原值并标记 embedded；lyricsText 未传不改、空串清空、文本更新） |
| BUG-037 | 备份不含手动标题/歌手/专辑与歌词；appSchemaVersion 硬编码 7 与 DB 8 不符 | 编解码区间与仓库导出/恢复测试 | 高 | closed（批次 A：新增 trackMetadata 段，版本对齐 DB 9 且接受 7–9，旧备份恢复保留当前编辑） |
| BUG-038 | 旧包打开更新的数据库直接崩溃/报错 | user_version=99 降级打开测试 + 提示页 Widget 测试 | 高 | closed（批次 A：防降级守卫抛 DatabaseDowngradeException，启动探针展示提示页不写库；已发布旧包无法回溯，见 DATA.md/RUNBOOK） |
| BUG-039 | 键盘弹起时 Tabbar 随 AppShell Scaffold 收缩被顶到键盘上方悬浮 | 搜索等页聚焦输入框弹键盘，观察底部 Tabbar 上移 | 高 | closed（2026-12-30 修复 resizeToAvoidBottomInset=false；小米 12 Pro 实测键盘前后 Tab 中心 Y=2250/2250 位移 0px）
| BUG-040 | 小唱片/播放键在暂停、错误或无当前曲时点击无播放反馈（纯进页或不可用态直接 return） | 暂停态点非播放页小唱片只进页不出声；错误态点底部播放键 canTapCenter 置空直接无响应 | 高 | closed（2026-12-30 四态点击表 + 根治扫描期路由 refresh 高频抖动与 push 竞态，分支 Navigator 直压栈；真机 8/8 首点进页返回、详情页往返正确）
| BUG-041 | 带关闭的顶部重要通知条永不自动消失、不能横滑且位置过高盖标题；内嵌可关闭横幅占文档流不自动关 | AppMessageOverlay warning 分支 _schedule 直接 return 且无横滑手势；InlineFeedbackBanner 无 timer | 高 | closed（2026-12-30 Overlay 统一 5s/6s 自关、左右横滑、viewPadding.top+64dp、按住暂停；widget 测试验证，真机未做 5s 计时）
| BUG-042 | 首页未按 DESIGN/PAGES 实现：缺全宽吸顶搜索框，多出排序行、48dp 空块与右上小图标，内嵌横幅推挤列表 | 对照 library_page.dart:288-483 与 DESIGN.md:131-138；真机 UI 树实测标题+搜索/歌手图标+按标题排序行 | 高 | closed（2026-12-30 首页 Minusic+右上设置、去排序/计数/时长行、吸顶全宽搜索；小米 12 Pro 实测通过）
| BUG-043 | 歌手/专辑网格底部 padding 为 0，最后一行被底部悬浮小唱片（距底 31–87dp）遮挡 | artists_page.dart、albums_page.dart 列表 padding fromLTRB(inset,18,inset,0) | 高 | closed（2026-12-30 bottom_clearance.dart 统一壳层底部净空；widget 测试覆盖，真机未单独拍最后一行网格）
| BUG-044 | 首次启动/无队列时小唱片显示为近黑圆（colors.vinyl 兜底），且点击不从全部音乐起播 | floating_nav_bar.dart:825 底色与 _DiscArtwork fallback 均用 colors.vinyl | 高 | closed（2026-12-30 非黑唱纹待机态与无队列从全部音乐起播；单测与壳层测试覆盖）
| BUG-045 | 切换主题配色后应用页面背景色不变（仅 accent 变） | AppTheme.build standard/neumorphic background 写死中性色不随 palette 变化；FloatingNavBar._shellColors 硬编码 hex | 中 | closed（2026-12-30 背景随配色 soft 联动；小米 12 Pro 实测 RGB 随朱弦/紫竹调变化）
| BUG-046 | 英文下歌曲过渡五卡文字挤压变形、配色 8 圆点名称省略显示不全 | 过渡卡可用文字宽约 55dp 放不下 Crossfade；配色单行 8 格每格约 44dp 放不下 Huangying | 中 | closed（2026-12-30 过渡 96dp 横滑卡、配色 4×2 32dp 全名网格；英文下真机 Huangying/Zizhu 全名与横滑 Off 可见）
| BUG-047 | 音乐来源页 /sources 显示悬浮小唱片 | AppShell mode 分支未将 /sources 纳入隐藏，落为 NavMode.fab | 中 | closed（2026-12-30 来源页纳入隐藏底栏/小唱片；真机从详情页进真实音乐来源页 nav 节点数=0）
| BUG-048 | 播放页存在两颗播放/暂停按钮，侧键与点赞有圆底背景，歌名组与进度条间留大断层；返回为左箭头且无下拉关闭 | player_page.dart 64dp _PlayerPlayButton + AppShell 56dp _PlayerPlayPauseButton；_PlayerIconButton Material 圆底；Spacer 隔断；Icons.chevron_left_rounded | 高 | closed（2026-12-30 单 56dp 播放键五键平行无背景、歌名贴进度条、下箭头与下拉关闭；真机几何与像素实测全过）
| BUG-049 | 拖动唱臂落盘释放执行快进 seek 而非切下一曲；唱臂 Flutter 支点参数仍是旧值未对齐原型 pivot(352,214) | player_page.dart:416-447 _onArmRelease 调 seek；vinyl_disc.dart:177-187 旧支点参数 | 中 | closed（2026-12-30 唱臂落盘切下一曲不 seek、支点 352,214 与内联 transform 对齐；widget 测试与原型 87/87 验证，真机未注入拖臂手势）
| BUG-050 | 多语言以中文 app_zh.arb 为模板且 UI 散落硬编码中文；分段切换组件偏高无滑动动画；BottomSheet 右上角叉号残留且在玻璃材质下半透明；全应用仍混用 203 处 Icons.*（另注释 1 处） | l10n.yaml template 为 app_zh.arb；SettingsSegmented 约 56dp 静态换色；玻璃下 colors.surface alpha=0.88；代码 Icons.* 203 处/34 文件 | 高 | closed（2026-12-30 app_en.arb 主模板默认仍跟随系统未知回退英、44dp 滑动分段、Sheet opaqueSurface 去叉号、Lucide 并入 MinusicIcons 零 Icons.*；真机分段与 Sheet 实测过）
| BUG-051 | 播放页进出场偏慢（完整 720ms / 标准 420ms） | 点小唱片进入播放页计时 | 低 | closed（未提交：`playerEnterDuration` 改 480ms、`playerStandardEnterDuration` 改 300ms；真机 2201122C 验证） |
| BUG-052 | 播放页进场动画中 TabBar 叠在播放页面上面 | 点小唱片观察上升过程底部 | 中 | closed（未提交：`PlayerEntrance` Stack 将 flight shell 放在 content 之前并加稳定 `ValueKey`，避免重挂载崩溃；真机逐帧验证 TabBar 不再覆盖面板） |
| BUG-053 | 播放页退场结束瞬间小唱片闪一下 | 播放页点向下箭头或系统返回观察末帧 | 中 | closed（未提交：飞行封面 `DecoratedBox` 改 `Container` 使 padding 落在 2dp 边框内、进度环改 `painter` 画在底层、补齐表面色描边；`_localPlayerRoutes` 在 `AnimationStatus.dismissed` 同帧清理；真机箭头/返回两种退场封面稳定在 118px 无跳变） |
| BUG-054 | TabBar 页面小唱片顶部有一条半透明阴影 | 曲库页观察小唱片正上方 | 低 | closed（未提交：移除 `FloatingNavBar` 根态 `Transform.scale` 椭圆 `RadialGradient` 阴影，仅保留底座向下投影；真机顶部上方像素 (242,246,245)–(230,234,233) 无暗带） |
