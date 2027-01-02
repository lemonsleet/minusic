---
id: DOC-ARCH-DATA
title: Drift 数据模型与一致性规则
status: approved
owner: 项目维护者
version: 2.3.0
updated: 2026-12-28
supersedes: 1.x
tags: [drift, sqlite, migration, backup, android]
---

# Drift 数据模型与一致性规则

> 本文是正式产品数据设计，待维护者批准。`schema.sql` 仅作关系示意；实现以 Drift 声明与生成迁移为准。

## 1. 原则

- 单个 `AppDatabase` 由 core/database 提供，feature Repository 通过 DAO 访问；UI 不直接执行 SQL。
- 业务对象使用稳定 ID，路径/URI 只定位来源，不是曲目身份；列表下标不作为 ID。
- Drift Stream 驱动曲库、收藏、最近和歌单 UI；所有写入使用 Drift API，保证流更新。
- 扫描索引与用户数据分事务；重扫不覆盖收藏、歌单、手动元数据、最近和设置。
- 最短时长过滤（`import_min_duration_seconds`，0–120 秒，默认 0 不过滤）在扫描/导入批次写入前生效：跳过 `durationMs` 严格小于阈值的曲目；另有「过滤无法播放歌曲」开关（`import_filter_unplayable`，默认开启并随备份导出），开启时 `durationMs == null`（无法读取时长/疑似损坏）一并跳过并计入 `filteredCount`，关闭时未知时长保留并在阈值 >0 时计 `unknownDurationCount`；被跳过文件记入 `filteredFileIds`，已入库曲目保持可用状态，重连对账将其列入保留集合不误标离线。

## 2. 表与职责

| 表 | 关键字段 | 主要规则 |
| --- | --- | --- |
| sources | id, type, uri, displayName, grantedAt, lastSeenAt, status | MediaStore 逻辑单例；SAF 持久 URI；离线/撤权不删除 |
| audio_files | id, sourceId, externalId, uri, relativePath, sizeBytes, mtimeMs, contentHash, identityKey, availability, trackId | unique(sourceId, externalId)；每来源独立记录；identityKey 为全文内容哈希（`content-sha256:<hash>`），仅作去重辅助；trackId（v9）是文件到曲目的稳定链接，重扫经 audio_files.id/trackId 定位已有 track |
| tracks | id, identityKey, primaryFileId, title, artistId, albumName, durationMs, mimeType, container, codec, titleSource, artistSource, artworkRef, albumSource, lyricsText, lyricsSource, lyricsFileName, scannedTitle, scannedArtistName, scannedAlbumName | id 为独立稳定 ID（首个引入文件的定位符派生，与内容哈希无关、永不变更）；identityKey 为内容哈希弱提示、v10 起不唯一（同内容双副本是两条 track，各自保留引用，哈希命中且对方 primary 仍可用时不得合并），随外部改标签重扫更新；primaryFileId 指向 audio_files；手动来源的标题/歌手/专辑重扫保留；scanned*（v9）保存最近一次标签原值供恢复；歌词不随扫描覆盖 |
| artists | id, name, normalizedName, artworkRef? | 扫描歌手按规范化歌手名聚合：`metadata-artist:<规范化名>`（trim/折叠空白/小写），绝不含单曲哈希或 MediaStore artistId；未知歌手独立聚合；手动歌手写入独立 `manual-artist:<规范化名>` 命名空间，与扫描 artistId 隔离，避免其他曲目重扫连带改名 |
| favorites | trackId, addedAt | trackId 主键；范围变化/失联不删 |
| playlists | id, name, createdAt, updatedAt | 重名不静默覆盖；删除不影响 tracks/audio_files |
| playlist_items | itemId, playlistId, trackId, position | itemId 独立，允许同曲重复；顺序持久化 |
| play_history | id, trackId, playedAt, listenedMs | 听满 30 秒或过半取早；拖进度不累计 |
| playback_snapshot | id, currentTrackId, positionMs, queueJson, mode, queueVersion, updatedAt | 单行快照；异步保存；重启默认暂停 |
| settings_entries | key, value, schemaVersion | 版本化；后续主题/语言再扩展 |
| scan_jobs | id, sourceId, status, processedCount, totalCount, errorSummary, startedAt, finishedAt | 总数未知为 null；取消保留已提交；失败不阻断成功项 |

