// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get rippleSettings => '水波设置';

  @override
  String get rippleReset => '恢复默认';

  @override
  String get rippleEdge => '折射范围';

  @override
  String get rippleRefraction => '折射强度';

  @override
  String get rippleSpeed => '波动速度';

  @override
  String get rippleRhythm => '节拍响应';

  @override
  String get rippleGlow => '光晕强度';

  @override
  String get rippleDensity => '粒子密度';

  @override
  String get rippleBrightness => '粒子亮度';

  @override
  String get rippleStreak => '金色光束';

  @override
  String get rippleIdle => '暂停速度';

  @override
  String get rippleScale => '圆环大小';

  @override
  String get rippleError => '设置读写失败，请重试';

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
  String get allMusic => '所有音乐';

  @override
  String get addAction => '添加';

  @override
  String get searchTracksHint => '搜索歌曲';

  @override
  String get selectAction => '选择';

  @override
  String get transitionDurationLabel => '过渡时长';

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
  String get playbackFailedRestoredPaused => '起播失败，已恢复上一首并暂停';

  @override
  String get manualTrackUnplayablePaused => '该歌曲无法播放，已暂停播放';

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
  String get album => '专辑';

  @override
  String get duration => '时长';

  @override
  String get format => '格式';

  @override
  String get availability => '可用状态';

  @override
  String get artistsTitle => '歌手';

  @override
  String get searchTitle => '搜索';

  @override
  String get searchHint => '歌曲、歌手、歌单或专辑';

  @override
  String get searchInitial => '输入关键词开始搜索';

  @override
  String get searchNoResults => '没有找到匹配的内容，试试更短的关键词。';

  @override
  String get searchGroupTracks => '歌曲';

  @override
  String get searchGroupArtists => '歌手';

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
  String mineAlbumCount(int count) {
    return '$count 张';
  }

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
  String get batchAddToPlaylist => '批量加入歌单';

  @override
  String batchPartialResult(int done, int skipped) {
    return '成功 $done 项，跳过 $skipped 项';
  }

  @override
  String get sourcesTitle => '管理音乐';

  @override
  String get manageMusicNote => '导入文件夹、时长过滤';

  @override
  String get importManualTitle => '手动导入';

  @override
  String get importFolderSubtitle => '包含子文件夹中的音乐';

  @override
  String get folderImportedLabel => '已选文件夹';

  @override
  String get chooseFolder => '选择文件夹';

  @override
  String get importFilterGroup => '导入过滤';

  @override
  String get minDurationLabel => '最短时长';

  @override
  String get durationNoFilter => '不过滤';

  @override
  String durationSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get durationFilterNote => '适用于自动扫描、文件夹导入和单独添加的音频。';

  @override
  String get filterUnplayableLabel => '过滤无法播放歌曲';

  @override
  String get filterUnplayableNote => '跳过无法读取时长或损坏的音频文件';

  @override
  String get sourcesAndScanGroup => '来源与扫描';

  @override
  String get mediaStoreConnected => 'MediaStore 已连接';

  @override
  String get mediaStoreUnavailable => 'MediaStore 未连接';

  @override
  String indexedSummary(int count) {
    return '$count 首已索引';
  }

  @override
  String recentScanLabel(String time) {
    return '最近扫描：$time';
  }

  @override
  String get neverScanned => '尚未扫描';

  @override
  String get systemMediaLibrary => '系统媒体库';

  @override
  String get addAudioFilesAlone => '单独添加音频文件';

  @override
  String get pickAudioFilesHint => '从设备中选择音乐';

  @override
  String get reconnect => '重新连接';

  @override
  String get failureDetails => '失败明细';

  @override
  String get reconnectHint => '重新扫描只会更新文件可用状态，不会删除收藏或歌单引用。';

  @override
  String get noFailures => '暂无导入失败记录';

  @override
  String importSummary(int importable, int filtered) {
    return '可导入 $importable 首 · 过滤 $filtered 首';
  }

  @override
  String importSummaryUnknown(int importable, int filtered, int unknown) {
    return '可导入 $importable 首 · 过滤 $filtered 首 · 时长未知 $unknown 首';
  }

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
  String get settingsPlaybackGroup => '播放';

  @override
  String get languageTitle => '语言';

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
  String get backupRestoreNote => '收藏、歌单、最近和设置';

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
  String get backupIncludes => '包含收藏、歌单、最近播放和设置；不含音频、缓存或播放队列。';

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
  String get restoreSummaryTitle => '用备份覆盖当前数据？';

  @override
  String get restoreSummaryTime => '备份时间';

  @override
  String restoreSummaryCount(String label, int current, int backup) {
    return '$label：$current → $backup';
  }

  @override
  String get restoreSummaryHistorySettings => '最近播放与设置一并替换';

  @override
  String get restoreSummarySafetyNote => '覆盖前自动导出当前数据安全备份，备份失败则不开始替换。';

  @override
  String get restoreSummaryCancel => '再想想';

  @override
  String get restoreSummaryConfirm => '备份并恢复';

  @override
  String get restoreRollbackTitle => '恢复未完成，已回滚';

  @override
  String restoreRollbackBody(int playlists, int favorites) {
    return '写入新数据时失败，已自动还原为操作前的 $playlists 个歌单、$favorites 首收藏，你的数据未丢失。';
  }

  @override
  String get restoreRollbackNote => '当前数据的安全备份已保留。可查看具体原因后重试或导出诊断。';

  @override
  String get restoreGotIt => '知道了';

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
  String get restoreCounts => '将替换：收藏、歌单、最近播放、设置、手动编辑与歌词';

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
  String get themeModeTitle => '主题模式';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get materialTitle => '材质';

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
  String get accentTitle => '配色';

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
  String get accentWallpaperFallback => '读不到壁纸颜色，已回退青玉案';

  @override
  String get aboutLicensesTitle => '关于与开源许可';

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
  String get changeTrackCover => '更换封面';

  @override
  String get coverReadFailed => '无法读取封面，请选择 32 MB 以内的图片';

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
  String get searchNoResultsHint => '试试歌名、歌手、歌单或专辑的其他写法。';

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
  String get playlistCreateFirst => '新建第一个歌单';

  @override
  String get playlistEmptyHint => '把喜欢的歌曲收进歌单，随时按你的顺序播放。';

  @override
  String get playlistAddSongs => '添加歌曲';

  @override
  String get playlistSearchSongsHint => '搜索本歌单的歌曲';

  @override
  String get playlistSearchNoResults => '本歌单没有匹配的歌曲';

  @override
  String get playlistMoreActions => '歌单操作';

  @override
  String get languageChinese => '中文';

  @override
  String languageCurrentSystem(String name) {
    return '跟随系统（当前为$name）';
  }

  @override
  String settingsPlaybackNote(String name) {
    return '过渡 · $name';
  }

  @override
  String settingsPlaybackNoteLyrics(String name) {
    return '过渡 · $name · 自动歌词开';
  }

  @override
  String get accentZhuxian => '朱弦';

  @override
  String get accentXinghua => '杏花天';

  @override
  String get accentHuangying => '黄莺儿';

  @override
  String get accentLvyao => '绿腰';

  @override
  String get accentQingyu => '青玉案';

  @override
  String get accentCanglang => '沧浪';

  @override
  String get accentZizhu => '紫竹调';

  @override
  String get accentCustom => '自定义';

  @override
  String get playbackTitle => '播放体验';

  @override
  String get playbackGeneralGroup => '通用';

  @override
  String get playbackTransitionGroup => '歌曲过渡效果';

  @override
  String get playbackSoundGroup => '音效';

  @override
  String get autoPlayTitle => '打开应用后自动播放';

  @override
  String get autoPlayNote => '恢复上次的歌曲并继续播放';

  @override
  String get skipErrorsTitle => '自动跳过错误音乐';

  @override
  String get skipErrorsNote => '无法播放时自动切到下一首';

  @override
  String get autoLyricsTitle => '允许自动获取歌词';

  @override
  String get autoLyricsNote => '没有本地歌词时联网获取并缓存';

  @override
  String get lyricsServiceUrl => '服务地址';

  @override
  String get lyricsToken => '令牌';

  @override
  String get lyricsTokenHint => '只保存在本机，不随备份导出';

  @override
  String get transitionRhythm => '节奏融合';

  @override
  String get transitionNatural => '自然衔接';

  @override
  String get transitionCrossfade => '淡入淡出';

  @override
  String get transitionGapless => '无缝播放';

  @override
  String get transitionOff => '关闭';

  @override
  String get transitionRhythmNote => '按节拍对齐两首歌，交叠过渡';

  @override
  String get transitionNaturalNote => '分析每首歌首尾的音量，智能找衔接点';

  @override
  String get transitionCrossfadeNote => '上一首渐出、下一首渐入，固定时长交叠';

  @override
  String get transitionGaplessNote => '去掉歌曲之间的间隔，连续播放';

  @override
  String get transitionOffNote => '一首播完，直接切到下一首';

  @override
  String get transitionSecondsLabel => '交叠时长';

  @override
  String get transitionMaxSecondsLabel => '最长交叠';

  @override
  String get playFadeTitle => '播放淡入淡出';

  @override
  String get playFadeNote => '点播放渐入，点暂停渐出';

  @override
  String get vinylNoiseTitle => '唱片底噪';

  @override
  String get vinylNoiseNote => '黑胶的沙沙声。播放时叠加黑胶底噪';

  @override
  String get vinylNoiseWeak => '微弱';

  @override
  String get vinylNoiseMedium => '适中';

  @override
  String get vinylNoiseRich => '浓郁';

  @override
  String vinylNoiseValue(String level, int percent) {
    return '$level · $percent%';
  }

  @override
  String secondsValue(String seconds) {
    return '$seconds 秒';
  }

  @override
  String get playingFrom => '播放自';

  @override
  String get sourceMyLibrary => '我的音乐库';

  @override
  String get sourceSearchResults => '搜索结果';

  @override
  String get currentPlaylist => '当前播放列表';

  @override
  String currentPlaylistCount(int count) {
    return '当前播放列表 · $count 首';
  }

  @override
  String removeFromQueue(String title) {
    return '从播放列表移除$title';
  }

  @override
  String get back => '返回';

  @override
  String get themeModeSystem => '跟随系统';

  @override
  String get loadingLibrary => '正在加载曲库…';

  @override
  String get showPassword => '显示密码';

  @override
  String get hidePassword => '隐藏密码';

  @override
  String get emptyLibraryPlayToast => '曲库还没有歌曲，先扫描或导入音乐';

  @override
  String get searchLibraryEntry => '歌曲、歌手、歌单或专辑';

  @override
  String removeTracksTitle(int count) {
    return '从曲库移除 $count 首歌曲？';
  }

  @override
  String get removeTracksAction => '移出曲库';

  @override
  String get removeFilesOption => '同时删除本地歌曲文件';

  @override
  String get removeFilesAction => '同时删除文件';

  @override
  String get removeTracksBody => '将同时从收藏、歌单、历史和播放队列中移除。本地文件保留，重新扫描时可能再次出现。';

  @override
  String get removeFilesWarning => '所选歌曲将从曲库、收藏、历史和所有歌单及播放队列中移除。删除的文件无法在应用内恢复。';

  @override
  String get removePlaylistFilesWarning => '歌单中的歌曲将从曲库及其他歌单、收藏、历史和队列中移除。删除的文件无法在应用内恢复。';

  @override
  String get removeFilesUnsupported => '仅支持 Android 11 及以上系统曲库中的歌曲，每次最多 2000 个文件。';

  @override
  String get removalFailed => '操作未完成，请检查文件和曲库状态。';

  @override
  String tracksRemoved(int count) {
    return '已从曲库移除 $count 首歌曲';
  }

  @override
  String get batchDelete => '删除';

  @override
  String get databaseDowngradeTitle => '曲库数据版本较新';

  @override
  String get customColor0 => '殷红';

  @override
  String get customColor1 => '绯红';

  @override
  String get customColor2 => '莓果';

  @override
  String get customColor3 => '海棠';

  @override
  String get customColor4 => '珊瑚';

  @override
  String get customColor5 => '赭石';

  @override
  String get customColor6 => '栗棕';

  @override
  String get customColor7 => '赤陶';

  @override
  String get customColor8 => '琥珀';

  @override
  String get customColor9 => '橘褐';

  @override
  String get customColor10 => '秋香';

  @override
  String get customColor11 => '金茶';

  @override
  String get customColor12 => '苔黄';

  @override
  String get customColor13 => '橄榄';

  @override
  String get customColor14 => '松叶';

  @override
  String get customColor15 => '竹青';

  @override
  String get customColor16 => '苍翠';

  @override
  String get customColor17 => '碧松';

  @override
  String get customColor18 => '翡翠';

  @override
  String get customColor19 => '湖绿';

  @override
  String get customColor20 => '水碧';

  @override
  String get customColor21 => '孔雀';

  @override
  String get customColor22 => '深海';

  @override
  String get customColor23 => '石青';

  @override
  String databaseDowngradeBody(int dbVersion, int appVersion) {
    return '本机曲库由更新版本的 minusic 创建（数据版本 $dbVersion，当前应用支持 $appVersion），当前版本无法安全打开它。\n\n请重新安装更新版本的应用即可继续使用，收藏、歌单与编辑内容都还在。请勿卸载应用，卸载会删除本机曲库数据。';
  }

  @override
  String get libraryEmptyTitle => '这里还没有内容';

  @override
  String get libraryEmptyBody => '可从本地扫描或选择一首歌曲开始。';

  @override
  String get libraryScanCta => '扫描本地音乐';

  @override
  String get libraryLoadingHint => '正在加载，内容到齐后替换，不改变行高。';

  @override
  String get libraryErrorTitle => '部分内容暂时不可用';

  @override
  String get libraryErrorBody => '成功内容已保留，可查看原因并重试。';

  @override
  String get libraryRetryCta => '查看并重试';

  @override
  String get selectAllClear => '取消全选';

  @override
  String get doneAction => '完成';

  @override
  String get multiSelectTracks => '多选歌曲';

  @override
  String get musicFileSize => '文件大小';

  @override
  String get trackUnplayable => '无法播放';

  @override
  String get customColor24 => '天青';

  @override
  String get customColor25 => '靛青';

  @override
  String get customColor26 => '靛蓝';

  @override
  String get customColor27 => '群青';

  @override
  String get customColor28 => '蓝紫';

  @override
  String get customColor29 => '藤紫';

  @override
  String get customColor30 => '堇色';

  @override
  String get customColor31 => '桑葚';

  @override
  String get customColor32 => '绛紫';

  @override
  String get customColor33 => '藕荷';

  @override
  String get customColor34 => '墨蓝';

  @override
  String get customColor35 => '石墨';

  @override
  String get welcomeLocal => '让本地音乐重新开始';

  @override
  String get backupLocal => '把整理成果保存在本机';

  @override
  String get backupSafetyHint => '恢复前可预览差异。确认替换前，应用会先为当前数据生成安全备份。';

  @override
  String get motionTitle => '动画效果';

  @override
  String get motionReduced => '减弱';

  @override
  String get motionStandard => '标准';

  @override
  String get motionLively => '灵动';

  @override
  String get hapticLevelTitle => '触感反馈';

  @override
  String get hapticSoft => '轻柔';

  @override
  String get hapticStandard => '标准';

  @override
  String get hapticCrisp => '清晰';

  @override
  String get pauseWhenMutedNote => '媒体音量降为零时暂停，调高音量后手动继续。';

  @override
  String get lockScreenPlayerNote => '在应用前台锁屏后显示当前歌曲和播放控制。';

  @override
  String get pauseWhenMuted => '静音时暂停';

  @override
  String get lockScreenPlayer => '锁屏显示播放页';

  @override
  String get failureUnsupportedFormat => '格式暂不支持';

  @override
  String get failureIoTemporary => '文件暂时无法读取';

  @override
  String get failureSourceOffline => '文件已失联或授权已撤销';

  @override
  String get failureDecodeFailed => '音频暂时无法播放';

  @override
  String skippedUnplayableSingle(String title) {
    return '已跳过《$title》，无法播放';
  }

  @override
  String skippedUnplayableMultiple(int count) {
    return '已跳过 $count 首无法播放的歌曲';
  }

  @override
  String get queueAllUnplayable => '当前队列没有可播放的歌曲';

  @override
  String get loopOneFailedStopped => '该歌曲无法播放，已停止循环';

  @override
  String get naturalTrackUnplayableStopped => '无法播放该歌曲，已停止播放';

  @override
  String get manualTrackUnplayableStopped => '该歌曲无法播放';

  @override
  String retryTrack(String title) {
    return '重试播放《$title》';
  }
}
