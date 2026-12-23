---
id: DOC-ARCH-DATA
title: Drift 数据模型与一致性规则
status: approved
owner: 项目维护者
version: 2.0.0
updated: 2026-12-23
supersedes: 1.x
tags: [drift, sqlite, migration, backup, android]
---

# Drift 数据模型与一致性规则

> 本文是正式产品数据设计，待维护者批准。`schema.sql` 仅作关系示意；实现以 Drift 声明与生成迁移为准。

## 1. 原则

- 单个 `AppDatabase` 由 core/database 提供，feature Repository 通过 DAO 访问；UI 不直接执行 SQL。
- 业务对象使用稳定 ID，路径/URI 只定位来源，不是曲目身份；列表下标不作为 ID。
- Drift Stream 驱动曲库、收藏、最近和歌单 UI；所有写入使用 Drift API，保证流更新。
- 扫描索引与用户数据分事务；重扫不覆盖收藏、歌单、手动分类、最近和设置。
- 首发全部音频入库，无时长过滤；durationMs 只用于展示和播放。

## 2. 表与职责

| 表 | 关键字段 | 主要规则 |
| --- | --- | --- |
| sources | id, type, uri, displayName, grantedAt, lastSeenAt, status | MediaStore 逻辑单例；SAF 持久 URI；离线/撤权不删除 |
| files | id, sourceId, externalId, uri, relativePath, sizeBytes, mtimeMs, contentHash, identityKey, availability | unique(sourceId, externalId)；每来源独立记录；identityKey 由 mediaStoreId/path+size+mtime/contentHash 按可靠度生成 |
| tracks | id, identityKey, primaryFileId, title, artistId, albumName, durationMs, mimeType, container, codec, titleSource, artistSource | identityKey 唯一；primaryFileId 指向 files；未知字段可空；展示名由 Repository 补全 |
| artists | id, name, normalizedName, artworkRef? | 同名不自动合并；未知歌手独立；头像扩展后置 |
| genres | id, name, isPreset, sortOrder | 预置风格与未分类视图 |
| genre_aliases | alias, genreId | 明确别名、大小写不敏感，不从文件名猜分类 |
| track_genres | trackId, genreId, origin, rawTagValue | 联合主键(trackId, genreId, origin)；tag/manual 多类归属；rawTag 全保留 |
| genre_overrides | trackId, genreId, createdAt | 手动覆盖优先；清除回自动；重扫不删除 |
| favorites | trackId, addedAt | trackId 主键；范围变化/失联不删 |
| playlists | id, name, createdAt, updatedAt | 重名不静默覆盖；删除不影响 tracks/files |
| playlist_items | itemId, playlistId, trackId, position | itemId 独立，允许同曲重复；顺序持久化 |
| play_history | id, trackId, playedAt, listenedMs | 听满 30 秒或过半取早；拖进度不累计 |
| playback_snapshot | id, currentTrackId, positionMs, queueJson, mode, queueVersion, updatedAt | 单行快照；异步保存；重启默认暂停 |
| settings | key, value, schemaVersion | 版本化；后续主题/语言再扩展 |
| scan_jobs | id, sourceId, status, processedCount, totalCount, errorSummary, startedAt, finishedAt | 总数未知为 null；取消保留已提交；失败不阻断成功项 |

`albumName` 只满足当前媒体信息；专辑实体/页面后置。`artworkRef` 是可选扩展，不要求首版歌手头像。

## 3. 身份、去重与失联

1. 优先以 sourceId + mediaStoreId 识别文件；SAF 使用持久 URI。
2. files 按来源分别保留；tracks 以 identityKey 做身份去重并选择 primaryFileId，其他来源仍留在 files 供重连，不在 file 层直接合并。用户有意重复加入的 playlist_items 不合并。
3. 同名不同录音保留不同 file/track；未知时长不当 0 秒。
4. 文件离线、撤权或路径失效时标为 offline/revoked；track、收藏、歌单、历史引用继续保留。
5. 重连只自动关联可靠唯一匹配；冲突由用户选择，未找到不删除引用。

## 4. 事务边界

- **扫描批次：**upsert sources/files/tracks/artists/genres/track_genres 与 scan_jobs；单个坏文件只记错误，不回滚整批。
- **分类：**只提交用户实际改动的 genre_overrides，未触碰分类保持原值；保存后同步计数和详情成员。
- **歌单：**改名、添加/移除、排序同事务提交；失败恢复数据库原顺序。
- **播放快照：**异步独立写入，不阻塞音频线程；只接受最新 queueVersion。
- **恢复：**先校验并生成当前安全备份，再单事务整包替换；失败回滚到替换前。

## 5. 查询与性能

- tracks(fileId)、tracks(artistId)、track_genres(trackId/genreId)、playlist_items(playlistId, position)、play_history(trackId, playedAt) 建索引。
- 曲库分页与虚拟列表使用同一稳定排序；搜索/筛选变更重置分页，返回恢复查询与滚动。
- 大库先以索引和分页实测；需要 FTS 时另建可重建搜索索引，tracks 仍是权威数据。
- 封面缓存与缩略图不进入主数据或备份，只保存可重建引用。

## 6. 迁移与生成

- schemaVersion 只在有迁移计划时递增；每次结构变化先保留上一版 schema 快照。
- 使用 `drift_dev make-migrations` 生成逐步迁移并运行迁移测试；禁止无迁移直接改版本号或手改生成文件。
- 构建执行 `dart run build_runner build`；生成失败即阻断，不手写 `*.g.dart` 绕过。
- 覆盖升级至少验证收藏、重复/失联歌单项、手动分类、最近和设置；原文件不得改变。

## 7. 备份与恢复

- 备份包含 favorites、playlists/items、手动分类、play_history 与 settings 及格式版本；不包含播放队列/播放快照，避免跨曲库恢复产生悬空引用。
- 不包含原音频、数据库缓存、封面缩略图、系统授权或绝对路径可移植性承诺。
- 恢复前展示备份/现有数量、时间范围、替换数据和待授权来源；当前数据安全备份成功前不得替换。
- 成功后刷新所有 Repository/Provider；失败保留原数据和损坏备份供诊断，不伪装部分成功。