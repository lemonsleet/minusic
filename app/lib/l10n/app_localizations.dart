import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('zh')];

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

  /// No description provided for @playbackFailed.
  ///
  /// In zh, this message translates to:
  /// **'音频暂时无法播放'**
  String get playbackFailed;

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

  /// No description provided for @unknownGenre.
  ///
  /// In zh, this message translates to:
  /// **'未分类'**
  String get unknownGenre;

  /// No description provided for @album.
  ///
  /// In zh, this message translates to:
  /// **'专辑'**
  String get album;

  /// No description provided for @genres.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get genres;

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
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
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