`albumName` 只满足当前媒体信息；专辑实体/页面后置。`artworkRef` 是可选扩展，不要求首版歌手头像。

## 3. 身份、去重与失联

1. 优先以 sourceId + mediaStoreId 识别文件；SAF 使用持久 URI。audio_files.id = `<sourceId>:<externalId>`。
2. audio_files 按来源分别保留并经 trackId 链接到 track；重扫先经 audio_files.id/trackId（其次 primaryFileId、旧 identityKey）定位已有 track 并更新其 identityKey，外部改标签不裂曲，收藏/歌单/历史/歌词引用不丢失。identityKey 只作弱提示：文件首次出现时仅当命中 track 无其他可用 primary 才认领（副本已消失后回来），对方 primary 仍可用时新建 track，不合并、不劫持引用。primaryFileId 在同 track 的链接文件中按可用性选择。用户有意重复加入的 playlist_items 不合并。
3. 同名不同录音保留不同 file/track；未知时长不当 0 秒。
4. 文件离线、撤权或路径失效时标为 offline/revoked；track、收藏、歌单、历史引用继续保留。
5. 重连只自动关联可靠唯一匹配；冲突由用户选择，未找到不删除引用。
6. **来源状态值域（授权与对账拆分）**：`sources.status` 与 `audio_files.availability` 共用词表但分属两维——授权状态 `revoked`（权限被撤）/`removed`（用户移除来源，文件同标 `removed`，不得混标 `revoked`），只能由显式重新授权、重新添加或成功的整源对账清除，单文件重扫/重试不得洗掉整源状态；对账结果 `online`（全部可用）/`partial`（部分文件 offline、其余可播）/`offline`（无可用文件）始终由文件 availability 推导，1 个文件离线只使整源 `partial`，不得判整源不可用。恢复预览的待授权来源同时包含 `revoked` 与 `removed`。

## 4. 事务边界

- **扫描批次：**upsert sources/audio_files/tracks/artists 与 scan_jobs；单个坏文件只记错误，不回滚整批；已存在的 track 显式 update，仅保留 manual 来源的标题/歌手/专辑，不改写 lyrics 列（禁止 REPLACE 重置省略列）。
- **歌曲编辑：**`TrackEditorRepository.saveTrackEdits` 在单事务中校验非空标题、写入 `manual-artist:*` 歌手行并更新 tracks 的标题/歌手/专辑来源为 manual。歌词三态：未传不改、空串清空三列、文本更新；只改标题/专辑不误清歌词。清空歌手或显式「恢复标签歌手」回退到 scannedArtistName 并标记 embedded，后续重扫继续跟随标签，不再永久钉死「未知歌手」。分类/流派与 raw tag 已随 v1.13（schema v10）移除，编辑页无此字段。
- **歌单：**改名、添加/移除、排序同事务提交；失败恢复数据库原顺序。
- **播放快照：**异步独立写入，不阻塞音频线程；只接受最新 queueVersion。
- **恢复：**先校验并生成当前安全备份，再单事务整包替换；失败回滚到替换前。

## 5. 查询与性能

- audio_files(identityKey)、audio_files(trackId)、tracks(primaryFileId)、tracks(artistId)、tracks(identityKey)、playlist_items(playlistId, position)、play_history(trackId, playedAt)、play_history(playedAt DESC, id DESC) 建索引（与 `app_database.dart` 的 `_create*Indexes` 一致）。
- 曲库分页与虚拟列表使用同一稳定排序；搜索/筛选变更重置分页，返回恢复查询与滚动。
- 大库先以索引和分页实测；需要 FTS 时另建可重建搜索索引，tracks 仍是权威数据。
- 封面缓存与缩略图不进入主数据或备份，只保存可重建引用。

