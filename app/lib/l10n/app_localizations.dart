import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('zh')];

  /// Application name
  ///
  /// In zh, this message translates to:
  /// **'minusic'**
  String get appName;

  /// Message shown by the initial engineering shell
  ///
  /// In zh, this message translates to:
  /// **'工程骨架已就绪'**
  String get appReady;

  /// No description provided for @permissionTitle.
  ///
  /// In zh, this message translates to:
  /// **'离线音乐，随时可听'**
  String get permissionTitle;

  /// No description provided for @permissionExplanation.
  ///
  /// In zh, this message translates to:
  /// **'授权后会扫描此设备上的全部共享音频。也可以不授权，手动选择文件或目录；不会上传曲库。'**
  String get permissionExplanation;

  /// No description provided for @allowAudio.
  ///
  /// In zh, this message translates to:
  /// **'允许访问音频'**
  String get allowAudio;

  /// No description provided for @openSystemSettings.
  ///
  /// In zh, this message translates to:
  /// **'打开系统设置'**
  String get openSystemSettings;

  /// No description provided for @later.
  ///
  /// In zh, this message translates to:
  /// **'稍后'**
  String get later;

  /// No description provided for @permissionDeferred.
  ///
  /// In zh, this message translates to:
  /// **'已暂时跳过系统授权，仍可手动添加音频。'**
  String get permissionDeferred;

  /// No description provided for @manualPickFiles.
  ///
  /// In zh, this message translates to:
  /// **'手动选择文件'**
  String get manualPickFiles;

  /// No description provided for @manualPickDirectory.
  ///
  /// In zh, this message translates to:
  /// **'选择目录'**
  String get manualPickDirectory;

  /// No description provided for @allSongs.
  ///
  /// In zh, this message translates to:
  /// **'全部歌曲'**
  String get allSongs;

  /// No description provided for @scanProgress.
  ///
  /// In zh, this message translates to:
  /// **'已处理 {processed} 首'**
  String scanProgress(int processed);

  /// No description provided for @scanProgressWithTotal.
  ///
  /// In zh, this message translates to:
  /// **'已处理 {processed} / {total} 首'**
  String scanProgressWithTotal(int processed, int total);

  /// No description provided for @cancelScan.
  ///
  /// In zh, this message translates to:
  /// **'取消扫描'**
  String get cancelScan;

  /// No description provided for @partialFailureSummary.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个文件未导入'**
  String partialFailureSummary(int count);

  /// No description provided for @viewDetails.
  ///
  /// In zh, this message translates to:
  /// **'查看详情'**
  String get viewDetails;

  /// No description provided for @failureDetailsTitle.
  ///
  /// In zh, this message translates to:
  /// **'导入失败详情'**
  String get failureDetailsTitle;

  /// No description provided for @close.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get close;

  /// No description provided for @scanFailed.
  ///
  /// In zh, this message translates to:
  /// **'扫描未完成，请重试或改用手动选择。'**
  String get scanFailed;

  /// No description provided for @libraryReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'曲库暂时无法读取，请重新打开应用后再试。'**
  String get libraryReadFailed;

  /// No description provided for @emptyLibrary.
  ///
  /// In zh, this message translates to:
  /// **'还没有发现歌曲'**
  String get emptyLibrary;

  /// No description provided for @rescan.
  ///
  /// In zh, this message translates to:
  /// **'重新扫描'**
  String get rescan;

  /// No description provided for @retryFailures.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retryFailures;

  /// No description provided for @nowPlaying.
  ///
  /// In zh, this message translates to:
  /// **'正在播放'**
  String get nowPlaying;

  /// No description provided for @navMusic.
  ///
  /// In zh, this message translates to:
  /// **'音乐'**
  String get navMusic;

  /// No description provided for @navMine.
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get navMine;

  /// No description provided for @navHome.
  ///
  /// In zh, this message translates to:
  /// **'首页'**
  String get navHome;

  /// No description provided for @previousTrack.
  ///
  /// In zh, this message translates to:
  /// **'上一首'**
  String get previousTrack;

  /// No description provided for @nextTrack.
  ///
  /// In zh, this message translates to:
  /// **'下一首'**
  String get nextTrack;

  /// No description provided for @openPlayerFor.
  ///
  /// In zh, this message translates to:
  /// **'当前播放，{title}，点按打开正在播放'**
  String openPlayerFor(String title);

  /// No description provided for @openPlayerForState.
  ///
  /// In zh, this message translates to:
  /// **'当前播放，{title}，{state}，点按打开正在播放'**
  String openPlayerForState(String title, String state);

  /// No description provided for @pausedState.
  ///
  /// In zh, this message translates to:
  /// **'已暂停'**
  String get pausedState;

  /// No description provided for @openPlayerEmpty.
  ///
  /// In zh, this message translates to:
  /// **'尚未选择歌曲，点按打开正在播放'**
  String get openPlayerEmpty;

  /// No description provided for @playAllMusic.
  ///
  /// In zh, this message translates to:
  /// **'播放全部音乐'**
  String get playAllMusic;

  /// No description provided for @playTrack.
  ///
  /// In zh, this message translates to:
  /// **'播放{title}'**
  String playTrack(String title);

  /// No description provided for @pauseTrack.
  ///
  /// In zh, this message translates to:
  /// **'暂停{title}'**
  String pauseTrack(String title);

  /// No description provided for @loadingTrack.
  ///
  /// In zh, this message translates to:
  /// **'正在加载{title}'**
  String loadingTrack(String title);

  /// No description provided for @unavailableTrack.
  ///
  /// In zh, this message translates to:
  /// **'{title}暂不可播放'**
  String unavailableTrack(String title);

  /// No description provided for @modeSequence.
  ///
  /// In zh, this message translates to:
  /// **'顺序播放'**
  String get modeSequence;

  /// No description provided for @modeShuffle.
  ///
  /// In zh, this message translates to:
  /// **'随机播放'**
  String get modeShuffle;

  /// No description provided for @modeList.
  ///
  /// In zh, this message translates to:
  /// **'列表循环'**
  String get modeList;

  /// No description provided for @modeOne.
  ///
  /// In zh, this message translates to:
  /// **'单曲循环'**
  String get modeOne;

  /// No description provided for @playbackMode.
  ///
  /// In zh, this message translates to:
  /// **'播放模式：{label}，点击切换'**
  String playbackMode(String label);

  /// No description provided for @favoriteTrack.
  ///
  /// In zh, this message translates to:
  /// **'收藏{title}'**
  String favoriteTrack(String title);

  /// No description provided for @unfavoriteTrack.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏{title}'**
  String unfavoriteTrack(String title);

  /// No description provided for @favoriteStateOn.
  ///
  /// In zh, this message translates to:
  /// **'已收藏{title}，已收藏，点按取消'**
  String favoriteStateOn(String title);

  /// No description provided for @favoriteStateOff.
  ///
  /// In zh, this message translates to:
  /// **'未收藏{title}，未收藏，点按收藏'**
  String favoriteStateOff(String title);

  /// No description provided for @moreTrackActions.
  ///
  /// In zh, this message translates to:
  /// **'更多歌曲操作'**
  String get moreTrackActions;

  /// No description provided for @trackInfo.
  ///
  /// In zh, this message translates to:
  /// **'歌曲信息'**
  String get trackInfo;

  /// No description provided for @addToPlaylist.
  ///
  /// In zh, this message translates to:
  /// **'加入歌单'**
  String get addToPlaylist;

  /// No description provided for @newPlaylist.
  ///
  /// In zh, this message translates to:
  /// **'新建歌单'**
  String get newPlaylist;

  /// No description provided for @playlistName.
  ///
  /// In zh, this message translates to:
  /// **'歌单名称'**
  String get playlistName;

  /// No description provided for @create.
  ///
  /// In zh, this message translates to:
  /// **'创建'**
  String get create;

  /// No description provided for @addedToPlaylist.
  ///
  /// In zh, this message translates to:
  /// **'已加入歌单《{name}》'**
  String addedToPlaylist(String name);

  /// No description provided for @noPlaylists.
  ///
  /// In zh, this message translates to:
  /// **'还没有歌单，先新建一个'**
  String get noPlaylists;

  /// No description provided for @playlistLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'歌单暂时无法读取'**
  String get playlistLoadFailed;

  /// No description provided for @trackInfoUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'歌曲信息暂不可用'**
  String get trackInfoUnavailable;

  /// No description provided for @favorited.
  ///
  /// In zh, this message translates to:
  /// **'已收藏《{title}》'**
  String favorited(String title);

  /// No description provided for @unfavorited.
  ///
  /// In zh, this message translates to:
  /// **'已取消收藏《{title}》'**
  String unfavorited(String title);

  /// No description provided for @undo.
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get undo;

  /// No description provided for @undone.
  ///
  /// In zh, this message translates to:
  /// **'已撤销上一项操作'**
  String get undone;

  /// No description provided for @retry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retry;

  /// No description provided for @loadMore.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get loadMore;

  /// No description provided for @playbackFailed.
  ///
  /// In zh, this message translates to:
  /// **'音频暂时无法播放'**
  String get playbackFailed;

  /// No description provided for @playbackFailedRestoredPaused.
  ///
  /// In zh, this message translates to:
  /// **'起播失败，已恢复上一首并暂停'**
  String get playbackFailedRestoredPaused;

  /// No description provided for @playbackPreparing.
  ///
  /// In zh, this message translates to:
  /// **'正在准备播放器，随后播放所选歌曲'**
  String get playbackPreparing;

  /// No description provided for @deviceLost.
  ///
  /// In zh, this message translates to:
  /// **'输出设备已断开，播放已暂停'**
  String get deviceLost;

  /// No description provided for @resume.
  ///
  /// In zh, this message translates to:
  /// **'继续播放'**
  String get resume;

  /// No description provided for @notificationDenied.
  ///
  /// In zh, this message translates to:
  /// **'通知权限未开启，后台媒体控制可能不可用'**
  String get notificationDenied;

  /// No description provided for @progressLabel.
  ///
  /// In zh, this message translates to:
  /// **'播放进度，{position}，共{duration}'**
  String progressLabel(String position, String duration);

  /// No description provided for @unknownDuration.
  ///
  /// In zh, this message translates to:
  /// **'--:--'**
  String get unknownDuration;

  /// No description provided for @unknownArtist.
  ///
  /// In zh, this message translates to:
  /// **'未知歌手'**
  String get unknownArtist;

  /// No description provided for @album.
  ///
  /// In zh, this message translates to:
  /// **'专辑'**
  String get album;

  /// No description provided for @duration.
  ///
  /// In zh, this message translates to:
  /// **'时长'**
  String get duration;

  /// No description provided for @format.
  ///
  /// In zh, this message translates to:
  /// **'格式'**
  String get format;

  /// No description provided for @availability.
  ///
  /// In zh, this message translates to:
  /// **'可用状态'**
  String get availability;

  /// No description provided for @artistsTitle.
  ///
  /// In zh, this message translates to:
  /// **'歌手'**
  String get artistsTitle;

  /// No description provided for @searchTitle.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索歌曲、歌手或歌单'**
  String get searchHint;

  /// No description provided for @searchInitial.
  ///
  /// In zh, this message translates to:
  /// **'输入关键词开始搜索'**
  String get searchInitial;

  /// No description provided for @searchNoResults.
  ///
  /// In zh, this message translates to:
  /// **'没有找到匹配的内容，试试更短的关键词。'**
  String get searchNoResults;

  /// No description provided for @searchGroupTracks.
  ///
  /// In zh, this message translates to:
  /// **'歌曲'**
  String get searchGroupTracks;

  /// No description provided for @searchGroupArtists.
  ///
  /// In zh, this message translates to:
  /// **'歌手'**
  String get searchGroupArtists;

  /// No description provided for @sortByTitle.
  ///
  /// In zh, this message translates to:
  /// **'按标题'**
  String get sortByTitle;

  /// No description provided for @sortByArtist.
  ///
  /// In zh, this message translates to:
  /// **'按歌手'**
  String get sortByArtist;

  /// No description provided for @sortByDuration.
  ///
  /// In zh, this message translates to:
  /// **'按时长'**
  String get sortByDuration;

  /// No description provided for @sortByRecentlyAdded.
  ///
  /// In zh, this message translates to:
  /// **'按最近添加'**
  String get sortByRecentlyAdded;

  /// No description provided for @sortPanelTitle.
  ///
  /// In zh, this message translates to:
  /// **'排序方式'**
  String get sortPanelTitle;

  /// No description provided for @trackCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 首'**
  String trackCount(int count);

  /// No description provided for @noFilterResults.
  ///
  /// In zh, this message translates to:
  /// **'没有符合当前筛选的歌曲，可以清除筛选。'**
  String get noFilterResults;

  /// No description provided for @mineFavorites.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get mineFavorites;

  /// No description provided for @mineRecent.
  ///
  /// In zh, this message translates to:
  /// **'最近播放'**
  String get mineRecent;

  /// No description provided for @minePlaylists.
  ///
  /// In zh, this message translates to:
  /// **'歌单'**
  String get minePlaylists;

  /// No description provided for @mineSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'把喜欢的留在这里'**
  String get mineSubtitle;

  /// No description provided for @mineRecentToday.
  ///
  /// In zh, this message translates to:
  /// **'今日 {count} 首'**
  String mineRecentToday(int count);

  /// No description provided for @mineArtistCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 位'**
  String mineArtistCount(int count);

  /// No description provided for @minePlaylistSummary.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个 · {tracks} 首'**
  String minePlaylistSummary(int count, int tracks);

  /// No description provided for @mineLatestFavorite.
  ///
  /// In zh, this message translates to:
  /// **'最近收藏：{title}'**
  String mineLatestFavorite(Object title);

  /// No description provided for @mineAlbumCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张'**
  String mineAlbumCount(int count);

  /// No description provided for @distinctTrackCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 首去重歌曲'**
  String distinctTrackCount(int count);

  /// No description provided for @albumsTitle.
  ///
  /// In zh, this message translates to:
  /// **'专辑'**
  String get albumsTitle;

  /// No description provided for @albumsNote.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 张专辑 · 按名称排列，未知专辑置后'**
  String albumsNote(int count);

  /// No description provided for @unknownAlbum.
  ///
  /// In zh, this message translates to:
  /// **'未知专辑'**
  String get unknownAlbum;

  /// No description provided for @favoritesTitle.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get favoritesTitle;

  /// No description provided for @favoritesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有收藏的歌曲。在歌曲菜单里点收藏。'**
  String get favoritesEmpty;

  /// No description provided for @recentTitle.
  ///
  /// In zh, this message translates to:
  /// **'最近播放'**
  String get recentTitle;

  /// No description provided for @recentEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有播放记录。播放一首歌后会出现在这里。'**
  String get recentEmpty;

  /// No description provided for @recentGroupToday.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get recentGroupToday;

  /// No description provided for @recentGroupYesterday.
  ///
  /// In zh, this message translates to:
  /// **'昨天'**
  String get recentGroupYesterday;

  /// No description provided for @recentGroupEarlier.
  ///
  /// In zh, this message translates to:
  /// **'更早'**
  String get recentGroupEarlier;

  /// No description provided for @clearHistory.
  ///
  /// In zh, this message translates to:
  /// **'清空最近播放'**
  String get clearHistory;

  /// No description provided for @clearHistoryConfirm.
  ///
  /// In zh, this message translates to:
  /// **'清空最近播放记录？收藏、歌单和原始文件都不会受影响。'**
  String get clearHistoryConfirm;

  /// No description provided for @historyCleared.
  ///
  /// In zh, this message translates to:
  /// **'已清空最近播放记录'**
  String get historyCleared;

  /// No description provided for @playlistsTitle.
  ///
  /// In zh, this message translates to:
  /// **'歌单'**
  String get playlistsTitle;

  /// No description provided for @playlistsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有歌单。新建一个开始整理。'**
  String get playlistsEmpty;

  /// No description provided for @playlistNew.
  ///
  /// In zh, this message translates to:
  /// **'新建歌单'**
  String get playlistNew;

  /// No description provided for @playlistDetailEmpty.
  ///
  /// In zh, this message translates to:
  /// **'这个歌单还没有歌曲。'**
  String get playlistDetailEmpty;

  /// No description provided for @playlistRename.
  ///
  /// In zh, this message translates to:
  /// **'重命名'**
  String get playlistRename;

  /// No description provided for @playlistRenameTitle.
  ///
  /// In zh, this message translates to:
  /// **'重命名歌单'**
  String get playlistRenameTitle;

  /// No description provided for @playlistDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除歌单'**
  String get playlistDelete;

  /// No description provided for @playlistMoveUp.
  ///
  /// In zh, this message translates to:
  /// **'上移'**
  String get playlistMoveUp;

  /// No description provided for @playlistMoveDown.
  ///
  /// In zh, this message translates to:
  /// **'下移'**
  String get playlistMoveDown;

  /// No description provided for @playlistDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'删除歌单《{name}》？音频文件不会被删除。'**
  String playlistDeleteConfirm(String name);

  /// No description provided for @playlistDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已删除歌单《{name}》'**
  String playlistDeleted(String name);

  /// No description provided for @playlistNameTaken.
  ///
  /// In zh, this message translates to:
  /// **'已有同名歌单，请换一个名称。'**
  String get playlistNameTaken;

  /// No description provided for @playlistLastUsed.
  ///
  /// In zh, this message translates to:
  /// **'最近使用 {time}'**
  String playlistLastUsed(String time);

  /// No description provided for @playlistRemove.
  ///
  /// In zh, this message translates to:
  /// **'移出歌单'**
  String get playlistRemove;

  /// No description provided for @playlistRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已移出歌单'**
  String get playlistRemoved;

  /// No description provided for @playlistPlayAll.
  ///
  /// In zh, this message translates to:
  /// **'播放全部'**
  String get playlistPlayAll;

  /// No description provided for @playlistSortSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存新的顺序'**
  String get playlistSortSaved;

  /// No description provided for @playlistSortFailed.
  ///
  /// In zh, this message translates to:
  /// **'顺序未能保存，已恢复原来的排列。'**
  String get playlistSortFailed;

  /// No description provided for @playNextTrack.
  ///
  /// In zh, this message translates to:
  /// **'下一首播放'**
  String get playNextTrack;

  /// No description provided for @addToQueue.
  ///
  /// In zh, this message translates to:
  /// **'添加到队列'**
  String get addToQueue;

  /// No description provided for @queueNextDone.
  ///
  /// In zh, this message translates to:
  /// **'已设为下一首播放'**
  String get queueNextDone;

  /// No description provided for @queueAppendDone.
  ///
  /// In zh, this message translates to:
  /// **'已添加到队列'**
  String get queueAppendDone;

  /// No description provided for @multiSelectTitle.
  ///
  /// In zh, this message translates to:
  /// **'已选择 {count} 首'**
  String multiSelectTitle(int count);

  /// No description provided for @selectAll.
  ///
  /// In zh, this message translates to:
  /// **'全选'**
  String get selectAll;

  /// No description provided for @exitMultiSelect.
  ///
  /// In zh, this message translates to:
  /// **'退出多选'**
  String get exitMultiSelect;

  /// No description provided for @selectTrack.
  ///
  /// In zh, this message translates to:
  /// **'选择'**
  String get selectTrack;

  /// No description provided for @batchAddToPlaylist.
  ///
  /// In zh, this message translates to:
  /// **'批量加入歌单'**
  String get batchAddToPlaylist;

  /// No description provided for @batchPartialResult.
  ///
  /// In zh, this message translates to:
  /// **'成功 {done} 项，跳过 {skipped} 项'**
  String batchPartialResult(int done, int skipped);

  /// No description provided for @sourcesTitle.
  ///
  /// In zh, this message translates to:
  /// **'音乐来源'**
  String get sourcesTitle;

  /// No description provided for @sourcesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有可播放的来源。可以重新扫描或手动添加文件。'**
  String get sourcesEmpty;

  /// No description provided for @sourcesRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get sourcesRefresh;

  /// No description provided for @sourcesAddFiles.
  ///
  /// In zh, this message translates to:
  /// **'添加文件'**
  String get sourcesAddFiles;

  /// No description provided for @sourcesAddDirectory.
  ///
  /// In zh, this message translates to:
  /// **'添加目录'**
  String get sourcesAddDirectory;

  /// No description provided for @sourcesRemove.
  ///
  /// In zh, this message translates to:
  /// **'移除来源'**
  String get sourcesRemove;

  /// No description provided for @sourcesRemoveConfirm.
  ///
  /// In zh, this message translates to:
  /// **'移除《{name}》？只移除来源记录，磁盘文件和你的收藏、歌单都会保留。'**
  String sourcesRemoveConfirm(String name);

  /// No description provided for @sourcesRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已移除来源，相关歌曲保留为不可播放'**
  String get sourcesRemoved;

  /// No description provided for @sourcesStatusOnline.
  ///
  /// In zh, this message translates to:
  /// **'在线'**
  String get sourcesStatusOnline;

  /// No description provided for @sourcesStatusOffline.
  ///
  /// In zh, this message translates to:
  /// **'已离线'**
  String get sourcesStatusOffline;

  /// No description provided for @sourcesStatusRevoked.
  ///
  /// In zh, this message translates to:
  /// **'授权已撤销'**
  String get sourcesStatusRevoked;

  /// No description provided for @sourcesStatusRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已移除'**
  String get sourcesStatusRemoved;

  /// No description provided for @sourcesStatusPartial.
  ///
  /// In zh, this message translates to:
  /// **'部分文件不可用'**
  String get sourcesStatusPartial;

  /// No description provided for @sourcesFailures.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个文件未能导入'**
  String sourcesFailures(int count);

  /// No description provided for @trackSourceLabel.
  ///
  /// In zh, this message translates to:
  /// **'来源'**
  String get trackSourceLabel;

  /// No description provided for @trackPathLabel.
  ///
  /// In zh, this message translates to:
  /// **'路径'**
  String get trackPathLabel;

  /// No description provided for @trackViewSources.
  ///
  /// In zh, this message translates to:
  /// **'查看来源与重连'**
  String get trackViewSources;

  /// No description provided for @trackFormatUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get trackFormatUnknown;

  /// No description provided for @availabilityOffline.
  ///
  /// In zh, this message translates to:
  /// **'来源已离线'**
  String get availabilityOffline;

  /// No description provided for @availabilityRevoked.
  ///
  /// In zh, this message translates to:
  /// **'授权已撤销'**
  String get availabilityRevoked;

  /// No description provided for @availabilityAvailable.
  ///
  /// In zh, this message translates to:
  /// **'可播放'**
  String get availabilityAvailable;

  /// No description provided for @availabilityPending.
  ///
  /// In zh, this message translates to:
  /// **'正在核对'**
  String get availabilityPending;

  /// No description provided for @availabilityRemoved.
  ///
  /// In zh, this message translates to:
  /// **'来源已移除'**
  String get availabilityRemoved;

  /// No description provided for @confirm.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get confirm;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @undoAvailable.
  ///
  /// In zh, this message translates to:
  /// **'撤销上一步操作'**
  String get undoAvailable;

  /// No description provided for @collectionCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个'**
  String collectionCount(int count);

  /// No description provided for @queueUndoUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'队列已变化，无法撤销这一步'**
  String get queueUndoUnavailable;

  /// No description provided for @playlistNameEmpty.
  ///
  /// In zh, this message translates to:
  /// **'新歌单名不能为空'**
  String get playlistNameEmpty;

  /// No description provided for @favoriteFailed.
  ///
  /// In zh, this message translates to:
  /// **'收藏没有保存，请重试'**
  String get favoriteFailed;

  /// No description provided for @queueEditFailed.
  ///
  /// In zh, this message translates to:
  /// **'队列没有更新，请重试'**
  String get queueEditFailed;

  /// No description provided for @batchResult.
  ///
  /// In zh, this message translates to:
  /// **'成功 {changed} 项，未变 {unchanged} 项，失败 {failed} 项'**
  String batchResult(int changed, int unchanged, int failed);

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @playlistSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索歌单'**
  String get playlistSearchHint;

  /// No description provided for @playlistAlreadyContains.
  ///
  /// In zh, this message translates to:
  /// **'歌单里已有这首歌，可再次添加'**
  String get playlistAlreadyContains;

  /// No description provided for @addedToPlaylistCount.
  ///
  /// In zh, this message translates to:
  /// **'已加入《{name}》，共 {count} 首'**
  String addedToPlaylistCount(Object count, Object name);

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settingsTitle;

  /// No description provided for @settingsPersonalizationGroup.
  ///
  /// In zh, this message translates to:
  /// **'个性化与语言'**
  String get settingsPersonalizationGroup;

  /// No description provided for @settingsDataGroup.
  ///
  /// In zh, this message translates to:
  /// **'数据与备份'**
  String get settingsDataGroup;

  /// No description provided for @settingsAboutGroup.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get settingsAboutGroup;

  /// No description provided for @settingsPlaybackGroup.
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get settingsPlaybackGroup;

  /// No description provided for @languageTitle.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get languageSystem;

  /// No description provided for @languageCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前：{name}'**
  String languageCurrent(Object name);

  /// No description provided for @crossfadeTitle.
  ///
  /// In zh, this message translates to:
  /// **'歌曲淡入淡出'**
  String get crossfadeTitle;

  /// No description provided for @crossfadeNote.
  ///
  /// In zh, this message translates to:
  /// **'起播时淡入、暂停时淡出'**
  String get crossfadeNote;

  /// No description provided for @crossfadeSeconds.
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒'**
  String crossfadeSeconds(Object seconds);

  /// No description provided for @crossfadeDecrease.
  ///
  /// In zh, this message translates to:
  /// **'减少淡入淡出时长'**
  String get crossfadeDecrease;

  /// No description provided for @crossfadeIncrease.
  ///
  /// In zh, this message translates to:
  /// **'增加淡入淡出时长'**
  String get crossfadeIncrease;

  /// No description provided for @appearanceTitle.
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get appearanceTitle;

  /// No description provided for @appearanceNote.
  ///
  /// In zh, this message translates to:
  /// **'浅色主题，跟随系统显示设置'**
  String get appearanceNote;

  /// No description provided for @backupRestoreTitle.
  ///
  /// In zh, this message translates to:
  /// **'本地备份与恢复'**
  String get backupRestoreTitle;

  /// No description provided for @playlistItemsLabel.
  ///
  /// In zh, this message translates to:
  /// **'歌单条目'**
  String get playlistItemsLabel;

  /// No description provided for @backupRestoreNote.
  ///
  /// In zh, this message translates to:
  /// **'收藏、歌单、最近和设置'**
  String get backupRestoreNote;

  /// No description provided for @aboutTitle.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get aboutTitle;

  /// No description provided for @aboutNote.
  ///
  /// In zh, this message translates to:
  /// **'版本、许可与隐私'**
  String get aboutNote;

  /// No description provided for @thirdPartyLicenses.
  ///
  /// In zh, this message translates to:
  /// **'第三方许可'**
  String get thirdPartyLicenses;

  /// No description provided for @privacyNote.
  ///
  /// In zh, this message translates to:
  /// **'全部数据保存在本机，不上传曲库，不修改原始音频。'**
  String get privacyNote;

  /// No description provided for @backupTitle.
  ///
  /// In zh, this message translates to:
  /// **'本地备份'**
  String get backupTitle;

  /// No description provided for @backupExport.
  ///
  /// In zh, this message translates to:
  /// **'导出备份'**
  String get backupExport;

  /// No description provided for @backupExporting.
  ///
  /// In zh, this message translates to:
  /// **'正在导出…'**
  String get backupExporting;

  /// No description provided for @backupExported.
  ///
  /// In zh, this message translates to:
  /// **'已导出备份'**
  String get backupExported;

  /// No description provided for @backupCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get backupCancelled;

  /// No description provided for @backupFailed.
  ///
  /// In zh, this message translates to:
  /// **'备份失败，请重试'**
  String get backupFailed;

  /// No description provided for @backupIncludes.
  ///
  /// In zh, this message translates to:
  /// **'包含收藏、歌单、最近播放和设置；不含音频、缓存或播放队列。'**
  String get backupIncludes;

  /// No description provided for @restoreTitle.
  ///
  /// In zh, this message translates to:
  /// **'恢复备份'**
  String get restoreTitle;

  /// No description provided for @restorePick.
  ///
  /// In zh, this message translates to:
  /// **'选择备份文件'**
  String get restorePick;

  /// No description provided for @restorePreviewTitle.
  ///
  /// In zh, this message translates to:
  /// **'恢复预览'**
  String get restorePreviewTitle;

  /// No description provided for @restoreConfirm.
  ///
  /// In zh, this message translates to:
  /// **'先备份当前数据并继续'**
  String get restoreConfirm;

  /// No description provided for @restoreWorking.
  ///
  /// In zh, this message translates to:
  /// **'正在恢复…'**
  String get restoreWorking;

  /// No description provided for @restoreSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已恢复，原数据已安全备份'**
  String get restoreSuccess;

  /// No description provided for @restoreFailed.
  ///
  /// In zh, this message translates to:
  /// **'恢复失败，当前数据未改动'**
  String get restoreFailed;

  /// No description provided for @restoreUnresolved.
  ///
  /// In zh, this message translates to:
  /// **'备份引用了当前曲库没有的歌曲，请先扫描或重新连接来源。'**
  String get restoreUnresolved;

  /// No description provided for @restorePendingSources.
  ///
  /// In zh, this message translates to:
  /// **'部分来源需要重新授权'**
  String get restorePendingSources;

  /// No description provided for @restoreHistoryRange.
  ///
  /// In zh, this message translates to:
  /// **'最近播放时间范围'**
  String get restoreHistoryRange;

  /// No description provided for @restoreCounts.
  ///
  /// In zh, this message translates to:
  /// **'将替换：收藏、歌单、最近播放、设置、手动编辑与歌词'**
  String get restoreCounts;

  /// No description provided for @restoreBackupCount.
  ///
  /// In zh, this message translates to:
  /// **'备份 {backup} / 当前 {current}'**
  String restoreBackupCount(int backup, int current);

  /// No description provided for @appVersion.
  ///
  /// In zh, this message translates to:
  /// **'版本 {version}'**
  String appVersion(String version);

  /// No description provided for @backupPickerActive.
  ///
  /// In zh, this message translates to:
  /// **'已有文件选择器打开，请先完成或关闭它'**
  String get backupPickerActive;

  /// No description provided for @backupTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'备份文件过大，无法处理'**
  String get backupTooLarge;

  /// No description provided for @backupIoError.
  ///
  /// In zh, this message translates to:
  /// **'备份读写失败，请检查存储空间与来源权限'**
  String get backupIoError;

  /// No description provided for @backupInvalid.
  ///
  /// In zh, this message translates to:
  /// **'备份文件格式无效或版本不受支持'**
  String get backupInvalid;

  /// No description provided for @backupSafetyFailed.
  ///
  /// In zh, this message translates to:
  /// **'当前数据的安全备份失败，未做任何更改'**
  String get backupSafetyFailed;

  /// No description provided for @restoreSafetyNote.
  ///
  /// In zh, this message translates to:
  /// **'原数据已备份到 {uri}'**
  String restoreSafetyNote(String uri);

  /// No description provided for @restoreConcurrent.
  ///
  /// In zh, this message translates to:
  /// **'恢复期间当前数据发生变化，已取消替换以保护新数据'**
  String get restoreConcurrent;

  /// No description provided for @backupSafetyCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消安全备份，未修改任何数据'**
  String get backupSafetyCancelled;

  /// No description provided for @backupPickerStartFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开系统文件选择器，请检查系统文件管理器'**
  String get backupPickerStartFailed;

  /// No description provided for @currentDataUnchanged.
  ///
  /// In zh, this message translates to:
  /// **'当前数据未改动'**
  String get currentDataUnchanged;

  /// No description provided for @themeModeTitle.
  ///
  /// In zh, this message translates to:
  /// **'主题模式'**
  String get themeModeTitle;

  /// No description provided for @themeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get themeDark;

  /// No description provided for @materialTitle.
  ///
  /// In zh, this message translates to:
  /// **'材质'**
  String get materialTitle;

  /// No description provided for @materialDefault.
  ///
  /// In zh, this message translates to:
  /// **'默认'**
  String get materialDefault;

  /// No description provided for @materialDefaultNote.
  ///
  /// In zh, this message translates to:
  /// **'扁平简洁'**
  String get materialDefaultNote;

  /// No description provided for @materialNeumorphic.
  ///
  /// In zh, this message translates to:
  /// **'拟态'**
  String get materialNeumorphic;

  /// No description provided for @materialNeumorphicNote.
  ///
  /// In zh, this message translates to:
  /// **'柔和立体'**
  String get materialNeumorphicNote;

  /// No description provided for @materialGlass.
  ///
  /// In zh, this message translates to:
  /// **'玻璃'**
  String get materialGlass;

  /// No description provided for @materialGlassNote.
  ///
  /// In zh, this message translates to:
  /// **'半透明毛玻璃'**
  String get materialGlassNote;

  /// No description provided for @accentTitle.
  ///
  /// In zh, this message translates to:
  /// **'配色'**
  String get accentTitle;

  /// No description provided for @accentCeladon.
  ///
  /// In zh, this message translates to:
  /// **'青瓷'**
  String get accentCeladon;

  /// No description provided for @accentForest.
  ///
  /// In zh, this message translates to:
  /// **'森屿'**
  String get accentForest;

  /// No description provided for @accentAmber.
  ///
  /// In zh, this message translates to:
  /// **'琥珀'**
  String get accentAmber;

  /// No description provided for @accentCrimson.
  ///
  /// In zh, this message translates to:
  /// **'绯红'**
  String get accentCrimson;

  /// No description provided for @accentViolet.
  ///
  /// In zh, this message translates to:
  /// **'藤紫'**
  String get accentViolet;

  /// No description provided for @accentWallpaper.
  ///
  /// In zh, this message translates to:
  /// **'跟随壁纸'**
  String get accentWallpaper;

  /// No description provided for @accentWallpaperNote.
  ///
  /// In zh, this message translates to:
  /// **'从当前壁纸提取主色生成主题色'**
  String get accentWallpaperNote;

  /// No description provided for @accentCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前配色：{name} {hex}'**
  String accentCurrent(String hex, String name);

  /// No description provided for @accentWallpaperFallback.
  ///
  /// In zh, this message translates to:
  /// **'读不到壁纸颜色，已回退青玉案'**
  String get accentWallpaperFallback;

  /// No description provided for @aboutLicensesTitle.
  ///
  /// In zh, this message translates to:
  /// **'关于与开源许可'**
  String get aboutLicensesTitle;

  /// No description provided for @mineLoadingSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'正在整理收藏与曲库…'**
  String get mineLoadingSubtitle;

  /// No description provided for @albumSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索本专辑的歌曲'**
  String get albumSearchHint;

  /// No description provided for @clearSelection.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get clearSelection;

  /// No description provided for @exitSelection.
  ///
  /// In zh, this message translates to:
  /// **'退出'**
  String get exitSelection;

  /// No description provided for @batchAddQueue.
  ///
  /// In zh, this message translates to:
  /// **'加入播放列表'**
  String get batchAddQueue;

  /// No description provided for @addedToQueueFeedback.
  ///
  /// In zh, this message translates to:
  /// **'{count} 首歌曲已加入当前播放队列'**
  String addedToQueueFeedback(int count);

  /// No description provided for @settingsSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'设置保存失败，请重试'**
  String get settingsSaveFailed;

  /// No description provided for @editTrack.
  ///
  /// In zh, this message translates to:
  /// **'编辑歌曲'**
  String get editTrack;

  /// No description provided for @basicInfoSection.
  ///
  /// In zh, this message translates to:
  /// **'基本信息'**
  String get basicInfoSection;

  /// No description provided for @trackTitleLabel.
  ///
  /// In zh, this message translates to:
  /// **'歌曲名称'**
  String get trackTitleLabel;

  /// No description provided for @trackTitleRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入歌曲名称'**
  String get trackTitleRequired;

  /// No description provided for @trackArtistLabel.
  ///
  /// In zh, this message translates to:
  /// **'歌手'**
  String get trackArtistLabel;

  /// No description provided for @restoreTagArtist.
  ///
  /// In zh, this message translates to:
  /// **'恢复标签歌手'**
  String get restoreTagArtist;

  /// No description provided for @trackAlbumLabel.
  ///
  /// In zh, this message translates to:
  /// **'专辑'**
  String get trackAlbumLabel;

  /// No description provided for @trackEditNote.
  ///
  /// In zh, this message translates to:
  /// **'修改仅保存在本机曲库，重扫后依然保留，不会改写原始音频文件。'**
  String get trackEditNote;

  /// No description provided for @lyricsSection.
  ///
  /// In zh, this message translates to:
  /// **'歌词'**
  String get lyricsSection;

  /// No description provided for @lyricsInputLabel.
  ///
  /// In zh, this message translates to:
  /// **'歌词文本'**
  String get lyricsInputLabel;

  /// No description provided for @lyricsInputHint.
  ///
  /// In zh, this message translates to:
  /// **'支持粘贴纯文本或 LRC 时间轴歌词，也可以从本地选择文件。'**
  String get lyricsInputHint;

  /// No description provided for @pickLyricsFile.
  ///
  /// In zh, this message translates to:
  /// **'选择歌词文件'**
  String get pickLyricsFile;

  /// No description provided for @clearLyrics.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get clearLyrics;

  /// No description provided for @lyricsTextStats.
  ///
  /// In zh, this message translates to:
  /// **'{lines} 行 · {chars} 字'**
  String lyricsTextStats(int lines, int chars);

  /// No description provided for @lrcLyricsLabel.
  ///
  /// In zh, this message translates to:
  /// **'LRC 时间轴'**
  String get lrcLyricsLabel;

  /// No description provided for @plainLyricsLabel.
  ///
  /// In zh, this message translates to:
  /// **'纯文本歌词'**
  String get plainLyricsLabel;

  /// No description provided for @lyricsSourceFile.
  ///
  /// In zh, this message translates to:
  /// **'本地歌词文件'**
  String get lyricsSourceFile;

  /// No description provided for @lyricsSourcePaste.
  ///
  /// In zh, this message translates to:
  /// **'手动编辑'**
  String get lyricsSourcePaste;

  /// No description provided for @lyricsEmptyPreview.
  ///
  /// In zh, this message translates to:
  /// **'暂无歌词，添加后可在本页预览。'**
  String get lyricsEmptyPreview;

  /// No description provided for @addLyrics.
  ///
  /// In zh, this message translates to:
  /// **'添加歌词'**
  String get addLyrics;

  /// No description provided for @lyricsImportFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取该歌词文件。请选择不超过 2 MB 的 .lrc 或 .txt 文本文件。'**
  String get lyricsImportFailed;

  /// No description provided for @musicInfoSection.
  ///
  /// In zh, this message translates to:
  /// **'音乐信息'**
  String get musicInfoSection;

  /// No description provided for @fileAndSourceSection.
  ///
  /// In zh, this message translates to:
  /// **'文件与来源'**
  String get fileAndSourceSection;

  /// No description provided for @sheetDragHandleLabel.
  ///
  /// In zh, this message translates to:
  /// **'向下拖动或点按关闭面板'**
  String get sheetDragHandleLabel;

  /// No description provided for @processing.
  ///
  /// In zh, this message translates to:
  /// **'处理中…'**
  String get processing;

  /// No description provided for @trackEditSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请检查输入后重试'**
  String get trackEditSaveFailed;

  /// No description provided for @editShort.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get editShort;

  /// No description provided for @searchScopeAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get searchScopeAll;

  /// No description provided for @multiSelectChip.
  ///
  /// In zh, this message translates to:
  /// **'多选'**
  String get multiSelectChip;

  /// No description provided for @searchNoResultsFor.
  ///
  /// In zh, this message translates to:
  /// **'没有找到「{query}」'**
  String searchNoResultsFor(String query);

  /// No description provided for @searchNoResultsHint.
  ///
  /// In zh, this message translates to:
  /// **'试试歌名、歌手或歌单的其他写法。'**
  String get searchNoResultsHint;

  /// No description provided for @clearSearch.
  ///
  /// In zh, this message translates to:
  /// **'清除搜索'**
  String get clearSearch;

  /// No description provided for @backToLibrary.
  ///
  /// In zh, this message translates to:
  /// **'返回音乐库'**
  String get backToLibrary;

  /// No description provided for @artistsNote.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 位歌手 · 按名称排列，未知歌手置后'**
  String artistsNote(int count);

  /// No description provided for @libraryTitle.
  ///
  /// In zh, this message translates to:
  /// **'所有音乐'**
  String get libraryTitle;

  /// No description provided for @playlistCreateFirst.
  ///
  /// In zh, this message translates to:
  /// **'新建第一个歌单'**
  String get playlistCreateFirst;

  /// No description provided for @playlistEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'把喜欢的歌曲收进歌单，随时按你的顺序播放。'**
  String get playlistEmptyHint;

  /// No description provided for @playlistAddSongs.
  ///
  /// In zh, this message translates to:
  /// **'添加歌曲'**
  String get playlistAddSongs;

  /// No description provided for @playlistSearchSongsHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索本歌单的歌曲'**
  String get playlistSearchSongsHint;

  /// No description provided for @playlistSearchNoResults.
  ///
  /// In zh, this message translates to:
  /// **'本歌单没有匹配的歌曲'**
  String get playlistSearchNoResults;

  /// No description provided for @playlistMoreActions.
  ///
  /// In zh, this message translates to:
  /// **'歌单操作'**
  String get playlistMoreActions;

  /// No description provided for @languageChinese.
  ///
  /// In zh, this message translates to:
  /// **'中文'**
  String get languageChinese;

  /// No description provided for @languageCurrentSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统（当前为{name}）'**
  String languageCurrentSystem(String name);

  /// No description provided for @settingsPlaybackNote.
  ///
  /// In zh, this message translates to:
  /// **'过渡 · {name}'**
  String settingsPlaybackNote(String name);

  /// No description provided for @settingsPlaybackNoteLyrics.
  ///
  /// In zh, this message translates to:
  /// **'过渡 · {name} · 自动歌词开（待接入）'**
  String settingsPlaybackNoteLyrics(String name);

  /// No description provided for @accentZhuxian.
  ///
  /// In zh, this message translates to:
  /// **'朱弦'**
  String get accentZhuxian;

  /// No description provided for @accentXinghua.
  ///
  /// In zh, this message translates to:
  /// **'杏花天'**
  String get accentXinghua;

  /// No description provided for @accentHuangying.
  ///
  /// In zh, this message translates to:
  /// **'黄莺儿'**
  String get accentHuangying;

  /// No description provided for @accentLvyao.
  ///
  /// In zh, this message translates to:
  /// **'绿腰'**
  String get accentLvyao;

  /// No description provided for @accentQingyu.
  ///
  /// In zh, this message translates to:
  /// **'青玉案'**
  String get accentQingyu;

  /// No description provided for @accentCanglang.
  ///
  /// In zh, this message translates to:
  /// **'沧浪'**
  String get accentCanglang;

  /// No description provided for @accentZizhu.
  ///
  /// In zh, this message translates to:
  /// **'紫竹调'**
  String get accentZizhu;

  /// No description provided for @accentCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get accentCustom;

  /// No description provided for @playbackTitle.
  ///
  /// In zh, this message translates to:
  /// **'播放体验'**
  String get playbackTitle;

  /// No description provided for @playbackGeneralGroup.
  ///
  /// In zh, this message translates to:
  /// **'通用'**
  String get playbackGeneralGroup;

  /// No description provided for @playbackTransitionGroup.
  ///
  /// In zh, this message translates to:
  /// **'歌曲过渡效果'**
  String get playbackTransitionGroup;

  /// No description provided for @playbackSoundGroup.
  ///
  /// In zh, this message translates to:
  /// **'音效'**
  String get playbackSoundGroup;

  /// No description provided for @autoPlayTitle.
  ///
  /// In zh, this message translates to:
  /// **'打开应用后自动播放'**
  String get autoPlayTitle;

  /// No description provided for @autoPlayNote.
  ///
  /// In zh, this message translates to:
  /// **'恢复上次的歌曲并继续播放'**
  String get autoPlayNote;

  /// No description provided for @skipErrorsTitle.
  ///
  /// In zh, this message translates to:
  /// **'自动跳过错误音乐'**
  String get skipErrorsTitle;

  /// No description provided for @skipErrorsNote.
  ///
  /// In zh, this message translates to:
  /// **'无法播放时自动切到下一首'**
  String get skipErrorsNote;

  /// No description provided for @autoLyricsTitle.
  ///
  /// In zh, this message translates to:
  /// **'允许自动获取歌词'**
  String get autoLyricsTitle;

  /// No description provided for @autoLyricsNote.
  ///
  /// In zh, this message translates to:
  /// **'没有本地歌词时联网获取并缓存（获取服务待接入）'**
  String get autoLyricsNote;

  /// No description provided for @lyricsServiceUrl.
  ///
  /// In zh, this message translates to:
  /// **'服务地址'**
  String get lyricsServiceUrl;

  /// No description provided for @lyricsToken.
  ///
  /// In zh, this message translates to:
  /// **'令牌'**
  String get lyricsToken;

  /// No description provided for @lyricsTokenHint.
  ///
  /// In zh, this message translates to:
  /// **'只保存在本机，不随备份导出'**
  String get lyricsTokenHint;

  /// No description provided for @transitionRhythm.
  ///
  /// In zh, this message translates to:
  /// **'节奏融合'**
  String get transitionRhythm;

  /// No description provided for @transitionNatural.
  ///
  /// In zh, this message translates to:
  /// **'自然衔接'**
  String get transitionNatural;

  /// No description provided for @transitionCrossfade.
  ///
  /// In zh, this message translates to:
  /// **'淡入淡出'**
  String get transitionCrossfade;

  /// No description provided for @transitionGapless.
  ///
  /// In zh, this message translates to:
  /// **'无缝播放'**
  String get transitionGapless;

  /// No description provided for @transitionOff.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get transitionOff;

  /// No description provided for @transitionRhythmNote.
  ///
  /// In zh, this message translates to:
  /// **'按节拍对齐两首歌，交叠过渡（难做，待拍板，暂未生效）'**
  String get transitionRhythmNote;

  /// No description provided for @transitionPendingBadge.
  ///
  /// In zh, this message translates to:
  /// **'待接入'**
  String get transitionPendingBadge;

  /// No description provided for @transitionNaturalNote.
  ///
  /// In zh, this message translates to:
  /// **'分析每首歌首尾的音量，智能找衔接点（引擎待接入）'**
  String get transitionNaturalNote;

  /// No description provided for @transitionCrossfadeNote.
  ///
  /// In zh, this message translates to:
  /// **'上一首渐出、下一首渐入，固定时长交叠（引擎待接入）'**
  String get transitionCrossfadeNote;

  /// No description provided for @transitionGaplessNote.
  ///
  /// In zh, this message translates to:
  /// **'去掉歌曲之间的间隔，连续播放（引擎待接入）'**
  String get transitionGaplessNote;

  /// No description provided for @transitionOffNote.
  ///
  /// In zh, this message translates to:
  /// **'一首播完，直接切到下一首'**
  String get transitionOffNote;

  /// No description provided for @transitionSecondsLabel.
  ///
  /// In zh, this message translates to:
  /// **'交叠时长'**
  String get transitionSecondsLabel;

  /// No description provided for @transitionMaxSecondsLabel.
  ///
  /// In zh, this message translates to:
  /// **'最长交叠'**
  String get transitionMaxSecondsLabel;

  /// No description provided for @playFadeTitle.
  ///
  /// In zh, this message translates to:
  /// **'播放淡入淡出'**
  String get playFadeTitle;

  /// No description provided for @playFadeNote.
  ///
  /// In zh, this message translates to:
  /// **'点播放渐入，点暂停渐出'**
  String get playFadeNote;

  /// No description provided for @vinylNoiseTitle.
  ///
  /// In zh, this message translates to:
  /// **'唱片底噪'**
  String get vinylNoiseTitle;

  /// No description provided for @vinylNoiseNote.
  ///
  /// In zh, this message translates to:
  /// **'黑胶的沙沙声。播放时叠加黑胶底噪（噪声源待定，暂未生效）'**
  String get vinylNoiseNote;

  /// No description provided for @vinylNoiseWeak.
  ///
  /// In zh, this message translates to:
  /// **'微弱'**
  String get vinylNoiseWeak;

  /// No description provided for @vinylNoiseMedium.
  ///
  /// In zh, this message translates to:
  /// **'适中'**
  String get vinylNoiseMedium;

  /// No description provided for @vinylNoiseRich.
  ///
  /// In zh, this message translates to:
  /// **'浓郁'**
  String get vinylNoiseRich;

  /// No description provided for @vinylNoiseValue.
  ///
  /// In zh, this message translates to:
  /// **'{level} · {percent}%'**
  String vinylNoiseValue(String level, int percent);

  /// No description provided for @secondsValue.
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒'**
  String secondsValue(String seconds);

  /// No description provided for @playingFrom.
  ///
  /// In zh, this message translates to:
  /// **'播放自'**
  String get playingFrom;

  /// No description provided for @sourceMyLibrary.
  ///
  /// In zh, this message translates to:
  /// **'我的音乐库'**
  String get sourceMyLibrary;

  /// No description provided for @sourceSearchResults.
  ///
  /// In zh, this message translates to:
  /// **'搜索结果'**
  String get sourceSearchResults;

  /// No description provided for @currentPlaylist.
  ///
  /// In zh, this message translates to:
  /// **'当前播放列表'**
  String get currentPlaylist;

  /// No description provided for @currentPlaylistCount.
  ///
  /// In zh, this message translates to:
  /// **'当前播放列表 · {count} 首'**
  String currentPlaylistCount(int count);

  /// No description provided for @removeFromQueue.
  ///
  /// In zh, this message translates to:
  /// **'从播放列表移除{title}'**
  String removeFromQueue(String title);

  /// No description provided for @back.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get back;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
