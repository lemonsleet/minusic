// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get rippleSettings => 'Ripple settings';

  @override
  String get rippleReset => 'Reset';

  @override
  String get rippleEdge => 'Edge range';

  @override
  String get rippleRefraction => 'Refraction';

  @override
  String get rippleSpeed => 'Wave speed';

  @override
  String get rippleRhythm => 'Beat response';

  @override
  String get rippleGlow => 'Glow';

  @override
  String get rippleDensity => 'Spark density';

  @override
  String get rippleBrightness => 'Spark light';

  @override
  String get rippleStreak => 'Gold streaks';

  @override
  String get rippleIdle => 'Idle speed';

  @override
  String get rippleScale => 'Ring size';

  @override
  String get rippleError => 'Could not access settings. Try again.';

  @override
  String get appName => 'minusic';

  @override
  String get appReady => 'App shell is ready';

  @override
  String get permissionTitle => 'Offline music, ready anytime';

  @override
  String get permissionExplanation =>
      'With permission, minusic scans all shared audio on this device. You can also skip it and pick files or folders manually. Your library is never uploaded.';

  @override
  String get allowAudio => 'Allow audio access';

  @override
  String get openSystemSettings => 'Open system settings';

  @override
  String get later => 'Later';

  @override
  String get permissionDeferred =>
      'System permission skipped for now. You can still add audio manually.';

  @override
  String get manualPickFiles => 'Pick files manually';

  @override
  String get manualPickDirectory => 'Pick a folder';

  @override
  String get allMusic => 'All music';

  @override
  String get addAction => 'Add';

  @override
  String get searchTracksHint => 'Search songs';

  @override
  String get selectAction => 'Select';

  @override
  String get transitionDurationLabel => 'Transition duration';

  @override
  String get allSongs => 'All songs';

  @override
  String scanProgress(int processed) {
    return '$processed songs processed';
  }

  @override
  String scanProgressWithTotal(int processed, int total) {
    return '$processed / $total songs processed';
  }

  @override
  String get cancelScan => 'Cancel scan';

  @override
  String partialFailureSummary(int count) {
    return '$count files not imported';
  }

  @override
  String get viewDetails => 'View details';

  @override
  String get failureDetailsTitle => 'Import failures';

  @override
  String get close => 'Close';

  @override
  String get scanFailed => 'Scan didn\'t finish. Try again or pick files manually.';

  @override
  String get libraryReadFailed =>
      'Your library can\'t be read right now. Reopen the app and try again.';

  @override
  String get emptyLibrary => 'No songs found yet';

  @override
  String get rescan => 'Scan again';

  @override
  String get retryFailures => 'Retry';

  @override
  String get nowPlaying => 'Now playing';

  @override
  String get navMusic => 'Music';

  @override
  String get navMine => 'Mine';

  @override
  String get navHome => 'Home';

  @override
  String get previousTrack => 'Previous track';

  @override
  String get nextTrack => 'Next track';

  @override
  String openPlayerFor(String title) {
    return 'Now playing, $title. Tap to open Now Playing';
  }

  @override
  String openPlayerForState(String title, String state) {
    return 'Now playing, $title, $state. Tap to open Now Playing';
  }

  @override
  String get pausedState => 'Paused';

  @override
  String get openPlayerEmpty => 'No song selected. Tap to open Now Playing';

  @override
  String get playAllMusic => 'Play all music';

  @override
  String playTrack(String title) {
    return 'Play $title';
  }

  @override
  String pauseTrack(String title) {
    return 'Pause $title';
  }

  @override
  String loadingTrack(String title) {
    return 'Loading $title';
  }

  @override
  String unavailableTrack(String title) {
    return '$title can\'t be played right now';
  }

  @override
  String get modeSequence => 'Play in order';

  @override
  String get modeShuffle => 'Shuffle';

  @override
  String get modeList => 'Repeat all';

  @override
  String get modeOne => 'Repeat one';

  @override
  String playbackMode(String label) {
    return 'Playback mode: $label. Tap to change';
  }

  @override
  String favoriteTrack(String title) {
    return 'Favorite $title';
  }

  @override
  String unfavoriteTrack(String title) {
    return 'Remove $title from favorites';
  }

  @override
  String favoriteStateOn(String title) {
    return '$title is favorited. Tap to remove';
  }

  @override
  String favoriteStateOff(String title) {
    return '$title is not favorited. Tap to favorite';
  }

  @override
  String get moreTrackActions => 'More song actions';

  @override
  String get trackInfo => 'Song info';

  @override
  String get addToPlaylist => 'Add to playlist';

  @override
  String get newPlaylist => 'New playlist';

  @override
  String get playlistName => 'Playlist name';

  @override
  String get create => 'Create';

  @override
  String addedToPlaylist(String name) {
    return 'Added to playlist “$name”';
  }

  @override
  String get noPlaylists => 'No playlists yet. Create one first';

  @override
  String get playlistLoadFailed => 'Playlists can\'t be read right now';

  @override
  String get trackInfoUnavailable => 'Song info isn\'t available right now';

  @override
  String favorited(String title) {
    return 'Favorited “$title”';
  }

  @override
  String unfavorited(String title) {
    return 'Removed “$title” from favorites';
  }

  @override
  String get undo => 'Undo';

  @override
  String get undone => 'Undid the last action';

  @override
  String get retry => 'Retry';

  @override
  String get loadMore => 'Load more';

  @override
  String get playbackFailed => 'This audio can\'t be played right now';

  @override
  String get playbackFailedRestoredPaused =>
      'Couldn\'t start playback; restored the previous track, paused';

  @override
  String get manualTrackUnplayablePaused => 'This song can\'t be played; playback paused';

  @override
  String get playbackPreparing => 'Preparing the player, then playing your song';

  @override
  String get deviceLost => 'Output device disconnected. Playback paused';

  @override
  String get resume => 'Resume';

  @override
  String get notificationDenied =>
      'Notifications are off, so background media controls may not work';

  @override
  String progressLabel(String position, String duration) {
    return 'Playback progress, $position of $duration';
  }

  @override
  String get unknownDuration => '--:--';

  @override
  String get unknownArtist => 'Unknown artist';

  @override
  String get album => 'Album';

  @override
  String get duration => 'Duration';

  @override
  String get format => 'Format';

  @override
  String get availability => 'Availability';

  @override
  String get artistsTitle => 'Artists';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchHint => 'Songs, artists, playlists or albums';

  @override
  String get searchInitial => 'Type to start searching';

  @override
  String get searchNoResults => 'No matches found. Try a shorter keyword.';

  @override
  String get searchGroupTracks => 'Songs';

  @override
  String get searchGroupArtists => 'Artists';

  @override
  String get sortByTitle => 'By title';

  @override
  String get sortByArtist => 'By artist';

  @override
  String get sortByDuration => 'By duration';

  @override
  String get sortByRecentlyAdded => 'By recently added';

  @override
  String get sortPanelTitle => 'Sort by';

  @override
  String trackCount(int count) {
    return '$count songs';
  }

  @override
  String get noFilterResults => 'No songs match these filters. You can clear them.';

  @override
  String get mineFavorites => 'Favorites';

  @override
  String get mineRecent => 'Recently played';

  @override
  String get minePlaylists => 'Playlists';

  @override
  String get mineSubtitle => 'Keep what you love here';

  @override
  String mineRecentToday(int count) {
    return '$count today';
  }

  @override
  String mineArtistCount(int count) {
    return '$count artists';
  }

  @override
  String minePlaylistSummary(int count, int tracks) {
    return '$count playlists · $tracks songs';
  }

  @override
  String mineLatestFavorite(Object title) {
    return 'Latest favorite: $title';
  }

  @override
  String mineAlbumCount(int count) {
    return '$count albums';
  }

  @override
  String distinctTrackCount(int count) {
    return '$count unique songs';
  }

  @override
  String get albumsTitle => 'Albums';

  @override
  String albumsNote(int count) {
    return '$count albums · Sorted by name, unknown album last';
  }

  @override
  String get unknownAlbum => 'Unknown album';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesEmpty => 'No favorite songs yet. Tap Favorite in a song\'s menu.';

  @override
  String get recentTitle => 'Recently played';

  @override
  String get recentEmpty => 'No playback history yet. Play a song and it will show up here.';

  @override
  String get recentGroupToday => 'Today';

  @override
  String get recentGroupYesterday => 'Yesterday';

  @override
  String get recentGroupEarlier => 'Earlier';

  @override
  String get clearHistory => 'Clear recently played';

  @override
  String get clearHistoryConfirm =>
      'Clear your playback history? Favorites, playlists and original files won\'t be affected.';

  @override
  String get historyCleared => 'Playback history cleared';

  @override
  String get playlistsTitle => 'Playlists';

  @override
  String get playlistsEmpty => 'No playlists yet. Create one to get organized.';

  @override
  String get playlistNew => 'New playlist';

  @override
  String get playlistDetailEmpty => 'This playlist has no songs yet.';

  @override
  String get playlistRename => 'Rename';

  @override
  String get playlistRenameTitle => 'Rename playlist';

  @override
  String get playlistDelete => 'Delete playlist';

  @override
  String get playlistMoveUp => 'Move up';

  @override
  String get playlistMoveDown => 'Move down';

  @override
  String playlistDeleteConfirm(String name) {
    return 'Delete playlist “$name”? Audio files won\'t be deleted.';
  }

  @override
  String playlistDeleted(String name) {
    return 'Deleted playlist “$name”';
  }

  @override
  String get playlistNameTaken => 'A playlist with this name already exists. Try another name.';

  @override
  String playlistLastUsed(String time) {
    return 'Last used $time';
  }

  @override
  String get playlistRemove => 'Remove from playlist';

  @override
  String get playlistRemoved => 'Removed from playlist';

  @override
  String get playlistPlayAll => 'Play all';

  @override
  String get playlistSortSaved => 'New order saved';

  @override
  String get playlistSortFailed => 'The order couldn\'t be saved. The original order was restored.';

  @override
  String get playNextTrack => 'Play next';

  @override
  String get addToQueue => 'Add to queue';

  @override
  String get queueNextDone => 'Set to play next';

  @override
  String get queueAppendDone => 'Added to queue';

  @override
  String multiSelectTitle(int count) {
    return '$count songs selected';
  }

  @override
  String get selectAll => 'Select all';

  @override
  String get exitMultiSelect => 'Exit selection';

  @override
  String get selectTrack => 'Select';

  @override
  String get batchAddToPlaylist => 'Add to playlist in bulk';

  @override
  String batchPartialResult(int done, int skipped) {
    return '$done succeeded, $skipped skipped';
  }

  @override
  String get sourcesTitle => 'Manage music';

  @override
  String get manageMusicNote => 'Import folders and filter by duration';

  @override
  String get importManualTitle => 'Manual import';

  @override
  String get importFolderSubtitle => 'Includes music in subfolders';

  @override
  String get folderImportedLabel => 'Selected folder';

  @override
  String get chooseFolder => 'Choose folder';

  @override
  String get importFilterGroup => 'Import filter';

  @override
  String get minDurationLabel => 'Minimum duration';

  @override
  String get durationNoFilter => 'No filter';

  @override
  String durationSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get durationFilterNote =>
      'Applies to auto scan, folder import, and individually added audio.';

  @override
  String get filterUnplayableLabel => 'Filter unplayable songs';

  @override
  String get filterUnplayableNote => 'Skip damaged audio or files with unreadable duration';

  @override
  String get sourcesAndScanGroup => 'Sources & scanning';

  @override
  String get mediaStoreConnected => 'MediaStore connected';

  @override
  String get mediaStoreUnavailable => 'MediaStore not connected';

  @override
  String indexedSummary(int count) {
    return '$count songs indexed';
  }

  @override
  String recentScanLabel(String time) {
    return 'Last scan: $time';
  }

  @override
  String get neverScanned => 'Never scanned';

  @override
  String get systemMediaLibrary => 'System media library';

  @override
  String get addAudioFilesAlone => 'Add audio files individually';

  @override
  String get pickAudioFilesHint => 'Choose music from this device';

  @override
  String get reconnect => 'Reconnect';

  @override
  String get failureDetails => 'Failure details';

  @override
  String get reconnectHint =>
      'Rescanning only updates file availability. Favorites and playlist references are kept.';

  @override
  String get noFailures => 'No import failures recorded';

  @override
  String importSummary(int importable, int filtered) {
    return '$importable importable · $filtered filtered';
  }

  @override
  String importSummaryUnknown(int importable, int filtered, int unknown) {
    return '$importable importable · $filtered filtered · $unknown unknown duration';
  }

  @override
  String get sourcesEmpty => 'No playable sources yet. Scan again or add files manually.';

  @override
  String get sourcesRefresh => 'Refresh';

  @override
  String get sourcesAddFiles => 'Add files';

  @override
  String get sourcesAddDirectory => 'Add folder';

  @override
  String get sourcesRemove => 'Remove source';

  @override
  String sourcesRemoveConfirm(String name) {
    return 'Remove “$name”? Only the source record is removed. Files on disk, favorites and playlists are kept.';
  }

  @override
  String get sourcesRemoved => 'Source removed. Its songs are kept as unplayable';

  @override
  String get sourcesStatusOnline => 'Online';

  @override
  String get sourcesStatusOffline => 'Offline';

  @override
  String get sourcesStatusRevoked => 'Permission revoked';

  @override
  String get sourcesStatusRemoved => 'Removed';

  @override
  String get sourcesStatusPartial => 'Some files unavailable';

  @override
  String sourcesFailures(int count) {
    return '$count files couldn\'t be imported';
  }

  @override
  String get trackSourceLabel => 'Source';

  @override
  String get trackPathLabel => 'Path';

  @override
  String get trackViewSources => 'View sources and reconnect';

  @override
  String get trackFormatUnknown => 'Unknown';

  @override
  String get availabilityOffline => 'Source offline';

  @override
  String get availabilityRevoked => 'Permission revoked';

  @override
  String get availabilityAvailable => 'Playable';

  @override
  String get availabilityPending => 'Checking';

  @override
  String get availabilityRemoved => 'Source removed';

  @override
  String get confirm => 'OK';

  @override
  String get cancel => 'Cancel';

  @override
  String get undoAvailable => 'Undo the last action';

  @override
  String collectionCount(int count) {
    return '$count';
  }

  @override
  String get queueUndoUnavailable => 'The queue has changed, so this can\'t be undone';

  @override
  String get playlistNameEmpty => 'Playlist name can\'t be empty';

  @override
  String get favoriteFailed => 'Favorite wasn\'t saved. Try again';

  @override
  String get queueEditFailed => 'Queue wasn\'t updated. Try again';

  @override
  String batchResult(int changed, int unchanged, int failed) {
    return '$changed changed, $unchanged unchanged, $failed failed';
  }

  @override
  String get save => 'Save';

  @override
  String get playlistSearchHint => 'Search playlists';

  @override
  String get playlistAlreadyContains =>
      'This song is already in the playlist. You can add it again';

  @override
  String addedToPlaylistCount(Object count, Object name) {
    return 'Added to “$name”, $count songs total';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsPersonalizationGroup => 'Personalization & language';

  @override
  String get settingsDataGroup => 'Data & backup';

  @override
  String get settingsAboutGroup => 'About';

  @override
  String get settingsPlaybackGroup => 'Playback';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String languageCurrent(Object name) {
    return 'Current: $name';
  }

  @override
  String get crossfadeTitle => 'Song fade in/out';

  @override
  String get crossfadeNote => 'Fade in on play, fade out on pause';

  @override
  String crossfadeSeconds(Object seconds) {
    return '$seconds s';
  }

  @override
  String get crossfadeDecrease => 'Decrease fade duration';

  @override
  String get crossfadeIncrease => 'Increase fade duration';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceNote => 'Light theme, follows system display settings';

  @override
  String get backupRestoreTitle => 'Local backup & restore';

  @override
  String get playlistItemsLabel => 'Playlist items';

  @override
  String get backupRestoreNote => 'Favorites, playlists, recent and settings';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutNote => 'Version, licenses and privacy';

  @override
  String get thirdPartyLicenses => 'Third-party licenses';

  @override
  String get privacyNote =>
      'All data stays on this device. Your library is never uploaded and original audio is never modified.';

  @override
  String get backupTitle => 'Local backup';

  @override
  String get backupExport => 'Export backup';

  @override
  String get backupExporting => 'Exporting…';

  @override
  String get backupExported => 'Backup exported';

  @override
  String get backupCancelled => 'Cancelled';

  @override
  String get backupFailed => 'Backup failed. Try again';

  @override
  String get backupIncludes =>
      'Includes favorites, playlists, history and settings. Excludes audio, cache and the playback queue.';

  @override
  String get restoreTitle => 'Restore backup';

  @override
  String get restorePick => 'Pick a backup file';

  @override
  String get restorePreviewTitle => 'Restore preview';

  @override
  String get restoreConfirm => 'Back up current data and continue';

  @override
  String get restoreWorking => 'Restoring…';

  @override
  String get restoreSummaryTitle => 'Overwrite current data with this backup?';

  @override
  String get restoreSummaryTime => 'Backup time';

  @override
  String restoreSummaryCount(String label, int current, int backup) {
    return '$label: $current → $backup';
  }

  @override
  String get restoreSummaryHistorySettings => 'Recent plays and settings will also be replaced';

  @override
  String get restoreSummarySafetyNote =>
      'A safety backup is exported before overwriting; replacement never starts if it fails.';

  @override
  String get restoreSummaryCancel => 'Keep current data';

  @override
  String get restoreSummaryConfirm => 'Back up and restore';

  @override
  String get restoreRollbackTitle => 'Restore not completed; rolled back';

  @override
  String restoreRollbackBody(int playlists, int favorites) {
    return 'Writing the new data failed. Your previous $playlists playlists and $favorites favorites were restored; nothing was lost.';
  }

  @override
  String get restoreRollbackNote =>
      'The safety backup of your current data is preserved. Check the reason and retry or export diagnostics.';

  @override
  String get restoreGotIt => 'Got it';

  @override
  String get restoreSuccess => 'Restored. Your previous data was safely backed up';

  @override
  String get restoreFailed => 'Restore failed. Current data is unchanged';

  @override
  String get restoreUnresolved =>
      'The backup references songs not in your current library. Scan or reconnect sources first.';

  @override
  String get restorePendingSources => 'Some sources need permission again';

  @override
  String get restoreHistoryRange => 'History time range';

  @override
  String get restoreCounts =>
      'Will replace: favorites, playlists, history, settings, manual edits and lyrics';

  @override
  String restoreBackupCount(int backup, int current) {
    return 'Backup $backup / Current $current';
  }

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get backupPickerActive => 'A file picker is already open. Finish or close it first';

  @override
  String get backupTooLarge => 'Backup file is too large to process';

  @override
  String get backupIoError =>
      'Backup read/write failed. Check storage space and source permissions';

  @override
  String get backupInvalid => 'Backup file format is invalid or the version isn\'t supported';

  @override
  String get backupSafetyFailed => 'Safety backup of current data failed. Nothing was changed';

  @override
  String restoreSafetyNote(String uri) {
    return 'Previous data backed up to $uri';
  }

  @override
  String get restoreConcurrent =>
      'Current data changed during restore, so replacement was cancelled to protect new data';

  @override
  String get backupSafetyCancelled => 'Safety backup cancelled. No data was changed';

  @override
  String get backupPickerStartFailed =>
      'Couldn\'t open the system file picker. Check your file manager';

  @override
  String get currentDataUnchanged => 'Current data is unchanged';

  @override
  String get themeModeTitle => 'Theme mode';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get materialTitle => 'Material';

  @override
  String get materialDefault => 'Default';

  @override
  String get materialDefaultNote => 'Flat and simple';

  @override
  String get materialNeumorphic => 'Neumorphic';

  @override
  String get materialNeumorphicNote => 'Soft and raised';

  @override
  String get materialGlass => 'Glass';

  @override
  String get materialGlassNote => 'Translucent frosted glass';

  @override
  String get accentTitle => 'Palette';

  @override
  String get accentCeladon => 'Celadon';

  @override
  String get accentForest => 'Forest';

  @override
  String get accentAmber => 'Amber';

  @override
  String get accentCrimson => 'Crimson';

  @override
  String get accentViolet => 'Violet';

  @override
  String get accentWallpaper => 'Follow wallpaper';

  @override
  String get accentWallpaperNote => 'Generate a theme color from your wallpaper';

  @override
  String accentCurrent(String hex, String name) {
    return 'Current accent: $name $hex';
  }

  @override
  String get accentWallpaperFallback => 'Could not read wallpaper color; using Qingyu';

  @override
  String get aboutLicensesTitle => 'About & open-source licenses';

  @override
  String get mineLoadingSubtitle => 'Organizing favorites and library…';

  @override
  String get albumSearchHint => 'Search songs on this album';

  @override
  String get clearSelection => 'Clear';

  @override
  String get exitSelection => 'Exit';

  @override
  String get batchAddQueue => 'Add to queue';

  @override
  String addedToQueueFeedback(int count) {
    return 'Added $count songs to the playback queue';
  }

  @override
  String get settingsSaveFailed => 'Could not save setting. Please try again.';

  @override
  String get editTrack => 'Edit song';

  @override
  String get basicInfoSection => 'Basic information';

  @override
  String get trackTitleLabel => 'Song title';

  @override
  String get trackTitleRequired => 'Enter a song title';

  @override
  String get trackArtistLabel => 'Artist';

  @override
  String get restoreTagArtist => 'Restore tag artist';

  @override
  String get trackAlbumLabel => 'Album';

  @override
  String get trackEditNote =>
      'Changes are saved only in this app\'s library, survive rescans, and never rewrite the original audio file.';

  @override
  String get lyricsSection => 'Lyrics';

  @override
  String get lyricsInputLabel => 'Lyrics text';

  @override
  String get lyricsInputHint =>
      'Paste plain text or LRC timestamps, or import a local lyrics file.';

  @override
  String get pickLyricsFile => 'Choose lyrics file';

  @override
  String get clearLyrics => 'Clear';

  @override
  String lyricsTextStats(int lines, int chars) {
    return '$lines lines · $chars chars';
  }

  @override
  String get lrcLyricsLabel => 'LRC timed lyrics';

  @override
  String get plainLyricsLabel => 'Plain text lyrics';

  @override
  String get lyricsSourceFile => 'Lyrics file';

  @override
  String get lyricsSourcePaste => 'Edited manually';

  @override
  String get lyricsEmptyPreview => 'No lyrics yet. Add lyrics to preview them here.';

  @override
  String get addLyrics => 'Add lyrics';

  @override
  String get lyricsImportFailed =>
      'Could not read that file. Choose a .lrc or .txt text file up to 2 MB.';

  @override
  String get musicInfoSection => 'Music information';

  @override
  String get fileAndSourceSection => 'File and source';

  @override
  String get sheetDragHandleLabel => 'Drag down or tap to close panel';

  @override
  String get processing => 'Working…';

  @override
  String get changeTrackCover => 'Change cover';

  @override
  String get coverReadFailed => 'Cannot read cover. Choose an image up to 32 MB.';

  @override
  String get trackEditSaveFailed => 'Could not save changes. Check your input and try again.';

  @override
  String get editShort => 'Edit';

  @override
  String get searchScopeAll => 'All';

  @override
  String get multiSelectChip => 'Select';

  @override
  String searchNoResultsFor(String query) {
    return 'No results for \"$query\"';
  }

  @override
  String get searchNoResultsHint => 'Try another spelling of the song title, artist or playlist.';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get backToLibrary => 'Back to music library';

  @override
  String artistsNote(int count) {
    return '$count artists · Sorted by name, unknown artists last';
  }

  @override
  String get libraryTitle => 'All Music';

  @override
  String get playlistCreateFirst => 'Create your first playlist';

  @override
  String get playlistEmptyHint =>
      'Collect songs you love into a playlist and play them in your own order.';

  @override
  String get playlistAddSongs => 'Add songs';

  @override
  String get playlistSearchSongsHint => 'Search songs in this playlist';

  @override
  String get playlistSearchNoResults => 'No matching songs in this playlist';

  @override
  String get playlistMoreActions => 'Playlist actions';

  @override
  String get languageChinese => '中文';

  @override
  String languageCurrentSystem(String name) {
    return 'Follow system (currently $name)';
  }

  @override
  String settingsPlaybackNote(String name) {
    return 'Transition · $name';
  }

  @override
  String settingsPlaybackNoteLyrics(String name) {
    return 'Transition · $name · Auto lyrics on';
  }

  @override
  String get accentZhuxian => 'Zhuxian';

  @override
  String get accentXinghua => 'Xinghua';

  @override
  String get accentHuangying => 'Huangying';

  @override
  String get accentLvyao => 'Lvyao';

  @override
  String get accentQingyu => 'Qingyu';

  @override
  String get accentCanglang => 'Canglang';

  @override
  String get accentZizhu => 'Zizhu';

  @override
  String get accentCustom => 'Custom';

  @override
  String get playbackTitle => 'Playback experience';

  @override
  String get playbackGeneralGroup => 'General';

  @override
  String get playbackTransitionGroup => 'Song transition';

  @override
  String get playbackSoundGroup => 'Sound';

  @override
  String get autoPlayTitle => 'Auto-play on launch';

  @override
  String get autoPlayNote => 'Restore the last song and keep playing';

  @override
  String get skipErrorsTitle => 'Skip unplayable songs';

  @override
  String get skipErrorsNote => 'Move to the next song when one cannot play';

  @override
  String get autoLyricsTitle => 'Fetch lyrics automatically';

  @override
  String get autoLyricsNote => 'Fetch and cache lyrics online when none are local';

  @override
  String get lyricsServiceUrl => 'Service address';

  @override
  String get lyricsToken => 'Token';

  @override
  String get lyricsTokenHint => 'Stored only on this device, never in backups';

  @override
  String get transitionRhythm => 'Beat blend';

  @override
  String get transitionNatural => 'Natural blend';

  @override
  String get transitionCrossfade => 'Crossfade';

  @override
  String get transitionGapless => 'Gapless';

  @override
  String get transitionOff => 'Off';

  @override
  String get transitionRhythmNote => 'Align beats and overlap';

  @override
  String get transitionNaturalNote => 'Analyze head/tail volume to find a natural join';

  @override
  String get transitionCrossfadeNote => 'Previous fades out, next fades in, fixed overlap';

  @override
  String get transitionGaplessNote => 'Remove gaps between songs';

  @override
  String get transitionOffNote => 'Play to the end, then cut to the next song';

  @override
  String get transitionSecondsLabel => 'Overlap';

  @override
  String get transitionMaxSecondsLabel => 'Max overlap';

  @override
  String get playFadeTitle => 'Play fade in/out';

  @override
  String get playFadeNote => 'Fade in on play, fade out on pause';

  @override
  String get vinylNoiseTitle => 'Vinyl noise';

  @override
  String get vinylNoiseNote => 'Vinyl crackle layered while playing';

  @override
  String get vinylNoiseWeak => 'Subtle';

  @override
  String get vinylNoiseMedium => 'Medium';

  @override
  String get vinylNoiseRich => 'Rich';

  @override
  String vinylNoiseValue(String level, int percent) {
    return '$level · $percent%';
  }

  @override
  String secondsValue(String seconds) {
    return '$seconds s';
  }

  @override
  String get playingFrom => 'Playing from';

  @override
  String get sourceMyLibrary => 'My library';

  @override
  String get sourceSearchResults => 'Search results';

  @override
  String get currentPlaylist => 'Current playlist';

  @override
  String currentPlaylistCount(int count) {
    return 'Current playlist · $count songs';
  }

  @override
  String removeFromQueue(String title) {
    return 'Remove $title from playlist';
  }

  @override
  String get back => 'Back';

  @override
  String get themeModeSystem => 'System';

  @override
  String get loadingLibrary => 'Loading library…';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get emptyLibraryPlayToast => 'No songs in library yet. Scan or import music first.';

  @override
  String get searchLibraryEntry => 'Songs, artists, playlists or albums';

  @override
  String removeTracksTitle(int count) {
    return 'Remove $count tracks from library?';
  }

  @override
  String get removeTracksAction => 'Remove from library';

  @override
  String get removeFilesOption => 'Also delete local audio files';

  @override
  String get removeFilesAction => 'Delete files too';

  @override
  String get removeTracksBody =>
      'Tracks will also leave favorites, playlists, history and the queue. Files stay on the device and may return on rescan.';

  @override
  String get removeFilesWarning =>
      'Tracks will leave the library, favorites, history, all playlists and the queue. Deleted files cannot be restored in the app.';

  @override
  String get removePlaylistFilesWarning =>
      'Playlist tracks will leave the library, other playlists, favorites, history and the queue. Deleted files cannot be restored in the app.';

  @override
  String get removeFilesUnsupported =>
      'Requires Android 11 or later and up to 2,000 system media library files.';

  @override
  String get removalFailed => 'Operation incomplete. Check the files and library.';

  @override
  String tracksRemoved(int count) {
    return 'Removed $count tracks from library';
  }

  @override
  String get batchDelete => 'Delete';

  @override
  String get databaseDowngradeTitle => 'Library database is from a newer version';

  @override
  String get customColor0 => 'Crimson';

  @override
  String get customColor1 => 'Scarlet';

  @override
  String get customColor2 => 'Berry';

  @override
  String get customColor3 => 'Begonia';

  @override
  String get customColor4 => 'Coral';

  @override
  String get customColor5 => 'Ochre';

  @override
  String get customColor6 => 'Chestnut';

  @override
  String get customColor7 => 'Terracotta';

  @override
  String get customColor8 => 'Amber';

  @override
  String get customColor9 => 'Russet';

  @override
  String get customColor10 => 'Autumn gold';

  @override
  String get customColor11 => 'Golden tea';

  @override
  String get customColor12 => 'Moss';

  @override
  String get customColor13 => 'Olive';

  @override
  String get customColor14 => 'Pine';

  @override
  String get customColor15 => 'Bamboo';

  @override
  String get customColor16 => 'Verdant';

  @override
  String get customColor17 => 'Emerald pine';

  @override
  String get customColor18 => 'Jade';

  @override
  String get customColor19 => 'Lake green';

  @override
  String get customColor20 => 'Aqua';

  @override
  String get customColor21 => 'Peacock';

  @override
  String get customColor22 => 'Deep sea';

  @override
  String get customColor23 => 'Azurite';

  @override
  String databaseDowngradeBody(int dbVersion, int appVersion) {
    return 'This library was created by a newer minusic (data version $dbVersion, supported by this app $appVersion). This version cannot open it safely.\n\nPlease reinstall the newer app to keep using it with your favorites, playlists and edits intact. Do not uninstall the app, as that deletes local library data.';
  }

  @override
  String get libraryEmptyTitle => 'Nothing here yet';

  @override
  String get libraryEmptyBody => 'Scan locally or pick a song to get started.';

  @override
  String get libraryScanCta => 'Scan local music';

  @override
  String get libraryLoadingHint =>
      'Loading; content will replace this without changing row height.';

  @override
  String get libraryErrorTitle => 'Some content is unavailable';

  @override
  String get libraryErrorBody => 'Loaded content is kept. View the cause and retry.';

  @override
  String get libraryRetryCta => 'View and retry';

  @override
  String get selectAllClear => 'Deselect all';

  @override
  String get doneAction => 'Done';

  @override
  String get multiSelectTracks => 'Select songs';

  @override
  String get musicFileSize => 'File size';

  @override
  String get trackUnplayable => 'Unplayable';

  @override
  String get customColor24 => 'Sky blue';

  @override
  String get customColor25 => 'Indigo';

  @override
  String get customColor26 => 'Deep indigo';

  @override
  String get customColor27 => 'Ultramarine';

  @override
  String get customColor28 => 'Blue violet';

  @override
  String get customColor29 => 'Wisteria';

  @override
  String get customColor30 => 'Violet';

  @override
  String get customColor31 => 'Mulberry';

  @override
  String get customColor32 => 'Plum';

  @override
  String get customColor33 => 'Mauve';

  @override
  String get customColor34 => 'Ink blue';

  @override
  String get customColor35 => 'Graphite';

  @override
  String get welcomeLocal => 'Rediscover your music';

  @override
  String get backupLocal => 'Keep a local copy';

  @override
  String get backupSafetyHint =>
      'Preview changes before restoring. The app backs up your current data before replacing it.';

  @override
  String get motionTitle => 'Motion';

  @override
  String get motionReduced => 'Reduced';

  @override
  String get motionStandard => 'Standard';

  @override
  String get motionLively => 'Lively';

  @override
  String get hapticLevelTitle => 'Haptic feedback';

  @override
  String get hapticSoft => 'Soft';

  @override
  String get hapticStandard => 'Standard';

  @override
  String get hapticCrisp => 'Crisp';

  @override
  String get pauseWhenMutedNote => 'Pause at zero media volume. Resume manually.';

  @override
  String get lockScreenPlayerNote =>
      'Show the current track and controls when locking with Minusic open.';

  @override
  String get pauseWhenMuted => 'Pause when muted';

  @override
  String get lockScreenPlayer => 'Show player on lock screen';

  @override
  String get failureUnsupportedFormat => 'Format not supported';

  @override
  String get failureIoTemporary => 'File temporarily unreadable';

  @override
  String get failureSourceOffline => 'File offline or permission revoked';

  @override
  String get failureDecodeFailed => 'This audio can\'t be played right now';

  @override
  String skippedUnplayableSingle(String title) {
    return 'Skipped “$title” (can\'t play)';
  }

  @override
  String skippedUnplayableMultiple(int count) {
    return 'Skipped $count unplayable songs';
  }

  @override
  String get queueAllUnplayable => 'No playable songs in this queue';

  @override
  String get loopOneFailedStopped => 'This song can\'t be played; repeat stopped';

  @override
  String get naturalTrackUnplayableStopped => 'Couldn\'t play this song; playback stopped';

  @override
  String get manualTrackUnplayableStopped => 'This song can\'t be played';

  @override
  String retryTrack(String title) {
    return 'Retry $title';
  }
}