## 6. 迁移与生成

- schemaVersion 只在有迁移计划时递增；每次结构变化先保留上一版 schema 快照。
- 使用 `drift_dev make-migrations` 生成逐步迁移并运行迁移测试；禁止无迁移直接改版本号或手改生成文件。
- 构建执行 `dart run build_runner build`；生成失败即阻断，不手写 `*.g.dart` 绕过。
- 覆盖升级至少验证收藏、重复/失联歌单项、手动元数据与歌词、最近和设置；原文件不得改变。
- 历史版本（`schemaVersion = 9` 阶段）：`from7To8` 为 tracks 添加 `album_source`（默认 embedded）及可空的 `lyrics_text`、`lyrics_source`、`lyrics_file_name`；`from8To9` 为 audio_files 添加可空 `track_id`、为 tracks 添加可空 `scanned_title`/`scanned_artist_name`/`scanned_album_name`，并一次性修复存量坏数据：按规范化名合并被单曲哈希拆分的歌手行、合并同 primary_file 的裂曲（收藏/歌单项/历史/歌词/播放快照引用迁移到保留曲；合并时 donor 更新鲜则 scanned_* 标签原值以 donor 覆盖）、解除手动「未知歌手」钉死、回填 file→track 链接。快照 `drift_schema_v9.json`、`schema_v9.dart` 与 steps 已生成，v1–v9 全路径迁移与 v8→v9 数据完整性测试覆盖。
- 当前 `schemaVersion = 10`（`AppDatabase.currentSchemaVersion`）：`from9To10` 按子表优先顺序删除 `genre_overrides`、`genre_aliases`、`track_genre_tags`、`track_genres`、`genres`（v1.13 分类/流派移除），并重建 tracks 去掉 identity_key 唯一约束；收藏/歌单/历史/歌词/手动元数据不受影响，v9→v10 旧库夹具完整性测试覆盖（含 genre 数据的旧库迁移后 genre 表不存在、其余数据完整）。历史迁移中创建 genre 表的步骤保留（旧版本升级需先建表再于 v10 删除），不是现行功能。
- **防降级：**打开比当前 schema 更新的数据库时 `onUpgrade` 抛 `DatabaseDowngradeException`，启动探针捕获后展示提示页（重装新版恢复、勿卸载），不写库不崩溃。已发布的旧包无法回溯加此守卫；Android 系统本身拦截 versionCode 降级直装，`adb install -d` 强装旧包仍可能在旧代码内报错，处理方式是重装新版（见 RUNBOOK）。

## 7. 备份与恢复

- 备份包含 favorites、playlists/items、play_history、settings_entries、手动标题/歌手/专辑覆盖与歌词文本（`trackMetadata` 段）及格式版本；不包含播放队列/播放快照，避免跨曲库恢复产生悬空引用；不再写分类/流派字段，旧备份含 `genreOverrides` 段时解码忽略（不校验其行内容）。`appSchemaVersion` 与 DB schemaVersion 对齐（当前 10），解码接受兼容区间 7–10：存量标称 7 的 v8 备份（旧硬编码）与真实 v7 备份均可恢复，未来版本拒收。无 `trackMetadata` 段的旧备份恢复时保留当前手动编辑/歌词，不误清；带该段的备份整段替换，但回退阶段 scanned_* 为 null 的手动字段不得清值或改 source（存量手动编辑不被备份损坏）。旧备份以内容身份为 trackId 时，恢复预览与替换前按 tracks.identity_key（其次 audio_files.identity_key 经 file→track 链接）解析到当前 track id，仅唯一匹配才映射，歧义/未命中在预览中列为未解析。
- 不包含原音频、数据库缓存、封面缩略图、系统授权或绝对路径可移植性承诺。
- 恢复前展示备份/现有数量、时间范围、替换数据和待授权来源；当前数据安全备份成功前不得替换。
- 成功后刷新所有 Repository/Provider；失败保留原数据和损坏备份供诊断，不伪装部分成功。
