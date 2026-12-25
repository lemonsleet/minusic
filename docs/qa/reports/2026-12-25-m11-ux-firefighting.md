---
id: QA-2026-12-25-M11-UX-FIREFIGHTING
title: M1.1 体验救火冲刺验证报告
status: dogfood-installed-pending-maintainer-feedback
owner: 项目维护者
version: 1.0.0
updated: 2026-12-25
---

# M1.1 体验救火冲刺验证报告

## 1. 当前结论

- 已批准并实施《M1.1 体验救火冲刺方案》的 4 项修改：非破坏扫描、取消 resume 自动全扫、点歌等待与当前列表队列、首屏收敛。
- 当前手机已覆盖安装 **`0.2.0+4`**（`versionCode=4`），未清库，原曲库和权限保留。
- 全量 Flutter 测试 **287/287**、原生 XML 单测 **33/33**、`:app:lintDebug`、`:app:lintRelease`、签名 release 构建均通过；`analyze` 为 `No issues found!`。
- 真机已验证：首页直接展示歌曲且无流派胶囊平铺；第一首《01.夜曲》可播放；播放页「下一首」进入当前列表第二首 `arctsound-arabian-cinematic-trailer-653497`；切后台再回来未出现重扫进度。
- **当前处于维护者 dogfood 阶段，不是正式发布结论；`main` 合并与 tag 仍冻结。**

## 2. 实施范围与根因映射

| 病灶 | 修复 | 回归证据 |
|---|---|---|
| `scanAll()` 预先把全库设 offline，取消后未扫到文件不可播 | 移除预先 offline；扫描中已扫描项正常 upsert，只有权威、非取消、完整成功后才 `markUnseenFilesOffline`；取消/异常不动可用状态 | `scanAll never takes the whole library offline during or after cancellation`、`only an authoritative full completion marks unseen MediaStore files offline` |
| 每次 resume 自动全库扫描；重复请求取消正在进行的扫描重来 | `refreshAfterResume()` 仅刷新权限；`LibraryController` 合并在途重复扫描；显式 SAF 导入和失败重试仍可 `replace: true` | `resuming does not trigger a full MediaStore rescan`、`a duplicate scan request coalesces instead of cancelling active work`、既有 retry 测试 |
| 播放引擎未就绪时点歌静默 return；点歌重新查库可能与界面顺序不同 | `queue_launcher` 等待 `playbackEngineProvider.future`，仅未就绪时提示「正在准备播放器」；首页、搜索、筛选页传当前可见 `items`，统一走 `playTracks` | `launch waits for an engine that is still preparing and keeps visible order`；真机媒体元数据顺序验证 |
| 首屏平铺流派胶囊、扫描和来源横幅挤压列表 | 移除首页 `_chipSection`；分类入口保留；扫描进度改轻量行；首页来源横幅只在 `revoked` 显示 | `library home keeps genre filters behind the genres entry`；`home_0.2.0+4.png` 与同时刻语义 JSON |
| offline 被一刀切禁播且离线标签消失 | 只有 `revoked` 阻止点击；offline 提示文本仍按 `availability != 'available'` 保留 | 既有 `favorite removal keeps an offline row undoable` 测试恢复通过 |

## 3. 测试过程与实际结果

## 2.1 独立复核与追加闭环

- 第一轮只读复核 `m11-review` 判 `Ready for dogfood: No`，指出原生失败被当成功、坏文件误 offline、控制器错误终态、WidgetRef 生命周期、revoked 不统一与扫描提示跳动。
- 修复后继续复核，补齐：原生 `isSuccessful` 协议与 MediaStore/SAF `fileId`；目录/文件 query null、SAF 空 Cursor 失败；对账事务内取消检查、提交后按文件 ID 恢复 available 与 source online；控制器 onError/onDone 终态、operation 分类与 picker generation 执行前/等待后复核；ProviderContainer 生命周期安全的 `_feedback`；Search UndoFeedback、revoked 文案统一与扫描区固定 48dp。
- 新增正向/负向回归：合法 picker 确实 importSaf、取消前次扫描后合法导入仍启动、队列阻塞时旧 picker 失效、取消事务回滚、提交后补偿、SAF 失败文件保留 available、Widget 卸载后反馈无异常。
- 最终 `m11-final-review` 确认 **Critical/Important/Minor 均无剩余，Ready for dogfood: Yes**。

### 3.1 RED → GREEN

- 新增扫描/队列/启动回归测试后，旧实现实际出现：`scanAll` 取消后两首不全是 `available`（false）、队列测试未就绪即返回、启动重复扫描取消旧任务。
- 实现后专项 22 项全部通过（`00:06 +22: All tests passed!`）。
- 全量 287 项最终通过（`01:00 +287: All tests passed!`）。

