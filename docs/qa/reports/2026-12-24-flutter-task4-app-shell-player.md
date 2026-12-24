# Task 4 AppShell、固定三槽与播放页验证

日期：2026-12-24；分支：`feat/task-4-app-shell-player`；BASE：`d2a0e97`。

## 实现范围

- `StartupController` 接管权限初始化、授权后扫描、撤权取消/来源标记、MediaStore 对账与已持久化曲库的冷启动显示；GoRouter 增加 `/startup`、`/onboarding`，`StatefulShellRoute.indexedStack` 保留 `/library`、`/mine` 分支。
- `AppShell` 以固定 Stack 叠加 `FloatingNavBar`；208×62dp 底座、56dp 中央按钮上凸 8dp、首页/我的双 Tab、详情页首页/播放暂停/空槽、播放页 48dp 上一首/下一首。
- 播放页：圆形封面 24 秒旋转、单模式按钮顺序→随机→列表循环→单曲循环、收藏与撤销、更多菜单（加入歌单、歌曲信息）、拖动进度、内嵌错误/重试/断连继续、通知拒绝说明；无 Toast/Snackbar、无 ±10 秒按钮。
- 更多菜单通过根 Navigator 打开，避免被固定底座遮挡；加入歌单可新建歌单并写入，保留重复项独立 itemId。
- 数据：Drift v5 favorites；v6 playlists / playlist_items；逐步迁移与组合迁移测试。
- 动效：进入播放页 260ms 淡入 + 16dp 上移；系统减少动态 100ms 淡入且无位移、唱片不旋转；播放/暂停均持续旋转，App 后台暂停装饰动画；快速点击使用唯一 requestId。
- 去掉旧 `PermissionGate` 页面切换，统一由 `StartupController` 驱动；新增 `playbackEngineProvider` 供 UI 注入替身。

## 自动验证

| 命令 | 结果 | 证据/备注 |
| --- | --- | --- |
| `dart format .` | 通过，74 files，0 changed | 最终格式检查 |
| `flutter analyze` | No issues found | exit 0 |
| `flutter test` | **134/134 passed** | exit 0；含 26 项 Task 4 shell/player 测试 |
| `dart run build_runner build --delete-conflicting-outputs` | 成功 | 生成 favorites/playlists 代码 |
| `dart run drift_dev make-migrations` | 成功 | 生成 v5、v6 schema 与迁移步骤 |
| `flutter build apk --debug` | 成功 | exit 0；`app-debug.apk` 189,808,550 bytes；SHA-256 `8DE6BB46C8A57CBF86673976BCD972157620FC4D38A4032AC5F8C0BD74789AB8` |
| `./gradlew.bat testDebugUnitTest` | BUILD SUCCESSFUL | exit 0；本次未修改 Kotlin 源 |
| GitHub Actions `flutter-ci` run 51553740551 | 通过 | 提交 e2181b4；gen-l10n、build_runner、format、analyze、flutter test、gradle unit tests、debug APK 全通过 |

构建时 Flutter 提示 `integration_test` 与 `sqflite_android` 建议 compileSdk 36，当前项目仍为 35；该提示为既有工具链警告，APK 构建成功。

## Widget 测试覆盖（Task 4）

- 三槽与中央锚点：`/library` ↔ `/mine` 中央按钮矩形不变；进入播放页后左右槽变为 48dp，中心线与 56dp 中央按钮一致。
- 播放页进度时间行底部到中央按钮顶部实测 56dp；无 ±10 秒按钮。
- 四态模式循环并同步语义；收藏切换、内嵌反馈与只撤销最后一项；更多菜单出现加入歌单/歌曲信息并可新建歌单加入。
- 详情页首页/播放暂停/空槽；空槽移出焦点与语义树。
- 解码错误内嵌重试、设备断连内嵌继续播放、通知拒绝说明；无 SnackBar。
- 系统减少动态：唱片旋转停止但控制仍存在；分支状态（列表滚动）在进入播放页并返回后保留。
- 360/390/480dp 与 2.0× 字体压力测试无 RenderFlex 溢出；补充 360×640 2.0× 同时出现收藏反馈与播放错误时可滚动、无溢出。
- 快速点击中央按钮产生唯一 requestId；进入播放页过渡中途返回可落到曲库并保留锚点；根页快速双击中央唱片只 push 一个播放页；无歌曲时根页中央按钮仍可进入播放页。
- 语义标签：音乐/我的选中态、当前播放/已暂停、播放/暂停/上一首/下一首、四态模式；中央按钮暴露语义 tap 动作并有键盘激活焦点；当前导航项显示下划点。
- 暂停时唱片仍旋转；拖动进度时时间与语义预览随拖动更新；seek 失败回到真实位置；过期模式响应不覆盖最新意图；收藏反馈在后续位置更新中保留。

## 未覆盖

- 本会话没有连接 Android 真机；TalkBack 真机录屏、系统键盘、真实旋转/生命周期与 2× 真机截图未执行。以上是 Widget 测试，不等于真机验收。
- 歌单仅实现 Task 4 播放页所需的“加入歌单/新建并加入”；改名、删除、排序、歌单详情与完整“我的”卡片属于 Task 5。
- 歌曲信息页只显示已有曲目元数据；来源、格式与重选来源属 Task 5/6。

## 结论与下一步

- Task 4 自动验证通过，独立复核结论见下节。
- 下一任务 Task 5：浏览、收藏、最近、歌单与来源恢复。

## 独立复核

独立复核（task4-review）共报告 2 Critical、13 Important、7 Minor。Critical/Important 全部修复并补回归测试：

- Critical：2× 小屏叠加反馈/错误溢出（播放页改为可滚动安全布局）；中央按钮语义无 tap 动作（增加语义动作与键盘焦点）。
- Important：无曲/加载/不可播时根页无法进入播放页；快速双击重复 push；减少动态仍用 260ms 转场；暂停时唱片停止；拖动时间不预览；seek 失败不回滚；快速模式切换/过期响应覆盖；收藏与切歌竞态；播放页/我的/歌曲信息顶部安全区；当前导航下划点；面板无关闭按钮；playlist_items 缺索引；v5→v6 缺数据保留测试。
- Minor 已处理：根页中心语义包含播放/暂停状态；无曲中心标签与可点一致；收藏状态读屏标签；歌单错误重试；ID 使用微秒；其余（clearFeedback 未用、歌单重名冲突）留待 Task 5。
- 修复后 `flutter analyze` 无问题、`flutter test` 134/134 通过、最终 debug APK 重建成功。