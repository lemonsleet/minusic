// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'minusic';

  @override
  String get appReady => '工程骨架已就绪';

  @override
  String get permissionTitle => '离线音乐，随时可听';

  @override
  String get permissionExplanation => '授权后会扫描此设备上的全部共享音频。也可以不授权，手动选择文件或目录；不会上传曲库。';

  @override
  String get allowAudio => '允许访问音频';

  @override
  String get openSystemSettings => '打开系统设置';

  @override
  String get later => '稍后';

  @override
  String get permissionDeferred => '已暂时跳过系统授权，仍可手动添加音频。';

  @override
  String get manualPickFiles => '手动选择文件';

  @override
  String get manualPickDirectory => '选择目录';

  @override
  String get allSongs => '全部歌曲';

  @override
  String scanProgress(int processed) {
    return '已处理 $processed 首';
  }

  @override
  String scanProgressWithTotal(int processed, int total) {
    return '已处理 $processed / $total 首';
  }

  @override
  String get cancelScan => '取消扫描';

  @override
  String partialFailureSummary(int count) {
    return '$count 个文件未导入';
  }

  @override
  String get viewDetails => '查看详情';

  @override
  String get failureDetailsTitle => '导入失败详情';

  @override
  String get close => '关闭';

  @override
  String get scanFailed => '扫描未完成，请重试或改用手动选择。';

  @override
  String get libraryReadFailed => '曲库暂时无法读取，请重新打开应用后再试。';

  @override
  String get emptyLibrary => '还没有发现歌曲';

  @override
  String get rescan => '重新扫描';

  @override
  String get retryFailures => '重试';

  @override
  String get nowPlaying => '正在播放';

  @override
  String get navMusic => '音乐';

  @override
  String get navMine => '我的';

  @override
  String get navHome => '首页';

  @override
  String get previousTrack => '上一首';

  @override
  String get nextTrack => '下一首';

  @override
  String openPlayerFor(String title) {
    return '当前播放，$title，点按打开正在播放';
  }

  @override
  String openPlayerForState(String title, String state) {
    return '当前播放，$title，$state，点按打开正在播放';
  }

  @override
  String get pausedState => '已暂停';

  @override
  String get openPlayerEmpty => '尚未选择歌曲，点按打开正在播放';

  @override
  String get playAllMusic => '播放全部音乐';

  @override
  String playTrack(String title) {
    return '播放$title';
  }

  @override
  String pauseTrack(String title) {
    return '暂停$title';
  }

  @override
  String loadingTrack(String title) {
    return '正在加载$title';
  }

  @override
  String unavailableTrack(String title) {
    return '$title暂不可播放';
  }

  @override
  String get modeSequence => '顺序播放';

  @override
  String get modeShuffle => '随机播放';

  @override
  String get modeList => '列表循环';

  @override
  String get modeOne => '单曲循环';

  @override
  String playbackMode(String label) {
    return '播放模式：$label，点击切换';
  }

  @override
  String favoriteTrack(String title) {
    return '收藏$title';
  }

  @override
  String unfavoriteTrack(String title) {
    return '取消收藏$title';
  }

  @override
  String favoriteStateOn(String title) {
    return '已收藏$title，已收藏，点按取消';
  }

  @override
  String favoriteStateOff(String title) {
    return '未收藏$title，未收藏，点按收藏';
  }

  @override
  String get moreTrackActions => '更多歌曲操作';

  @override
  String get trackInfo => '歌曲信息';

  @override
  String get addToPlaylist => '加入歌单';

  @override
  String get newPlaylist => '新建歌单';

  @override
  String get playlistName => '歌单名称';

  @override
  String get create => '创建';

  @override
  String addedToPlaylist(String name) {
    return '已加入歌单《$name》';
  }

  @override
  String get noPlaylists => '还没有歌单，先新建一个';

  @override
  String get playlistLoadFailed => '歌单暂时无法读取';

  @override
  String get trackInfoUnavailable => '歌曲信息暂不可用';

  @override
  String favorited(String title) {
    return '已收藏《$title》';
  }

  @override
  String unfavorited(String title) {
    return '已取消收藏《$title》';
  }

  @override
  String get undo => '撤销';

  @override
  String get undone => '已撤销上一项操作';

  @override
  String get retry => '重试';

  @override
  String get loadMore => '加载更多';

  @override
  String get playbackFailed => '音频暂时无法播放';

  @override
  String get playbackPreparing => '正在准备播放器，随后播放所选歌曲';

  @override
  String get deviceLost => '输出设备已断开，播放已暂停';

  @override
  String get resume => '继续播放';

  @override
  String get notificationDenied => '通知权限未开启，后台媒体控制可能不可用';

  @override
  String progressLabel(String position, String duration) {
    return '播放进度，$position，共$duration';
  }

  @override
  String get unknownDuration => '--:--';

  @override
  String get unknownArtist => '未知歌手';

  @override
  String get unknownGenre => '未分类';

  @override
  String get album => '专辑';

  @override
  String get genres => '分类';

  @override
  String get duration => '时长';

  @override
  String get format => '格式';

  @override
  String get availability => '可用状态';

  @override
  String get artistsTitle => '歌手';

  @override
  String get genresTitle => '分类';

  @override
  String get searchTitle => '搜索';

  @override
  String get searchHint => '搜索歌曲、歌手或分类';

  @override
  String get searchInitial => '输入关键词开始搜索';

  @override
  String get searchNoResults => '没有找到匹配的内容，试试更短的关键词。';

  @override
  String get searchGroupTracks => '歌曲';

  @override
  String get searchGroupArtists => '歌手';

  @override
  String get searchGroupGenres => '分类';

  @override
  String get sortByTitle => '按标题';

  @override
  String get sortByArtist => '按歌手';

  @override
  String get sortByDuration => '按时长';

  @override
  String get sortByRecentlyAdded => '按最近添加';

  @override
  String get sortPanelTitle => '排序方式';

  @override
  String trackCount(int count) {
    return '$count 首';
  }

  @override
  String get filterChips => '歌手与分类筛选';

  @override
  String get clearFilters => '清除筛选';

  @override
  String get noFilterResults => '没有符合当前筛选的歌曲，可以清除筛选。';

  @override
  String get mineFavorites => '收藏';

  @override
  String get mineRecent => '最近播放';

  @override
  String get minePlaylists => '歌单';

  @override
  String get mineSubtitle => '把喜欢的留在这里';

  @override
  String mineRecentToday(int count) {
    return '今日 $count 首';
  }

  @override
  String mineCategoryCount(int count) {
    return '$count 类';
  }

  @override
  String mineArtistCount(int count) {
    return '$count 位';
  }

  @override
  String minePlaylistSummary(int count, int tracks) {
    return '$count 个 · $tracks 首';
  }

  @override
  String mineLatestFavorite(Object title) {
    return '最近收藏：$title';
  }

  @override
  String mineLatestPlaylist(Object name) {
    return '最近使用：$name';
  }

  @override
  String mineTagGenreCount(int count) {
    return '$count 种';
  }

  @override
  String mineAlbumCount(int count) {
    return '$count 张';
  }

  @override
  String get tagGenresTitle => '流派';

  @override
  String get tagGenresNote => '原始流派标签只读 · 多值标签在各流派分别计数';

  @override
  String get untaggedGenre => '未标注';

  @override
  String get untaggedGenreNote => '原始流派标签为空';

  @override
  String distinctTrackCount(int count) {
    return '$count 首去重歌曲';
  }

  @override
  String get albumsTitle => '专辑';

  @override
  String albumsNote(int count) {
    return '共 $count 张专辑 · 按名称排列，未知专辑置后';
  }

  @override
  String get unknownAlbum => '未知专辑';

  @override
  String get favoritesTitle => '收藏';

  @override
  String get favoritesEmpty => '还没有收藏的歌曲。在歌曲菜单里点收藏。';

  @override
  String get recentTitle => '最近播放';

  @override
  String get recentEmpty => '还没有播放记录。播放一首歌后会出现在这里。';

  @override
  String get recentGroupToday => '今天';

  @override
  String get recentGroupYesterday => '昨天';

  @override
  String get recentGroupEarlier => '更早';

  @override
  String get clearHistory => '清空最近播放';

  @override
  String get clearHistoryConfirm => '清空最近播放记录？收藏、歌单和原始文件都不会受影响。';

  @override
  String get historyCleared => '已清空最近播放记录';

  @override
  String get playlistsTitle => '歌单';

  @override
  String get playlistsEmpty => '还没有歌单。新建一个开始整理。';

  @override
  String get playlistNew => '新建歌单';

  @override
  String get playlistDetailEmpty => '这个歌单还没有歌曲。';

  @override
  String get playlistRename => '重命名';

  @override
  String get playlistRenameTitle => '重命名歌单';

  @override
  String get playlistDelete => '删除歌单';

  @override
  String get playlistMoveUp => '上移';

  @override
  String get playlistMoveDown => '下移';

  @override
  String playlistDeleteConfirm(String name) {
    return '删除歌单《$name》？音频文件不会被删除。';
  }

  @override
  String playlistDeleted(String name) {
    return '已删除歌单《$name》';
  }

  @override
  String get playlistNameTaken => '已有同名歌单，请换一个名称。';

  @override
  String playlistLastUsed(String time) {
    return '最近使用 $time';
  }

  @override
  String get playlistRemove => '移出歌单';

  @override
  String get playlistRemoved => '已移出歌单';

  @override
  String get playlistPlayAll => '播放全部';

  @override
  String get playlistSortSaved => '已保存新的顺序';

  @override
  String get playlistSortFailed => '顺序未能保存，已恢复原来的排列。';

  @override
  String get playNextTrack => '下一首播放';

  @override
  String get addToQueue => '添加到队列';

  @override
  String get queueNextDone => '已设为下一首播放';

  @override
  String get queueAppendDone => '已添加到队列';

  @override
  String get editGenres => '编辑分类';

  @override
  String get genresPanelTitle => '手动分类';

  @override
  String get genresRawLabel => '原始标签';

  @override
  String get genresUnclassifiedNote => '选择「未分类」表示不归入任何预置分类；清空所有覆盖会恢复自动归类。';

  @override
  String get genresAutoNote => '当前分类来自原始标签';

  @override
  String get genresManualNote => '当前分类为你手动设置';

  @override
  String get genresSaved => '已更新分类';

  @override
  String multiSelectTitle(int count) {
    return '已选择 $count 首';
  }

  @override
  String get selectAll => '全选';

  @override
  String get exitMultiSelect => '退出多选';

  @override
  String get selectTrack => '选择';

  @override
  String get batchApplyGenres => '批量设置分类';

  @override
  String get batchAddToPlaylist => '批量加入歌单';

  @override
  String batchPartialResult(int done, int skipped) {
    return '成功 $done 项，跳过 $skipped 项';
  }

  @override
  String get sourcesTitle => '音乐来源';

  @override
  String get sourcesEmpty => '还没有可播放的来源。可以重新扫描或手动添加文件。';

  @override
  String get sourcesRefresh => '刷新';

  @override
  String get sourcesAddFiles => '添加文件';

  @override
  String get sourcesAddDirectory => '添加目录';

  @override
  String get sourcesRemove => '移除来源';

  @override
  String sourcesRemoveConfirm(String name) {
    return '移除《$name》？只移除来源记录，磁盘文件和你的收藏、歌单都会保留。';
  }

  @override
  String get sourcesRemoved => '已移除来源，相关歌曲保留为不可播放';

  @override
  String get sourcesStatusOnline => '在线';

  @override
  String get sourcesStatusOffline => '已离线';

  @override
  String get sourcesStatusRevoked => '授权已撤销';

  @override
  String get sourcesStatusRemoved => '已移除';

  @override
  String get sourcesStatusPartial => '部分文件不可用';

  @override
  String sourcesFailures(int count) {
    return '$count 个文件未能导入';
  }

  @override
  String get trackSourceLabel => '来源';

  @override
  String get trackPathLabel => '路径';

  @override
  String get trackRawGenresLabel => '原始流派';

  @override
  String get trackManualGenresLabel => '手动分类';

  @override
  String get trackViewSources => '查看来源与重连';

  @override
  String get trackFormatUnknown => '未知';

  @override
  String get availabilityOffline => '来源已离线';

  @override
  String get availabilityRevoked => '授权已撤销';

  @override
  String get availabilityAvailable => '可播放';

  @override
  String get availabilityPending => '正在核对';

  @override
  String get availabilityRemoved => '来源已移除';

  @override
  String get confirm => '确定';

  @override
  String get cancel => '取消';

  @override
  String get undoAvailable => '撤销上一步操作';

  @override
  String collectionCount(int count) {
    return '$count 个';
  }

  @override
  String get queueUndoUnavailable => '队列已变化，无法撤销这一步';

  @override
  String get playlistNameEmpty => '新歌单名不能为空';

  @override
  String get favoriteFailed => '收藏没有保存，请重试';

  @override
  String get queueEditFailed => '队列没有更新，请重试';

  @override
  String get genresSaveFailed => '分类没有保存，请重试';

  @override
  String get batchLoadFailed => '分类信息加载失败，请重试';

  @override
  String batchResult(int changed, int unchanged, int failed) {
    return '成功 $changed 项，未变 $unchanged 项，失败 $failed 项';
  }

  @override
  String get save => '保存';

  @override
  String get playlistSearchHint => '搜索歌单';

  @override
  String get playlistAlreadyContains => '歌单里已有这首歌，可再次添加';

  @override
  String addedToPlaylistCount(Object count, Object name) {
    return '已加入《$name》，共 $count 首';
  }

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsPersonalizationGroup => '个性化与语言';

  @override
  String get settingsDataGroup => '数据与备份';

  @override
  String get settingsAboutGroup => '关于';

  @override
  String get settingsPlaybackGroup => '播放体验';

  @override
  String get languageTitle => '多语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String languageCurrent(Object name) {
    return '当前：$name';
  }

  @override
  String get crossfadeTitle => '歌曲淡入淡出';

  @override
  String get crossfadeNote => '起播时淡入、暂停时淡出';

  @override
  String crossfadeSeconds(Object seconds) {
    return '$seconds 秒';
  }

  @override
  String get crossfadeDecrease => '减少淡入淡出时长';

  @override
  String get crossfadeIncrease => '增加淡入淡出时长';

  @override
  String get appearanceTitle => '外观';

  @override
  String get appearanceNote => '浅色主题，跟随系统显示设置';

  @override
  String get backupRestoreTitle => '本地备份与恢复';

  @override
  String get playlistItemsLabel => '歌单条目';

  @override
  String get backupRestoreNote => '导出或恢复收藏、歌单、分类、最近播放和设置';

  @override
  String get aboutTitle => '关于';

  @override
  String get aboutNote => '版本、许可与隐私';

  @override
  String get thirdPartyLicenses => '第三方许可';

  @override
  String get privacyNote => '全部数据保存在本机，不上传曲库，不修改原始音频。';

  @override
  String get backupTitle => '本地备份';

  @override
  String get backupExport => '导出备份';

  @override
  String get backupExporting => '正在导出…';

  @override
  String get backupExported => '已导出备份';

  @override
  String get backupCancelled => '已取消';

  @override
  String get backupFailed => '备份失败，请重试';

  @override
  String get backupIncludes => '包含收藏、歌单、手动分类、最近播放和设置；不含音频、缓存或播放队列。';

  @override
  String get restoreTitle => '恢复备份';

  @override
  String get restorePick => '选择备份文件';

  @override
  String get restorePreviewTitle => '恢复预览';

  @override
  String get restoreConfirm => '先备份当前数据并继续';

  @override
  String get restoreWorking => '正在恢复…';

  @override
  String get restoreSuccess => '已恢复，原数据已安全备份';

  @override
  String get restoreFailed => '恢复失败，当前数据未改动';

  @override
  String get restoreUnresolved => '备份引用了当前曲库没有的歌曲，请先扫描或重新连接来源。';

  @override
  String get restorePendingSources => '部分来源需要重新授权';

  @override
  String get restoreHistoryRange => '最近播放时间范围';

  @override
  String get restoreCounts => '将替换：收藏、歌单、手动分类、最近播放、设置、手动编辑与歌词';

  @override
  String restoreBackupCount(int backup, int current) {
    return '备份 $backup / 当前 $current';
  }

  @override
  String appVersion(String version) {
    return '版本 $version';
  }

  @override
  String get backupPickerActive => '已有文件选择器打开，请先完成或关闭它';

  @override
  String get backupTooLarge => '备份文件过大，无法处理';

  @override
  String get backupIoError => '备份读写失败，请检查存储空间与来源权限';

  @override
  String get backupInvalid => '备份文件格式无效或版本不受支持';

  @override
  String get backupSafetyFailed => '当前数据的安全备份失败，未做任何更改';

  @override
  String restoreSafetyNote(String uri) {
    return '原数据已备份到 $uri';
  }

  @override
  String get restoreConcurrent => '恢复期间当前数据发生变化，已取消替换以保护新数据';

  @override
  String get backupSafetyCancelled => '已取消安全备份，未修改任何数据';

  @override
  String get backupPickerStartFailed => '无法打开系统文件选择器，请检查系统文件管理器';

  @override
  String get currentDataUnchanged => '当前数据未改动';

  @override
  String get manualGenresLabel => '手动分类';

  @override
  String get themeModeTitle => '主题模式';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get materialTitle => '主题';

  @override
  String get materialDefault => '默认';

  @override
  String get materialDefaultNote => '扁平简洁';

  @override
  String get materialNeumorphic => '拟态';

  @override
  String get materialNeumorphicNote => '柔和立体';

  @override
  String get materialGlass => '玻璃';

  @override
  String get materialGlassNote => '半透明毛玻璃';

  @override
  String get accentTitle => '配色设置';

  @override
  String get accentCeladon => '青瓷';

  @override
  String get accentForest => '森屿';

  @override
  String get accentAmber => '琥珀';

  @override
  String get accentCrimson => '绯红';

  @override
  String get accentViolet => '藤紫';

  @override
  String get accentWallpaper => '跟随壁纸';

  @override
  String get accentWallpaperNote => '从当前壁纸提取主色生成主题色';

  @override
  String accentCurrent(String hex, String name) {
    return '当前配色：$name $hex';
  }

  @override
  String get accentWallpaperFallback => '无法读取壁纸主色，已回退青瓷';

  @override
  String get aboutLicensesTitle => '关于与第三方许可';

  @override
  String get tagGenreDetailGuide => '原始流派标签只读展示；如需修改归属，请使用「分类」手动归类。';

  @override
  String get mineLoadingSubtitle => '正在整理收藏与曲库…';

  @override
  String get albumSearchHint => '搜索本专辑的歌曲';

  @override
  String get clearSelection => '清空';

  @override
  String get exitSelection => '退出';

  @override
  String get batchAddQueue => '加入播放列表';

  @override
  String addedToQueueFeedback(int count) {
    return '$count 首歌曲已加入当前播放队列';
  }

  @override
  String get settingsSaveFailed => '设置保存失败，请重试';

  @override
  String get editTrack => '编辑歌曲';

  @override
  String get basicInfoSection => '基本信息';

  @override
  String get trackTitleLabel => '歌曲名称';

  @override
  String get trackTitleRequired => '请输入歌曲名称';

  @override
  String get trackArtistLabel => '歌手';

  @override
  String get restoreTagArtist => '恢复标签歌手';

  @override
  String get trackAlbumLabel => '专辑';

  @override
  String get trackEditNote => '修改仅保存在本机曲库，重扫后依然保留，不会改写原始音频文件。';

  @override
  String get lyricsSection => '歌词';

  @override
  String get lyricsInputLabel => '歌词文本';

  @override
  String get lyricsInputHint => '支持粘贴纯文本或 LRC 时间轴歌词，也可以从本地选择文件。';

  @override
  String get pickLyricsFile => '选择歌词文件';

  @override
  String get clearLyrics => '清空';

  @override
  String lyricsTextStats(int lines, int chars) {
    return '$lines 行 · $chars 字';
  }

  @override
  String get lrcLyricsLabel => 'LRC 时间轴';

  @override
  String get plainLyricsLabel => '纯文本歌词';

  @override
  String get lyricsSourceFile => '本地歌词文件';

  @override
  String get lyricsSourcePaste => '手动编辑';

  @override
  String get lyricsEmptyPreview => '暂无歌词，添加后可在本页预览。';

  @override
  String get addLyrics => '添加歌词';

  @override
  String get lyricsImportFailed => '无法读取该歌词文件。请选择不超过 2 MB 的 .lrc 或 .txt 文本文件。';

  @override
  String get musicInfoSection => '音乐信息';

  @override
  String get fileAndSourceSection => '文件与来源';

  @override
  String get sheetDragHandleLabel => '向下拖动或点按关闭面板';

  @override
  String get processing => '处理中…';

  @override
  String get trackEditSaveFailed => '保存失败，请检查输入后重试';

  @override
  String get editShort => '编辑';

  @override
  String get searchScopeAll => '全部';

  @override
  String get multiSelectChip => '多选';

  @override
  String searchNoResultsFor(String query) {
    return '没有找到「$query」';
  }

  @override
  String get searchNoResultsHint => '试试歌名、歌手、分类或歌单的其他写法。';

  @override
  String get clearSearch => '清除搜索';

  @override
  String get backToLibrary => '返回音乐库';

  @override
  String artistsNote(int count) {
    return '共 $count 位歌手 · 按名称排列，未知歌手置后';
  }

  @override
  String get libraryTitle => '所有音乐';

  @override
  String get genresNote => '预置与手动归类 · 一首歌曲可归属多个分类，每类显示去重歌曲数';

  @override
  String get unclassifiedShortNote => '保留文件原始空标签';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get appName => 'minusic';

  @override
  String get appReady => '工程骨架已就緒';

  @override
  String get permissionTitle => '離線音樂，隨時可聽';

  @override
  String get permissionExplanation => '授權後會掃描此裝置上的全部共享音訊。也可以不授權，手動選擇檔案或資料夾；不會上傳音樂庫。';

  @override
  String get allowAudio => '允許存取音訊';

  @override
  String get openSystemSettings => '開啟系統設定';

  @override
  String get later => '稍後';

  @override
  String get permissionDeferred => '已暫時略過系統授權，仍可手動加入音訊。';

  @override
  String get manualPickFiles => '手動選擇檔案';

  @override
  String get manualPickDirectory => '選擇資料夾';

  @override
  String get allSongs => '全部歌曲';

  @override
  String scanProgress(int processed) {
    return '已處理 $processed 首';
  }

  @override
  String scanProgressWithTotal(int processed, int total) {
    return '已處理 $processed / $total 首';
  }

  @override
  String get cancelScan => '取消掃描';

  @override
  String partialFailureSummary(int count) {
    return '$count 個檔案未匯入';
  }

  @override
  String get viewDetails => '查看詳情';

  @override
  String get failureDetailsTitle => '匯入失敗詳情';

  @override
  String get close => '關閉';

  @override
  String get scanFailed => '掃描未完成，請重試或改用手動選擇。';

  @override
  String get libraryReadFailed => '音樂庫暫時無法讀取，請重新開啟應用程式後再試。';

  @override
  String get emptyLibrary => '還沒有發現歌曲';

  @override
  String get rescan => '重新掃描';

  @override
  String get retryFailures => '重試';

  @override
  String get nowPlaying => '正在播放';

  @override
  String get navMusic => '音樂';

  @override
  String get navMine => '我的';

  @override
  String get navHome => '首頁';

  @override
  String get previousTrack => '上一首';

  @override
  String get nextTrack => '下一首';

  @override
  String openPlayerFor(String title) {
    return '目前播放，$title，點按開啟正在播放';
  }

  @override
  String openPlayerForState(String title, String state) {
    return '目前播放，$title，$state，點按開啟正在播放';
  }

  @override
  String get pausedState => '已暫停';

  @override
  String get openPlayerEmpty => '尚未選擇歌曲，點按開啟正在播放';

  @override
  String get playAllMusic => '播放全部音樂';

  @override
  String playTrack(String title) {
    return '播放$title';
  }

  @override
  String pauseTrack(String title) {
    return '暫停$title';
  }

  @override
  String loadingTrack(String title) {
    return '正在載入$title';
  }

  @override
  String unavailableTrack(String title) {
    return '$title暫時無法播放';
  }

  @override
  String get modeSequence => '順序播放';

  @override
  String get modeShuffle => '隨機播放';

  @override
  String get modeList => '列表循環';

  @override
  String get modeOne => '單曲循環';

  @override
  String playbackMode(String label) {
    return '播放模式：$label，點按切換';
  }

  @override
  String favoriteTrack(String title) {
    return '收藏$title';
  }

  @override
  String unfavoriteTrack(String title) {
    return '取消收藏$title';
  }

  @override
  String favoriteStateOn(String title) {
    return '已收藏$title，已收藏，點按取消';
  }

  @override
  String favoriteStateOff(String title) {
    return '未收藏$title，未收藏，點按收藏';
  }

  @override
  String get moreTrackActions => '更多歌曲操作';

  @override
  String get trackInfo => '歌曲資訊';

  @override
  String get addToPlaylist => '加入播放清單';

  @override
  String get newPlaylist => '新增播放清單';

  @override
  String get playlistName => '播放清單名稱';

  @override
  String get create => '建立';

  @override
  String addedToPlaylist(String name) {
    return '已加入播放清單《$name》';
  }

  @override
  String get noPlaylists => '還沒有播放清單，先新增一個';

  @override
  String get playlistLoadFailed => '播放清單暫時無法讀取';

  @override
  String get trackInfoUnavailable => '歌曲資訊暫時無法使用';

  @override
  String favorited(String title) {
    return '已收藏《$title》';
  }

  @override
  String unfavorited(String title) {
    return '已取消收藏《$title》';
  }

  @override
  String get undo => '復原';

  @override
  String get undone => '已復原上一項操作';

  @override
  String get retry => '重試';

  @override
  String get loadMore => '載入更多';

  @override
  String get playbackFailed => '音訊暫時無法播放';

  @override
  String get playbackPreparing => '正在準備播放器，隨後播放所選歌曲';

  @override
  String get deviceLost => '輸出裝置已中斷連線，播放已暫停';

  @override
  String get resume => '繼續播放';

  @override
  String get notificationDenied => '通知權限未開啟，背景媒體控制可能無法使用';

  @override
  String progressLabel(String position, String duration) {
    return '播放進度，$position，共$duration';
  }

  @override
  String get unknownDuration => '--:--';

  @override
  String get unknownArtist => '未知歌手';

  @override
  String get unknownGenre => '未分類';

  @override
  String get album => '專輯';

  @override
  String get genres => '分類';

  @override
  String get duration => '時長';

  @override
  String get format => '格式';

  @override
  String get availability => '可用狀態';

  @override
  String get artistsTitle => '歌手';

  @override
  String get genresTitle => '分類';

  @override
  String get searchTitle => '搜尋';

  @override
  String get searchHint => '搜尋歌曲、歌手或分類';

  @override
  String get searchInitial => '輸入關鍵字開始搜尋';

  @override
  String get searchNoResults => '沒有找到符合的內容，試試更短的關鍵字。';

  @override
  String get searchGroupTracks => '歌曲';

  @override
  String get searchGroupArtists => '歌手';

  @override
  String get searchGroupGenres => '分類';

  @override
  String get sortByTitle => '依標題';

  @override
  String get sortByArtist => '依歌手';

  @override
  String get sortByDuration => '依時長';

  @override
  String get sortByRecentlyAdded => '依最近加入';

  @override
  String get sortPanelTitle => '排序方式';

  @override
  String trackCount(int count) {
    return '$count 首';
  }

  @override
  String get filterChips => '歌手與分類篩選';

  @override
  String get clearFilters => '清除篩選';

  @override
  String get noFilterResults => '沒有符合目前篩選的歌曲，可以清除篩選。';

  @override
  String get mineFavorites => '收藏';

  @override
  String get mineRecent => '最近播放';

  @override
  String get minePlaylists => '播放清單';

  @override
  String get mineSubtitle => '把喜歡的留在這裡';

  @override
  String mineRecentToday(int count) {
    return '今日 $count 首';
  }

  @override
  String mineCategoryCount(int count) {
    return '$count 類';
  }

  @override
  String mineArtistCount(int count) {
    return '$count 位';
  }

  @override
  String minePlaylistSummary(int count, int tracks) {
    return '$count 個 · $tracks 首';
  }

  @override
  String mineLatestFavorite(Object title) {
    return '最近收藏：$title';
  }

  @override
  String mineLatestPlaylist(Object name) {
    return '最近使用：$name';
  }

  @override
  String mineTagGenreCount(int count) {
    return '$count 種';
  }

  @override
  String mineAlbumCount(int count) {
    return '$count 張';
  }

  @override
  String get tagGenresTitle => '曲風';

  @override
  String get tagGenresNote => '原始曲風標籤唯讀 · 多值標籤在各曲風分別計數';

  @override
  String get untaggedGenre => '未標註';

  @override
  String get untaggedGenreNote => '原始曲風標籤為空';

  @override
  String distinctTrackCount(int count) {
    return '$count 首去重歌曲';
  }

  @override
  String get albumsTitle => '專輯';

  @override
  String albumsNote(int count) {
    return '共 $count 張專輯 · 依名稱排列，未知專輯置後';
  }

  @override
  String get unknownAlbum => '未知專輯';

  @override
  String get favoritesTitle => '收藏';

  @override
  String get favoritesEmpty => '還沒有收藏的歌曲。在歌曲選單裡點收藏。';

  @override
  String get recentTitle => '最近播放';

  @override
  String get recentEmpty => '還沒有播放紀錄。播放一首歌後會出現在這裡。';

  @override
  String get recentGroupToday => '今天';

  @override
  String get recentGroupYesterday => '昨天';

  @override
  String get recentGroupEarlier => '更早';

  @override
  String get clearHistory => '清除最近播放';

  @override
  String get clearHistoryConfirm => '清除最近播放紀錄？收藏、播放清單和原始檔案都不會受影響。';

  @override
  String get historyCleared => '已清除最近播放紀錄';

  @override
  String get playlistsTitle => '播放清單';

  @override
  String get playlistsEmpty => '還沒有播放清單。新增一個開始整理。';

  @override
  String get playlistNew => '新增播放清單';

  @override
  String get playlistDetailEmpty => '這個播放清單還沒有歌曲。';

  @override
  String get playlistRename => '重新命名';

  @override
  String get playlistRenameTitle => '重新命名播放清單';

  @override
  String get playlistDelete => '刪除播放清單';

  @override
  String get playlistMoveUp => '上移';

  @override
  String get playlistMoveDown => '下移';

  @override
  String playlistDeleteConfirm(String name) {
    return '刪除播放清單《$name》？音訊檔案不會被刪除。';
  }

  @override
  String playlistDeleted(String name) {
    return '已刪除播放清單《$name》';
  }

  @override
  String get playlistNameTaken => '已有同名播放清單，請換一個名稱。';

  @override
  String playlistLastUsed(String time) {
    return '最近使用 $time';
  }

  @override
  String get playlistRemove => '移出播放清單';

  @override
  String get playlistRemoved => '已移出播放清單';

  @override
  String get playlistPlayAll => '播放全部';

  @override
  String get playlistSortSaved => '已儲存新的順序';

  @override
  String get playlistSortFailed => '順序未能儲存，已還原原來的排列。';

  @override
  String get playNextTrack => '下一首播放';

  @override
  String get addToQueue => '加入佇列';

  @override
  String get queueNextDone => '已設為下一首播放';

  @override
  String get queueAppendDone => '已加入佇列';

  @override
  String get editGenres => '編輯分類';

  @override
  String get genresPanelTitle => '手動分類';

  @override
  String get genresRawLabel => '原始標籤';

  @override
  String get genresUnclassifiedNote => '選擇「未分類」表示不歸入任何預置分類；清除所有覆寫會還原自動歸類。';

  @override
  String get genresAutoNote => '目前分類來自原始標籤';

  @override
  String get genresManualNote => '目前分類為你手動設定';

  @override
  String get genresSaved => '已更新分類';

  @override
  String multiSelectTitle(int count) {
    return '已選擇 $count 首';
  }

  @override
  String get selectAll => '全選';

  @override
  String get exitMultiSelect => '退出多選';

  @override
  String get selectTrack => '選擇';

  @override
  String get batchApplyGenres => '批次設定分類';

  @override
  String get batchAddToPlaylist => '批次加入播放清單';

  @override
  String batchPartialResult(int done, int skipped) {
    return '成功 $done 項，略過 $skipped 項';
  }

  @override
  String get sourcesTitle => '音樂來源';

  @override
  String get sourcesEmpty => '還沒有可播放的來源。可以重新掃描或手動加入檔案。';

  @override
  String get sourcesRefresh => '重新整理';

  @override
  String get sourcesAddFiles => '加入檔案';

  @override
  String get sourcesAddDirectory => '加入資料夾';

  @override
  String get sourcesRemove => '移除來源';

  @override
  String sourcesRemoveConfirm(String name) {
    return '移除《$name》？只移除來源紀錄，磁碟檔案和你的收藏、播放清單都會保留。';
  }

  @override
  String get sourcesRemoved => '已移除來源，相關歌曲保留為無法播放';

  @override
  String get sourcesStatusOnline => '線上';

  @override
  String get sourcesStatusOffline => '已離線';

  @override
  String get sourcesStatusRevoked => '授權已撤銷';

  @override
  String get sourcesStatusRemoved => '已移除';

  @override
  String get sourcesStatusPartial => '部分檔案無法使用';

  @override
  String sourcesFailures(int count) {
    return '$count 個檔案未能匯入';
  }

  @override
  String get trackSourceLabel => '來源';

  @override
  String get trackPathLabel => '路徑';

  @override
  String get trackRawGenresLabel => '原始曲風';

  @override
  String get trackManualGenresLabel => '手動分類';

  @override
  String get trackViewSources => '查看來源與重新連線';

  @override
  String get trackFormatUnknown => '未知';

  @override
  String get availabilityOffline => '來源已離線';

  @override
  String get availabilityRevoked => '授權已撤銷';

  @override
  String get availabilityAvailable => '可播放';

  @override
  String get availabilityPending => '正在核對';

  @override
  String get availabilityRemoved => '來源已移除';

  @override
  String get confirm => '確定';

  @override
  String get cancel => '取消';

  @override
  String get undoAvailable => '復原上一步操作';

  @override
  String collectionCount(int count) {
    return '$count 個';
  }

  @override
  String get queueUndoUnavailable => '佇列已變化，無法復原這一步';

  @override
  String get playlistNameEmpty => '新播放清單名不能為空';

  @override
  String get favoriteFailed => '收藏沒有儲存，請重試';

  @override
  String get queueEditFailed => '佇列沒有更新，請重試';

  @override
  String get genresSaveFailed => '分類沒有儲存，請重試';

  @override
  String get batchLoadFailed => '分類資訊載入失敗，請重試';

  @override
  String batchResult(int changed, int unchanged, int failed) {
    return '成功 $changed 項，未變 $unchanged 項，失敗 $failed 項';
  }

  @override
  String get save => '儲存';

  @override
  String get playlistSearchHint => '搜尋播放清單';

  @override
  String get playlistAlreadyContains => '播放清單裡已有這首歌，可再次加入';

  @override
  String addedToPlaylistCount(Object count, Object name) {
    return '已加入《$name》，共 $count 首';
  }

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsPersonalizationGroup => '個人化與語言';

  @override
  String get settingsDataGroup => '資料與備份';

  @override
  String get settingsAboutGroup => '關於';

  @override
  String get settingsPlaybackGroup => '播放體驗';

  @override
  String get languageTitle => '多語言';

  @override
  String get languageSystem => '跟隨系統';

  @override
  String languageCurrent(Object name) {
    return '目前：$name';
  }

  @override
  String get crossfadeTitle => '歌曲淡入淡出';

  @override
  String get crossfadeNote => '起播時淡入、暫停時淡出';

  @override
  String crossfadeSeconds(Object seconds) {
    return '$seconds 秒';
  }

  @override
  String get crossfadeDecrease => '減少淡入淡出時長';

  @override
  String get crossfadeIncrease => '增加淡入淡出時長';

  @override
  String get appearanceTitle => '外觀';

  @override
  String get appearanceNote => '淺色主題，跟隨系統顯示設定';

  @override
  String get backupRestoreTitle => '本機備份與還原';

  @override
  String get playlistItemsLabel => '播放清單項目';

  @override
  String get backupRestoreNote => '匯出或還原收藏、播放清單、分類、最近播放和設定';

  @override
  String get aboutTitle => '關於';

  @override
  String get aboutNote => '版本、授權與隱私';

  @override
  String get thirdPartyLicenses => '第三方授權';

  @override
  String get privacyNote => '全部資料保存在本機，不上傳音樂庫，不修改原始音訊。';

  @override
  String get backupTitle => '本機備份';

  @override
  String get backupExport => '匯出備份';

  @override
  String get backupExporting => '正在匯出…';

  @override
  String get backupExported => '已匯出備份';

  @override
  String get backupCancelled => '已取消';

  @override
  String get backupFailed => '備份失敗，請重試';

  @override
  String get backupIncludes => '包含收藏、播放清單、手動分類、最近播放和設定；不含音訊、快取或播放佇列。';

  @override
  String get restoreTitle => '還原備份';

  @override
  String get restorePick => '選擇備份檔案';

  @override
  String get restorePreviewTitle => '還原預覽';

  @override
  String get restoreConfirm => '先備份目前資料並繼續';

  @override
  String get restoreWorking => '正在還原…';

  @override
  String get restoreSuccess => '已還原，原資料已安全備份';

  @override
  String get restoreFailed => '還原失敗，目前資料未更動';

  @override
  String get restoreUnresolved => '備份引用了目前音樂庫沒有的歌曲，請先掃描或重新連線來源。';

  @override
  String get restorePendingSources => '部分來源需要重新授權';

  @override
  String get restoreHistoryRange => '最近播放時間範圍';

  @override
  String get restoreCounts => '將取代：收藏、播放清單、手動分類、最近播放、設定、手動編輯與歌詞';

  @override
  String restoreBackupCount(int backup, int current) {
    return '備份 $backup / 目前 $current';
  }

  @override
  String appVersion(String version) {
    return '版本 $version';
  }

  @override
  String get backupPickerActive => '已有檔案選擇器開啟，請先完成或關閉它';

  @override
  String get backupTooLarge => '備份檔案過大，無法處理';

  @override
  String get backupIoError => '備份讀寫失敗，請檢查儲存空間與來源權限';

  @override
  String get backupInvalid => '備份檔案格式無效或版本不受支援';

  @override
  String get backupSafetyFailed => '目前資料的安全備份失敗，未做任何更改';

  @override
  String restoreSafetyNote(String uri) {
    return '原資料已備份到 $uri';
  }

  @override
  String get restoreConcurrent => '還原期間目前資料發生變化，已取消取代以保護新資料';

  @override
  String get backupSafetyCancelled => '已取消安全備份，未修改任何資料';

  @override
  String get backupPickerStartFailed => '無法開啟系統檔案選擇器，請檢查系統檔案管理員';

  @override
  String get currentDataUnchanged => '目前資料未更動';

  @override
  String get manualGenresLabel => '手動分類';

  @override
  String get themeModeTitle => '主題模式';

  @override
  String get themeLight => '淺色';

  @override
  String get themeDark => '深色';

  @override
  String get materialTitle => '主題';

  @override
  String get materialDefault => '預設';

  @override
  String get materialDefaultNote => '扁平簡潔';

  @override
  String get materialNeumorphic => '擬態';

  @override
  String get materialNeumorphicNote => '柔和立體';

  @override
  String get materialGlass => '玻璃';

  @override
  String get materialGlassNote => '半透明毛玻璃';

  @override
  String get accentTitle => '配色設定';

  @override
  String get accentCeladon => '青瓷';

  @override
  String get accentForest => '森嶼';

  @override
  String get accentAmber => '琥珀';

  @override
  String get accentCrimson => '緋紅';

  @override
  String get accentViolet => '藤紫';

  @override
  String get accentWallpaper => '跟隨桌布';

  @override
  String get accentWallpaperNote => '從目前桌布擷取主色產生主題色';

  @override
  String accentCurrent(String hex, String name) {
    return '目前配色：$name $hex';
  }

  @override
  String get accentWallpaperFallback => '無法讀取桌布主色，已回復青瓷';

  @override
  String get aboutLicensesTitle => '關於與第三方許可';

  @override
  String get tagGenreDetailGuide => '原始流派標籤唯讀展示；如需修改歸屬，請使用「分類」手動歸類。';

  @override
  String get mineLoadingSubtitle => '正在整理收藏與曲庫…';

  @override
  String get albumSearchHint => '搜尋本專輯的歌曲';

  @override
  String get clearSelection => '清空';

  @override
  String get exitSelection => '退出';

  @override
  String get batchAddQueue => '加入播放列表';

  @override
  String addedToQueueFeedback(int count) {
    return '已將 $count 首歌曲加入目前播放佇列';
  }

  @override
  String get settingsSaveFailed => '設定儲存失敗，請重試';

  @override
  String get editTrack => '編輯歌曲';

  @override
  String get basicInfoSection => '基本資訊';

  @override
  String get trackTitleLabel => '歌曲名稱';

  @override
  String get trackTitleRequired => '請輸入歌曲名稱';

  @override
  String get trackArtistLabel => '歌手';

  @override
  String get restoreTagArtist => '恢復標籤歌手';

  @override
  String get trackAlbumLabel => '專輯';

  @override
  String get trackEditNote => '修改僅保存在本機曲庫，重掃後依然保留，不會改寫原始音訊檔案。';

  @override
  String get lyricsSection => '歌詞';

  @override
  String get lyricsInputLabel => '歌詞文字';

  @override
  String get lyricsInputHint => '支援貼上純文字或 LRC 時間軸歌詞，也可以從本機選擇檔案。';

  @override
  String get pickLyricsFile => '選擇歌詞檔案';

  @override
  String get clearLyrics => '清空';

  @override
  String lyricsTextStats(int lines, int chars) {
    return '$lines 行 · $chars 字';
  }

  @override
  String get lrcLyricsLabel => 'LRC 時間軸';

  @override
  String get plainLyricsLabel => '純文字歌詞';

  @override
  String get lyricsSourceFile => '本機歌詞檔案';

  @override
  String get lyricsSourcePaste => '手動編輯';

  @override
  String get lyricsEmptyPreview => '尚無歌詞，新增後可在此預覽。';

  @override
  String get addLyrics => '新增歌詞';

  @override
  String get lyricsImportFailed => '無法讀取該歌詞檔案。請選擇不超過 2 MB 的 .lrc 或 .txt 文字檔。';

  @override
  String get musicInfoSection => '音樂資訊';

  @override
  String get fileAndSourceSection => '檔案與來源';

  @override
  String get sheetDragHandleLabel => '向下拖動或點按關閉面板';

  @override
  String get processing => '處理中…';

  @override
  String get trackEditSaveFailed => '儲存失敗，請檢查輸入後重試';

  @override
  String get editShort => '編輯';

  @override
  String get searchScopeAll => '全部';

  @override
  String get multiSelectChip => '多選';

  @override
  String searchNoResultsFor(String query) {
    return '沒有找到「$query」';
  }

  @override
  String get searchNoResultsHint => '試試歌名、歌手、分類或歌單的其他寫法。';

  @override
  String get clearSearch => '清除搜尋';

  @override
  String get backToLibrary => '返回音樂庫';

  @override
  String artistsNote(int count) {
    return '共 $count 位歌手 · 按名稱排列，未知歌手置後';
  }

  @override
  String get libraryTitle => '所有音樂';

  @override
  String get genresNote => '預置與手動歸類 · 一首歌曲可歸屬多個分類，每類顯示去重歌曲數';

  @override
  String get unclassifiedShortNote => '保留檔案原始空標籤';
}