### 3.2 本地门禁

| 命令 | 结果 |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 137 文件，0 changed，exit 0 |
| Flutter `analyze` | `No issues found!`，exit 0 |
| Flutter `test` | **287/287 passed**，exit 0 |
| `./gradlew.bat :app:testDebugUnitTest` | BUILD SUCCESSFUL，exit 0 |
| `./gradlew.bat testDebugUnitTest` | BUILD SUCCESSFUL，exit 0；XML 共 33 项，0 failures/0 errors/0 skipped |
| `./gradlew.bat :app:lintDebug` | BUILD SUCCESSFUL，exit 0 |
| `./gradlew.bat :app:lintRelease` | BUILD SUCCESSFUL，exit 0 |
| Flutter `build apk --release` | 成功，63,953,467 bytes，SHA-256 `BD612ACA1B2BC28732AF75859A06E4BC3C1B5224287D23C8EA357C300A3968C6` |

说明：一次将 `testDebugUnitTest :app:lintDebug :app:lintRelease` 合并执行时出现过 Gradle 失败，随后逐项重跑均成功；本表只列实际逐项成功证据，未把合并命令算作通过。

### 3.3 真机验证（Xiaomi 2201122C / Android 15 / `ae7b51b1`）

1. `adb install -r .tools/minusic-m11-0.2.0+4.apk`：`Success`，exit 0；`dumpsys package` 为 `versionCode=4`、`versionName=0.2.0`。未卸载、未 `pm clear`。
2. 首页语义首项依次是 `全部歌曲 / 搜索 / 歌手 / 分类 / 按标题 / 01.夜曲 / 更多歌曲操作 / arctsound...`，没有 `古典/轻音乐/流行/摇滚/...` 流派胶囊。
3. 点击第一首左侧区域后，系统媒体会话显示：`description=01.夜曲, 周杰伦, 十一月的肖邦`，`state=PLAYING(3)`。
4. 在播放页点真实「下一首」按钮，媒体会话显示：`description=arctsound-arabian-cinematic-trailer-653497, 未知歌手, Download`，`state=PLAYING(3), position=150`，与首页可见第二首一致。验证后暂停。
5. Home 后台再启动 App，首页/播放页语义树没有 `已处理` 或 `正在扫描` 进度。

说明：早期自动化把 `KEYCODE_MEDIA_PLAY_PAUSE=85` 误当下一首使用，并且几次点击命中了列表坐标变化/非有效区域；这些尝试不用于证明通过。最终证据来自明确点击第一首有效区域和真实「下一首」按钮后的 `dumpsys media_session` 元数据，未将不确定尝试包装成通过。

## 4. 发布包与签名

- 文件：`E:\deepseek-harness\work-workspace\.tools\minusic-m11-0.2.0+4.apk`。
- 大小：63,953,467 bytes。
- SHA-256：`BD612ACA1B2BC28732AF75859A06E4BC3C1B5224287D23C8EA357C300A3968C6`。
- 证书 SHA-256：`8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`，与此前 release 包相同。
- Drift `schemaVersion` 仍为 7，无数据库迁移。

## 5. 维护者 3 分钟 dogfood 清单

1. 冷启动后立刻点一首歌，应该进入播放，不应无反应。
2. 从第一首按「下一首」，应该到当前列表第二首，不应跳去无关排序。
3. 切到微信/桌面再回来，点歌仍能播，不应整库出现「来源已离线」或重新扫描进度。
4. 首屏应直接看到歌曲，不再先看到一整片分类胶囊。
5. 请直接指出仍不顺手的页面/动作；该反馈比“CI 全绿”更优先。

## 6. 提交与远端 CI

- M1.1 代码与证据提交：`77fcdbb`（`fix(m11): harden scanning and playback dogfood flow`），已推送 `origin/feat/task-7-release-candidate`。
- GitHub Actions run `51768233604`：**completed / success**，`gh run watch --exit-status` 退出码 0；gen-l10n、build_runner、format、analyze、Flutter test、`./gradlew testDebugUnitTest`、debug APK 全部 ✓。

## 7. 未覆盖与风险

- 本轮未重新执行千级曲库、SAF 全链路、TalkBack、蓝牙耳机断连和 API 26–34 实体机验证；它们保留 Task 7 的既有验证边界，不能视为本轮新通过项。
- 首页首屏流派筛选已收进「分类」，但筛选状态保留在 Provider；长期多窗口队列/完整队列管理仍是后置范围，未扩展。
- 本轮未引入网络权限、未改原生扫描/播放桥和备份事务；`main` 与正式发布仍需维护者最终批准。
