-- Drift schema v10（schemaVersion = 10）的关系示意，不是直接执行的建表脚本。
-- 正式表结构、schemaVersion 与迁移以 Drift 声明和 drift_dev 生成结果为准。
-- v1.13 已移除分类/流派：genres、track_genres、track_genre_tags、
-- genre_overrides、genre_aliases 五表在 from9To10 删除，不再出现于现行结构。
CREATE TABLE sources(id TEXT PRIMARY KEY, type TEXT NOT NULL, uri TEXT NOT NULL, display_name TEXT NOT NULL, granted_at INTEGER, last_seen_at INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'online');
CREATE TABLE audio_files(id TEXT PRIMARY KEY, source_id TEXT NOT NULL REFERENCES sources(id), external_id TEXT NOT NULL, uri TEXT NOT NULL, relative_path TEXT NOT NULL, size_bytes INTEGER, mtime_ms INTEGER, content_hash TEXT, identity_key TEXT NOT NULL, availability TEXT NOT NULL DEFAULT 'available', track_id TEXT REFERENCES tracks(id), UNIQUE(source_id, external_id));
-- identity_key 为内容哈希弱提示，v10 起不唯一：同内容双副本为两条 track。
CREATE TABLE tracks(id TEXT PRIMARY KEY, identity_key TEXT NOT NULL, primary_file_id TEXT NOT NULL REFERENCES audio_files(id), title TEXT NOT NULL, artist_id TEXT REFERENCES artists(id), album_name TEXT, duration_ms INTEGER, mime_type TEXT, container TEXT, codec TEXT, title_source TEXT NOT NULL DEFAULT 'embedded', artist_source TEXT NOT NULL DEFAULT 'embedded', artwork_ref TEXT, album_source TEXT NOT NULL DEFAULT 'embedded', lyrics_text TEXT, lyrics_source TEXT, lyrics_file_name TEXT, scanned_title TEXT, scanned_artist_name TEXT, scanned_album_name TEXT);
CREATE TABLE artists(id TEXT PRIMARY KEY, name TEXT NOT NULL, normalized_name TEXT NOT NULL, artwork_ref TEXT);
CREATE TABLE favorites(track_id TEXT PRIMARY KEY REFERENCES tracks(id), added_at INTEGER NOT NULL);
CREATE TABLE playlists(id TEXT PRIMARY KEY, name TEXT NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL);
CREATE TABLE playlist_items(item_id TEXT PRIMARY KEY, playlist_id TEXT NOT NULL REFERENCES playlists(id), track_id TEXT NOT NULL REFERENCES tracks(id), position INTEGER NOT NULL);
CREATE TABLE play_history(id INTEGER PRIMARY KEY AUTOINCREMENT, track_id TEXT NOT NULL REFERENCES tracks(id), played_at INTEGER NOT NULL, listened_ms INTEGER NOT NULL DEFAULT 0);
CREATE TABLE playback_snapshot(id INTEGER PRIMARY KEY, current_track_id TEXT REFERENCES tracks(id), position_ms INTEGER NOT NULL DEFAULT 0, queue_json TEXT NOT NULL, mode TEXT NOT NULL DEFAULT 'sequence', queue_version INTEGER NOT NULL DEFAULT 0, updated_at INTEGER NOT NULL);
CREATE TABLE settings_entries(key TEXT PRIMARY KEY, value TEXT NOT NULL, schema_version INTEGER NOT NULL DEFAULT 1);
CREATE TABLE scan_jobs(id TEXT PRIMARY KEY, source_id TEXT REFERENCES sources(id), status TEXT NOT NULL, processed_count INTEGER NOT NULL DEFAULT 0, total_count INTEGER, error_summary TEXT, started_at INTEGER NOT NULL, finished_at INTEGER);

-- 索引（与 app_database.dart 的 _create*Indexes 一致）
CREATE INDEX idx_audio_files_identity ON audio_files(identity_key);
CREATE INDEX idx_audio_files_track ON audio_files(track_id);
CREATE INDEX idx_tracks_primary_file ON tracks(primary_file_id);
CREATE INDEX idx_tracks_artist ON tracks(artist_id);
CREATE INDEX idx_tracks_identity ON tracks(identity_key);
CREATE INDEX idx_playlist_items_position ON playlist_items(playlist_id, position);
CREATE INDEX idx_play_history_track ON play_history(track_id, played_at);
CREATE INDEX idx_play_history_time ON play_history(played_at DESC, id DESC);
