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
