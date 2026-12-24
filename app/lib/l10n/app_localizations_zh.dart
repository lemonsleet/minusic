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
  String get playbackFailed => '音频暂时无法播放';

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
}
