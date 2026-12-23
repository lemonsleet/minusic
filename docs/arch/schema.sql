-- Drift DATA v2 的关系示意，不是直接执行的建表脚本。
-- 正式表结构、schemaVersion 与迁移以 Drift 声明和 drift_dev 生成结果为准。
CREATE TABLE sources(id TEXT PRIMARY KEY, type TEXT NOT NULL, uri TEXT NOT NULL, display_name TEXT, granted_at INTEGER, last_seen_at INTEGER, status TEXT NOT NULL);
CREATE TABLE files(id TEXT PRIMARY KEY, source_id TEXT NOT NULL, external_id TEXT NOT NULL, uri TEXT NOT NULL, relative_path TEXT, size_bytes INTEGER, mtime_ms INTEGER, content_hash TEXT, identity_key TEXT NOT NULL, availability TEXT NOT NULL, UNIQUE(source_id, external_id));
CREATE TABLE tracks(id TEXT PRIMARY KEY, identity_key TEXT NOT NULL UNIQUE, primary_file_id TEXT NOT NULL, title TEXT NOT NULL, artist_id TEXT, album_name TEXT, duration_ms INTEGER, mime_type TEXT, container TEXT, codec TEXT, title_source TEXT, artist_source TEXT);
CREATE TABLE artists(id TEXT PRIMARY KEY, name TEXT NOT NULL, normalized_name TEXT NOT NULL, artwork_ref TEXT);
CREATE TABLE genres(id TEXT PRIMARY KEY, name TEXT NOT NULL, is_preset INTEGER NOT NULL, sort_order INTEGER NOT NULL);
CREATE TABLE genre_aliases(alias TEXT NOT NULL, genre_id TEXT NOT NULL, PRIMARY KEY(alias, genre_id));
CREATE TABLE track_genres(track_id TEXT NOT NULL, genre_id TEXT NOT NULL, origin TEXT NOT NULL, raw_tag_value TEXT, PRIMARY KEY(track_id, genre_id, origin));
CREATE TABLE genre_overrides(track_id TEXT NOT NULL, genre_id TEXT NOT NULL, created_at INTEGER NOT NULL, PRIMARY KEY(track_id, genre_id));
CREATE TABLE favorites(track_id TEXT PRIMARY KEY, added_at INTEGER NOT NULL);
CREATE TABLE playlists(id TEXT PRIMARY KEY, name TEXT NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL);
CREATE TABLE playlist_items(item_id TEXT PRIMARY KEY, playlist_id TEXT NOT NULL, track_id TEXT NOT NULL, position INTEGER NOT NULL);
CREATE TABLE play_history(id TEXT PRIMARY KEY, track_id TEXT NOT NULL, played_at INTEGER NOT NULL, listened_ms INTEGER NOT NULL);
CREATE TABLE playback_snapshot(id INTEGER PRIMARY KEY, current_track_id TEXT, position_ms INTEGER NOT NULL, queue_json TEXT NOT NULL, mode TEXT NOT NULL, queue_version INTEGER NOT NULL, updated_at INTEGER NOT NULL);
CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL, schema_version INTEGER NOT NULL);
CREATE TABLE scan_jobs(id TEXT PRIMARY KEY, source_id TEXT NOT NULL, status TEXT NOT NULL, processed_count INTEGER NOT NULL, total_count INTEGER, error_summary TEXT, started_at INTEGER NOT NULL, finished_at INTEGER);

-- 必要索引（名称仅示意）
CREATE INDEX idx_tracks_primary_file ON tracks(primary_file_id);
CREATE INDEX idx_tracks_artist ON tracks(artist_id);
CREATE INDEX idx_track_genres_track ON track_genres(track_id);
CREATE INDEX idx_track_genres_genre ON track_genres(genre_id);
CREATE INDEX idx_playlist_items_order ON playlist_items(playlist_id, position);
CREATE INDEX idx_history_track_time ON play_history(track_id, played_at);