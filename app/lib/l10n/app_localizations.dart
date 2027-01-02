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

  /// No description provided for @rippleSettings.
  ///
  /// In en, this message translates to:
  /// **'Ripple settings'**
  String get rippleSettings;

  /// No description provided for @rippleReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get rippleReset;

  /// No description provided for @rippleEdge.
  ///
  /// In en, this message translates to:
  /// **'Edge range'**
  String get rippleEdge;

  /// No description provided for @rippleRefraction.
  ///
  /// In en, this message translates to:
  /// **'Refraction'**
  String get rippleRefraction;

  /// No description provided for @rippleSpeed.
  ///
  /// In en, this message translates to:
  /// **'Wave speed'**
  String get rippleSpeed;

  /// No description provided for @rippleRhythm.
  ///
  /// In en, this message translates to:
  /// **'Beat response'**
  String get rippleRhythm;

  /// No description provided for @rippleGlow.
  ///
  /// In en, this message translates to:
  /// **'Glow'**
  String get rippleGlow;

  /// No description provided for @rippleDensity.
  ///
  /// In en, this message translates to:
  /// **'Spark density'**
  String get rippleDensity;

  /// No description provided for @rippleBrightness.
  ///
  /// In en, this message translates to:
  /// **'Spark light'**
  String get rippleBrightness;

  /// No description provided for @rippleStreak.
  ///
  /// In en, this message translates to:
  /// **'Gold streaks'**
  String get rippleStreak;

  /// No description provided for @rippleIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle speed'**
  String get rippleIdle;

  /// No description provided for @rippleScale.
  ///
  /// In en, this message translates to:
  /// **'Ring size'**
  String get rippleScale;

  /// No description provided for @rippleError.
  ///
  /// In en, this message translates to:
  /// **'Could not access settings. Try again.'**
  String get rippleError;

  /// Application name
  ///
  /// In en, this message translates to:
  /// **'minusic'**
  String get appName;

  /// Message shown by the initial engineering shell
  ///
  /// In en, this message translates to:
  /// **'App shell is ready'**
  String get appReady;

  /// No description provided for @permissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline music, ready anytime'**
  String get permissionTitle;

  /// No description provided for @permissionExplanation.
  ///
  /// In en, this message translates to:
  /// **'With permission, minusic scans all shared audio on this device. You can also skip it and pick files or folders manually. Your library is never uploaded.'**
  String get permissionExplanation;

  /// No description provided for @allowAudio.
  ///
  /// In en, this message translates to:
  /// **'Allow audio access'**
  String get allowAudio;

  /// No description provided for @openSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get openSystemSettings;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @permissionDeferred.
  ///
  /// In en, this message translates to:
  /// **'System permission skipped for now. You can still add audio manually.'**
  String get permissionDeferred;

  /// No description provided for @manualPickFiles.
  ///
  /// In en, this message translates to:
  /// **'Pick files manually'**
  String get manualPickFiles;

  /// No description provided for @manualPickDirectory.
  ///
  /// In en, this message translates to:
  /// **'Pick a folder'**
  String get manualPickDirectory;

  /// No description provided for @allMusic.
  ///
  /// In en, this message translates to:
  /// **'All music'**
  String get allMusic;

  /// No description provided for @addAction.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addAction;

  /// No description provided for @searchTracksHint.
  ///
  /// In en, this message translates to:
  /// **'Search songs'**
  String get searchTracksHint;

  /// No description provided for @selectAction.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectAction;

  /// No description provided for @transitionDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Transition duration'**
  String get transitionDurationLabel;

  /// No description provided for @allSongs.
  ///
  /// In en, this message translates to:
  /// **'All songs'**
  String get allSongs;

  /// No description provided for @scanProgress.
  ///
  /// In en, this message translates to:
  /// **'{processed} songs processed'**
  String scanProgress(int processed);

  /// No description provided for @scanProgressWithTotal.
  ///
  /// In en, this message translates to:
  /// **'{processed} / {total} songs processed'**
  String scanProgressWithTotal(int processed, int total);

  /// No description provided for @cancelScan.
  ///
  /// In en, this message translates to:
  /// **'Cancel scan'**
  String get cancelScan;

  /// No description provided for @partialFailureSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} files not imported'**
  String partialFailureSummary(int count);

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get viewDetails;

  /// No description provided for @failureDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Import failures'**
  String get failureDetailsTitle;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @scanFailed.
  ///
  /// In en, this message translates to:
  /// **'Scan didn\'t finish. Try again or pick files manually.'**
  String get scanFailed;

  /// No description provided for @libraryReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your library can\'t be read right now. Reopen the app and try again.'**
  String get libraryReadFailed;

  /// No description provided for @emptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'No songs found yet'**
  String get emptyLibrary;

  /// No description provided for @rescan.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get rescan;

  /// No description provided for @retryFailures.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryFailures;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get nowPlaying;

  /// No description provided for @navMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get navMusic;

  /// No description provided for @navMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get navMine;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @previousTrack.
  ///
  /// In en, this message translates to:
  /// **'Previous track'**
  String get previousTrack;

  /// No description provided for @nextTrack.
  ///
  /// In en, this message translates to:
  /// **'Next track'**
  String get nextTrack;

  /// No description provided for @openPlayerFor.
  ///
  /// In en, this message translates to:
  /// **'Now playing, {title}. Tap to open Now Playing'**
  String openPlayerFor(String title);

  /// No description provided for @openPlayerForState.
  ///
  /// In en, this message translates to:
  /// **'Now playing, {title}, {state}. Tap to open Now Playing'**
  String openPlayerForState(String title, String state);

  /// No description provided for @pausedState.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get pausedState;

  /// No description provided for @openPlayerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No song selected. Tap to open Now Playing'**
  String get openPlayerEmpty;

  /// No description provided for @playAllMusic.
  ///
  /// In en, this message translates to:
  /// **'Play all music'**
  String get playAllMusic;

  /// No description provided for @playTrack.
  ///
  /// In en, this message translates to:
  /// **'Play {title}'**
  String playTrack(String title);

  /// No description provided for @pauseTrack.
  ///
  /// In en, this message translates to:
  /// **'Pause {title}'**
  String pauseTrack(String title);

  /// No description provided for @loadingTrack.
  ///
  /// In en, this message translates to:
  /// **'Loading {title}'**
  String loadingTrack(String title);

  /// No description provided for @unavailableTrack.
  ///
  /// In en, this message translates to:
  /// **'{title} can\'t be played right now'**
  String unavailableTrack(String title);

  /// No description provided for @modeSequence.
  ///
  /// In en, this message translates to:
  /// **'Play in order'**
  String get modeSequence;

  /// No description provided for @modeShuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get modeShuffle;

  /// No description provided for @modeList.
  ///
  /// In en, this message translates to:
  /// **'Repeat all'**
  String get modeList;

  /// No description provided for @modeOne.
  ///
  /// In en, this message translates to:
  /// **'Repeat one'**
  String get modeOne;

  /// No description provided for @playbackMode.
  ///
  /// In en, this message translates to:
  /// **'Playback mode: {label}. Tap to change'**
  String playbackMode(String label);

  /// No description provided for @favoriteTrack.
  ///
  /// In en, this message translates to:
  /// **'Favorite {title}'**
  String favoriteTrack(String title);

  /// No description provided for @unfavoriteTrack.
  ///
  /// In en, this message translates to:
  /// **'Remove {title} from favorites'**
  String unfavoriteTrack(String title);

  /// No description provided for @favoriteStateOn.
  ///
  /// In en, this message translates to:
  /// **'{title} is favorited. Tap to remove'**
  String favoriteStateOn(String title);

  /// No description provided for @favoriteStateOff.
  ///
  /// In en, this message translates to:
  /// **'{title} is not favorited. Tap to favorite'**
  String favoriteStateOff(String title);

  /// No description provided for @moreTrackActions.
  ///
  /// In en, this message translates to:
  /// **'More song actions'**
  String get moreTrackActions;

  /// No description provided for @trackInfo.
  ///
  /// In en, this message translates to:
  /// **'Song info'**
  String get trackInfo;

  /// No description provided for @addToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get addToPlaylist;

  /// No description provided for @newPlaylist.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get newPlaylist;

  /// No description provided for @playlistName.
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get playlistName;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @addedToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Added to playlist “{name}”'**
  String addedToPlaylist(String name);

  /// No description provided for @noPlaylists.
  ///
  /// In en, this message translates to:
  /// **'No playlists yet. Create one first'**
  String get noPlaylists;

  /// No description provided for @playlistLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Playlists can\'t be read right now'**
  String get playlistLoadFailed;

  /// No description provided for @trackInfoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Song info isn\'t available right now'**
  String get trackInfoUnavailable;

  /// No description provided for @favorited.
  ///
  /// In en, this message translates to:
  /// **'Favorited “{title}”'**
  String favorited(String title);

  /// No description provided for @unfavorited.
  ///
  /// In en, this message translates to:
  /// **'Removed “{title}” from favorites'**
  String unfavorited(String title);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @undone.
  ///
  /// In en, this message translates to:
  /// **'Undid the last action'**
  String get undone;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @playbackFailed.
  ///
  /// In en, this message translates to:
  /// **'This audio can\'t be played right now'**
  String get playbackFailed;

  /// No description provided for @playbackFailedRestoredPaused.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start playback; restored the previous track, paused'**
  String get playbackFailedRestoredPaused;

  /// No description provided for @manualTrackUnplayablePaused.
  ///
  /// In en, this message translates to:
  /// **'This song can\'t be played; playback paused'**
  String get manualTrackUnplayablePaused;

  /// No description provided for @playbackPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing the player, then playing your song'**
  String get playbackPreparing;

  /// No description provided for @deviceLost.
  ///
  /// In en, this message translates to:
  /// **'Output device disconnected. Playback paused'**
  String get deviceLost;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @notificationDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off, so background media controls may not work'**
  String get notificationDenied;

  /// No description provided for @progressLabel.
  ///
  /// In en, this message translates to:
  /// **'Playback progress, {position} of {duration}'**
  String progressLabel(String position, String duration);

  /// No description provided for @unknownDuration.
  ///
  /// In en, this message translates to:
  /// **'--:--'**
  String get unknownDuration;

  /// No description provided for @unknownArtist.
  ///
  /// In en, this message translates to:
  /// **'Unknown artist'**
  String get unknownArtist;

  /// No description provided for @album.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get album;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @format.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get format;

  /// No description provided for @availability.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get availability;

  /// No description provided for @artistsTitle.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get artistsTitle;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Songs, artists, playlists or albums'**
  String get searchHint;

  /// No description provided for @searchInitial.
  ///
  /// In en, this message translates to:
  /// **'Type to start searching'**
  String get searchInitial;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matches found. Try a shorter keyword.'**
  String get searchNoResults;

  /// No description provided for @searchGroupTracks.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get searchGroupTracks;

  /// No description provided for @searchGroupArtists.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get searchGroupArtists;

  /// No description provided for @sortByTitle.
  ///
  /// In en, this message translates to:
  /// **'By title'**
  String get sortByTitle;

  /// No description provided for @sortByArtist.
  ///
  /// In en, this message translates to:
  /// **'By artist'**
  String get sortByArtist;

  /// No description provided for @sortByDuration.
  ///
  /// In en, this message translates to:
  /// **'By duration'**
  String get sortByDuration;

  /// No description provided for @sortByRecentlyAdded.
  ///
  /// In en, this message translates to:
  /// **'By recently added'**
  String get sortByRecentlyAdded;

  /// No description provided for @sortPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortPanelTitle;

  /// No description provided for @trackCount.
  ///
  /// In en, this message translates to:
  /// **'{count} songs'**
  String trackCount(int count);

  /// No description provided for @noFilterResults.
  ///
  /// In en, this message translates to:
  /// **'No songs match these filters. You can clear them.'**
  String get noFilterResults;

  /// No description provided for @mineFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get mineFavorites;

  /// No description provided for @mineRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently played'**
  String get mineRecent;

  /// No description provided for @minePlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get minePlaylists;

  /// No description provided for @mineSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep what you love here'**
  String get mineSubtitle;

  /// No description provided for @mineRecentToday.
  ///
  /// In en, this message translates to:
  /// **'{count} today'**
  String mineRecentToday(int count);

  /// No description provided for @mineArtistCount.
  ///
  /// In en, this message translates to:
  /// **'{count} artists'**
  String mineArtistCount(int count);

  /// No description provided for @minePlaylistSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} playlists · {tracks} songs'**
  String minePlaylistSummary(int count, int tracks);

  /// No description provided for @mineLatestFavorite.
  ///
  /// In en, this message translates to:
  /// **'Latest favorite: {title}'**
  String mineLatestFavorite(Object title);

  /// No description provided for @mineAlbumCount.
  ///
  /// In en, this message translates to:
  /// **'{count} albums'**
  String mineAlbumCount(int count);

  /// No description provided for @distinctTrackCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unique songs'**
  String distinctTrackCount(int count);

  /// No description provided for @albumsTitle.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get albumsTitle;

  /// No description provided for @albumsNote.
  ///
  /// In en, this message translates to:
  /// **'{count} albums · Sorted by name, unknown album last'**
  String albumsNote(int count);

  /// No description provided for @unknownAlbum.
  ///
  /// In en, this message translates to:
  /// **'Unknown album'**
  String get unknownAlbum;

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesTitle;

  /// No description provided for @favoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No favorite songs yet. Tap Favorite in a song\'s menu.'**
  String get favoritesEmpty;

  /// No description provided for @recentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recently played'**
  String get recentTitle;

  /// No description provided for @recentEmpty.
  ///
  /// In en, this message translates to:
  /// **'No playback history yet. Play a song and it will show up here.'**
  String get recentEmpty;

  /// No description provided for @recentGroupToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get recentGroupToday;

  /// No description provided for @recentGroupYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get recentGroupYesterday;

  /// No description provided for @recentGroupEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get recentGroupEarlier;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear recently played'**
  String get clearHistory;

  /// No description provided for @clearHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear your playback history? Favorites, playlists and original files won\'t be affected.'**
  String get clearHistoryConfirm;

  /// No description provided for @historyCleared.
  ///
  /// In en, this message translates to:
  /// **'Playback history cleared'**
  String get historyCleared;

  /// No description provided for @playlistsTitle.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get playlistsTitle;

  /// No description provided for @playlistsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No playlists yet. Create one to get organized.'**
  String get playlistsEmpty;

  /// No description provided for @playlistNew.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get playlistNew;

  /// No description provided for @playlistDetailEmpty.
  ///
  /// In en, this message translates to:
  /// **'This playlist has no songs yet.'**
  String get playlistDetailEmpty;

  /// No description provided for @playlistRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get playlistRename;

  /// No description provided for @playlistRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename playlist'**
  String get playlistRenameTitle;

  /// No description provided for @playlistDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete playlist'**
  String get playlistDelete;

  /// No description provided for @playlistMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get playlistMoveUp;

  /// No description provided for @playlistMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get playlistMoveDown;

  /// No description provided for @playlistDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete playlist “{name}”? Audio files won\'t be deleted.'**
  String playlistDeleteConfirm(String name);

  /// No description provided for @playlistDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted playlist “{name}”'**
  String playlistDeleted(String name);

  /// No description provided for @playlistNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A playlist with this name already exists. Try another name.'**
  String get playlistNameTaken;

  /// No description provided for @playlistLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used {time}'**
  String playlistLastUsed(String time);

  /// No description provided for @playlistRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from playlist'**
  String get playlistRemove;

  /// No description provided for @playlistRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from playlist'**
  String get playlistRemoved;

  /// No description provided for @playlistPlayAll.
  ///
  /// In en, this message translates to:
  /// **'Play all'**
  String get playlistPlayAll;

  /// No description provided for @playlistSortSaved.
  ///
  /// In en, this message translates to:
  /// **'New order saved'**
  String get playlistSortSaved;

  /// No description provided for @playlistSortFailed.
  ///
  /// In en, this message translates to:
  /// **'The order couldn\'t be saved. The original order was restored.'**
  String get playlistSortFailed;

  /// No description provided for @playNextTrack.
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get playNextTrack;

  /// No description provided for @addToQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get addToQueue;

  /// No description provided for @queueNextDone.
  ///
  /// In en, this message translates to:
  /// **'Set to play next'**
  String get queueNextDone;

  /// No description provided for @queueAppendDone.
  ///
  /// In en, this message translates to:
  /// **'Added to queue'**
  String get queueAppendDone;

  /// No description provided for @multiSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} songs selected'**
  String multiSelectTitle(int count);

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @exitMultiSelect.
  ///
  /// In en, this message translates to:
  /// **'Exit selection'**
  String get exitMultiSelect;

  /// No description provided for @selectTrack.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectTrack;

  /// No description provided for @batchAddToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist in bulk'**
  String get batchAddToPlaylist;

  /// No description provided for @batchPartialResult.
  ///
  /// In en, this message translates to:
  /// **'{done} succeeded, {skipped} skipped'**
  String batchPartialResult(int done, int skipped);

  /// No description provided for @sourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage music'**
  String get sourcesTitle;

  /// No description provided for @manageMusicNote.
  ///
  /// In en, this message translates to:
  /// **'Import folders and filter by duration'**
  String get manageMusicNote;

  /// No description provided for @importManualTitle.
  ///
  /// In en, this message translates to:
  /// **'Manual import'**
  String get importManualTitle;

  /// No description provided for @importFolderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Includes music in subfolders'**
  String get importFolderSubtitle;

  /// No description provided for @folderImportedLabel.
  ///
  /// In en, this message translates to:
  /// **'Selected folder'**
  String get folderImportedLabel;

  /// No description provided for @chooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get chooseFolder;

  /// No description provided for @importFilterGroup.
  ///
  /// In en, this message translates to:
  /// **'Import filter'**
  String get importFilterGroup;

  /// No description provided for @minDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimum duration'**
  String get minDurationLabel;

  /// No description provided for @durationNoFilter.
  ///
  /// In en, this message translates to:
  /// **'No filter'**
  String get durationNoFilter;

  /// No description provided for @durationSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String durationSeconds(int seconds);

  /// No description provided for @durationFilterNote.
  ///
  /// In en, this message translates to:
  /// **'Applies to auto scan, folder import, and individually added audio.'**
  String get durationFilterNote;

  /// No description provided for @filterUnplayableLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter unplayable songs'**
  String get filterUnplayableLabel;

  /// No description provided for @filterUnplayableNote.
  ///
  /// In en, this message translates to:
  /// **'Skip damaged audio or files with unreadable duration'**
  String get filterUnplayableNote;

  /// No description provided for @sourcesAndScanGroup.
  ///
  /// In en, this message translates to:
  /// **'Sources & scanning'**
  String get sourcesAndScanGroup;

  /// No description provided for @mediaStoreConnected.
  ///
  /// In en, this message translates to:
  /// **'MediaStore connected'**
  String get mediaStoreConnected;

  /// No description provided for @mediaStoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'MediaStore not connected'**
  String get mediaStoreUnavailable;

  /// No description provided for @indexedSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} songs indexed'**
  String indexedSummary(int count);

  /// No description provided for @recentScanLabel.
  ///
  /// In en, this message translates to:
  /// **'Last scan: {time}'**
  String recentScanLabel(String time);

  /// No description provided for @neverScanned.
  ///
  /// In en, this message translates to:
  /// **'Never scanned'**
  String get neverScanned;

  /// No description provided for @systemMediaLibrary.
  ///
  /// In en, this message translates to:
  /// **'System media library'**
  String get systemMediaLibrary;

  /// No description provided for @addAudioFilesAlone.
  ///
  /// In en, this message translates to:
  /// **'Add audio files individually'**
  String get addAudioFilesAlone;

  /// No description provided for @pickAudioFilesHint.
  ///
  /// In en, this message translates to:
  /// **'Choose music from this device'**
  String get pickAudioFilesHint;

  /// No description provided for @reconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get reconnect;

  /// No description provided for @failureDetails.
  ///
  /// In en, this message translates to:
  /// **'Failure details'**
  String get failureDetails;

  /// No description provided for @reconnectHint.
  ///
  /// In en, this message translates to:
  /// **'Rescanning only updates file availability. Favorites and playlist references are kept.'**
  String get reconnectHint;

  /// No description provided for @noFailures.
  ///
  /// In en, this message translates to:
  /// **'No import failures recorded'**
  String get noFailures;

  /// No description provided for @importSummary.
  ///
  /// In en, this message translates to:
  /// **'{importable} importable · {filtered} filtered'**
  String importSummary(int importable, int filtered);

  /// No description provided for @importSummaryUnknown.
  ///
  /// In en, this message translates to:
  /// **'{importable} importable · {filtered} filtered · {unknown} unknown duration'**
  String importSummaryUnknown(int importable, int filtered, int unknown);

  /// No description provided for @sourcesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No playable sources yet. Scan again or add files manually.'**
  String get sourcesEmpty;

  /// No description provided for @sourcesRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get sourcesRefresh;

  /// No description provided for @sourcesAddFiles.
  ///
  /// In en, this message translates to:
  /// **'Add files'**
  String get sourcesAddFiles;

  /// No description provided for @sourcesAddDirectory.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get sourcesAddDirectory;

  /// No description provided for @sourcesRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove source'**
  String get sourcesRemove;

  /// No description provided for @sourcesRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}”? Only the source record is removed. Files on disk, favorites and playlists are kept.'**
  String sourcesRemoveConfirm(String name);

  /// No description provided for @sourcesRemoved.
  ///
  /// In en, this message translates to:
  /// **'Source removed. Its songs are kept as unplayable'**
  String get sourcesRemoved;

  /// No description provided for @sourcesStatusOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get sourcesStatusOnline;

  /// No description provided for @sourcesStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get sourcesStatusOffline;

  /// No description provided for @sourcesStatusRevoked.
  ///
  /// In en, this message translates to:
  /// **'Permission revoked'**
  String get sourcesStatusRevoked;

  /// No description provided for @sourcesStatusRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get sourcesStatusRemoved;

  /// No description provided for @sourcesStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Some files unavailable'**
  String get sourcesStatusPartial;

  /// No description provided for @sourcesFailures.
  ///
  /// In en, this message translates to:
  /// **'{count} files couldn\'t be imported'**
  String sourcesFailures(int count);

  /// No description provided for @trackSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get trackSourceLabel;

  /// No description provided for @trackPathLabel.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get trackPathLabel;

  /// No description provided for @trackViewSources.
  ///
  /// In en, this message translates to:
  /// **'View sources and reconnect'**
  String get trackViewSources;

  /// No description provided for @trackFormatUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get trackFormatUnknown;

  /// No description provided for @availabilityOffline.
  ///
  /// In en, this message translates to:
  /// **'Source offline'**
  String get availabilityOffline;

  /// No description provided for @availabilityRevoked.
  ///
  /// In en, this message translates to:
  /// **'Permission revoked'**
  String get availabilityRevoked;

  /// No description provided for @availabilityAvailable.
  ///
  /// In en, this message translates to:
  /// **'Playable'**
  String get availabilityAvailable;

  /// No description provided for @availabilityPending.
  ///
  /// In en, this message translates to:
  /// **'Checking'**
  String get availabilityPending;

  /// No description provided for @availabilityRemoved.
  ///
  /// In en, this message translates to:
  /// **'Source removed'**
  String get availabilityRemoved;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get confirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @undoAvailable.
  ///
  /// In en, this message translates to:
  /// **'Undo the last action'**
  String get undoAvailable;

  /// No description provided for @collectionCount.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String collectionCount(int count);

  /// No description provided for @queueUndoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The queue has changed, so this can\'t be undone'**
  String get queueUndoUnavailable;

  /// No description provided for @playlistNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Playlist name can\'t be empty'**
  String get playlistNameEmpty;

  /// No description provided for @favoriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Favorite wasn\'t saved. Try again'**
  String get favoriteFailed;

  /// No description provided for @queueEditFailed.
  ///
  /// In en, this message translates to:
  /// **'Queue wasn\'t updated. Try again'**
  String get queueEditFailed;

  /// No description provided for @batchResult.
  ///
  /// In en, this message translates to:
  /// **'{changed} changed, {unchanged} unchanged, {failed} failed'**
  String batchResult(int changed, int unchanged, int failed);

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @playlistSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search playlists'**
  String get playlistSearchHint;

  /// No description provided for @playlistAlreadyContains.
  ///
  /// In en, this message translates to:
  /// **'This song is already in the playlist. You can add it again'**
  String get playlistAlreadyContains;

  /// No description provided for @addedToPlaylistCount.
  ///
  /// In en, this message translates to:
  /// **'Added to “{name}”, {count} songs total'**
  String addedToPlaylistCount(Object count, Object name);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsPersonalizationGroup.
  ///
  /// In en, this message translates to:
  /// **'Personalization & language'**
  String get settingsPersonalizationGroup;

  /// No description provided for @settingsDataGroup.
  ///
  /// In en, this message translates to:
  /// **'Data & backup'**
  String get settingsDataGroup;

  /// No description provided for @settingsAboutGroup.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAboutGroup;

  /// No description provided for @settingsPlaybackGroup.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get settingsPlaybackGroup;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @languageCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current: {name}'**
  String languageCurrent(Object name);

  /// No description provided for @crossfadeTitle.
  ///
  /// In en, this message translates to:
  /// **'Song fade in/out'**
  String get crossfadeTitle;

  /// No description provided for @crossfadeNote.
  ///
  /// In en, this message translates to:
  /// **'Fade in on play, fade out on pause'**
  String get crossfadeNote;

  /// No description provided for @crossfadeSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String crossfadeSeconds(Object seconds);

  /// No description provided for @crossfadeDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease fade duration'**
  String get crossfadeDecrease;

  /// No description provided for @crossfadeIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase fade duration'**
  String get crossfadeIncrease;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @appearanceNote.
  ///
  /// In en, this message translates to:
  /// **'Light theme, follows system display settings'**
  String get appearanceNote;

  /// No description provided for @backupRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Local backup & restore'**
  String get backupRestoreTitle;

  /// No description provided for @playlistItemsLabel.
  ///
  /// In en, this message translates to:
  /// **'Playlist items'**
  String get playlistItemsLabel;

  /// No description provided for @backupRestoreNote.
  ///
  /// In en, this message translates to:
  /// **'Favorites, playlists, recent and settings'**
  String get backupRestoreNote;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutNote.
  ///
  /// In en, this message translates to:
  /// **'Version, licenses and privacy'**
  String get aboutNote;

  /// No description provided for @thirdPartyLicenses.
  ///
  /// In en, this message translates to:
  /// **'Third-party licenses'**
  String get thirdPartyLicenses;

  /// No description provided for @privacyNote.
  ///
  /// In en, this message translates to:
  /// **'All data stays on this device. Your library is never uploaded and original audio is never modified.'**
  String get privacyNote;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Local backup'**
  String get backupTitle;

  /// No description provided for @backupExport.
  ///
  /// In en, this message translates to:
  /// **'Export backup'**
  String get backupExport;

  /// No description provided for @backupExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting…'**
  String get backupExporting;

  /// No description provided for @backupExported.
  ///
  /// In en, this message translates to:
  /// **'Backup exported'**
  String get backupExported;

  /// No description provided for @backupCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get backupCancelled;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed. Try again'**
  String get backupFailed;

  /// No description provided for @backupIncludes.
  ///
  /// In en, this message translates to:
  /// **'Includes favorites, playlists, history and settings. Excludes audio, cache and the playback queue.'**
  String get backupIncludes;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get restoreTitle;

  /// No description provided for @restorePick.
  ///
  /// In en, this message translates to:
  /// **'Pick a backup file'**
  String get restorePick;

  /// No description provided for @restorePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore preview'**
  String get restorePreviewTitle;

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Back up current data and continue'**
  String get restoreConfirm;

  /// No description provided for @restoreWorking.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get restoreWorking;

  /// No description provided for @restoreSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Overwrite current data with this backup?'**
  String get restoreSummaryTitle;

  /// No description provided for @restoreSummaryTime.
  ///
  /// In en, this message translates to:
  /// **'Backup time'**
  String get restoreSummaryTime;

  /// No description provided for @restoreSummaryCount.
  ///
  /// In en, this message translates to:
  /// **'{label}: {current} → {backup}'**
  String restoreSummaryCount(String label, int current, int backup);

  /// No description provided for @restoreSummaryHistorySettings.
  ///
  /// In en, this message translates to:
  /// **'Recent plays and settings will also be replaced'**
  String get restoreSummaryHistorySettings;

  /// No description provided for @restoreSummarySafetyNote.
  ///
  /// In en, this message translates to:
  /// **'A safety backup is exported before overwriting; replacement never starts if it fails.'**
  String get restoreSummarySafetyNote;

  /// No description provided for @restoreSummaryCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep current data'**
  String get restoreSummaryCancel;

  /// No description provided for @restoreSummaryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Back up and restore'**
  String get restoreSummaryConfirm;

  /// No description provided for @restoreRollbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore not completed; rolled back'**
  String get restoreRollbackTitle;

  /// No description provided for @restoreRollbackBody.
  ///
  /// In en, this message translates to:
  /// **'Writing the new data failed. Your previous {playlists} playlists and {favorites} favorites were restored; nothing was lost.'**
  String restoreRollbackBody(int playlists, int favorites);

  /// No description provided for @restoreRollbackNote.
  ///
  /// In en, this message translates to:
  /// **'The safety backup of your current data is preserved. Check the reason and retry or export diagnostics.'**
  String get restoreRollbackNote;

  /// No description provided for @restoreGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get restoreGotIt;

  /// No description provided for @restoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Restored. Your previous data was safely backed up'**
  String get restoreSuccess;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed. Current data is unchanged'**
  String get restoreFailed;

  /// No description provided for @restoreUnresolved.
  ///
  /// In en, this message translates to:
  /// **'The backup references songs not in your current library. Scan or reconnect sources first.'**
  String get restoreUnresolved;

  /// No description provided for @restorePendingSources.
  ///
  /// In en, this message translates to:
  /// **'Some sources need permission again'**
  String get restorePendingSources;

  /// No description provided for @restoreHistoryRange.
  ///
  /// In en, this message translates to:
  /// **'History time range'**
  String get restoreHistoryRange;

  /// No description provided for @restoreCounts.
  ///
  /// In en, this message translates to:
  /// **'Will replace: favorites, playlists, history, settings, manual edits and lyrics'**
  String get restoreCounts;

  /// No description provided for @restoreBackupCount.
  ///
  /// In en, this message translates to:
  /// **'Backup {backup} / Current {current}'**
  String restoreBackupCount(int backup, int current);

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersion(String version);

  /// No description provided for @backupPickerActive.
  ///
  /// In en, this message translates to:
  /// **'A file picker is already open. Finish or close it first'**
  String get backupPickerActive;

  /// No description provided for @backupTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Backup file is too large to process'**
  String get backupTooLarge;

  /// No description provided for @backupIoError.
  ///
  /// In en, this message translates to:
  /// **'Backup read/write failed. Check storage space and source permissions'**
  String get backupIoError;

  /// No description provided for @backupInvalid.
  ///
  /// In en, this message translates to:
  /// **'Backup file format is invalid or the version isn\'t supported'**
  String get backupInvalid;

  /// No description provided for @backupSafetyFailed.
  ///
  /// In en, this message translates to:
  /// **'Safety backup of current data failed. Nothing was changed'**
  String get backupSafetyFailed;

  /// No description provided for @restoreSafetyNote.
  ///
  /// In en, this message translates to:
  /// **'Previous data backed up to {uri}'**
  String restoreSafetyNote(String uri);

  /// No description provided for @restoreConcurrent.
  ///
  /// In en, this message translates to:
  /// **'Current data changed during restore, so replacement was cancelled to protect new data'**
  String get restoreConcurrent;

  /// No description provided for @backupSafetyCancelled.
  ///
  /// In en, this message translates to:
  /// **'Safety backup cancelled. No data was changed'**
  String get backupSafetyCancelled;

  /// No description provided for @backupPickerStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the system file picker. Check your file manager'**
  String get backupPickerStartFailed;

  /// No description provided for @currentDataUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Current data is unchanged'**
  String get currentDataUnchanged;

  /// No description provided for @themeModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme mode'**
  String get themeModeTitle;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @materialTitle.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get materialTitle;

  /// No description provided for @materialDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get materialDefault;

  /// No description provided for @materialDefaultNote.
  ///
  /// In en, this message translates to:
  /// **'Flat and simple'**
  String get materialDefaultNote;

  /// No description provided for @materialNeumorphic.
  ///
  /// In en, this message translates to:
  /// **'Neumorphic'**
  String get materialNeumorphic;

  /// No description provided for @materialNeumorphicNote.
  ///
  /// In en, this message translates to:
  /// **'Soft and raised'**
  String get materialNeumorphicNote;

  /// No description provided for @materialGlass.
  ///
  /// In en, this message translates to:
  /// **'Glass'**
  String get materialGlass;

  /// No description provided for @materialGlassNote.
  ///
  /// In en, this message translates to:
  /// **'Translucent frosted glass'**
  String get materialGlassNote;

  /// No description provided for @accentTitle.
  ///
  /// In en, this message translates to:
  /// **'Palette'**
  String get accentTitle;

  /// No description provided for @accentCeladon.
  ///
  /// In en, this message translates to:
  /// **'Celadon'**
  String get accentCeladon;

  /// No description provided for @accentForest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get accentForest;

  /// No description provided for @accentAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get accentAmber;

  /// No description provided for @accentCrimson.
  ///
  /// In en, this message translates to:
  /// **'Crimson'**
  String get accentCrimson;

  /// No description provided for @accentViolet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get accentViolet;

  /// No description provided for @accentWallpaper.
  ///
  /// In en, this message translates to:
  /// **'Follow wallpaper'**
  String get accentWallpaper;

  /// No description provided for @accentWallpaperNote.
  ///
  /// In en, this message translates to:
  /// **'Generate a theme color from your wallpaper'**
  String get accentWallpaperNote;

  /// No description provided for @accentCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current accent: {name} {hex}'**
  String accentCurrent(String hex, String name);

  /// No description provided for @accentWallpaperFallback.
  ///
  /// In en, this message translates to:
  /// **'Could not read wallpaper color; using Qingyu'**
  String get accentWallpaperFallback;

  /// No description provided for @aboutLicensesTitle.
  ///
  /// In en, this message translates to:
  /// **'About & open-source licenses'**
  String get aboutLicensesTitle;

  /// No description provided for @mineLoadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Organizing favorites and library…'**
  String get mineLoadingSubtitle;

  /// No description provided for @albumSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search songs on this album'**
  String get albumSearchHint;

  /// No description provided for @clearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearSelection;

  /// No description provided for @exitSelection.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exitSelection;

  /// No description provided for @batchAddQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get batchAddQueue;

  /// No description provided for @addedToQueueFeedback.
  ///
  /// In en, this message translates to:
  /// **'Added {count} songs to the playback queue'**
  String addedToQueueFeedback(int count);

  /// No description provided for @settingsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save setting. Please try again.'**
  String get settingsSaveFailed;

  /// No description provided for @editTrack.
  ///
  /// In en, this message translates to:
  /// **'Edit song'**
  String get editTrack;

  /// No description provided for @basicInfoSection.
  ///
  /// In en, this message translates to:
  /// **'Basic information'**
  String get basicInfoSection;

  /// No description provided for @trackTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Song title'**
  String get trackTitleLabel;

  /// No description provided for @trackTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a song title'**
  String get trackTitleRequired;

  /// No description provided for @trackArtistLabel.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get trackArtistLabel;

  /// No description provided for @restoreTagArtist.
  ///
  /// In en, this message translates to:
  /// **'Restore tag artist'**
  String get restoreTagArtist;

  /// No description provided for @trackAlbumLabel.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get trackAlbumLabel;

  /// No description provided for @trackEditNote.
  ///
  /// In en, this message translates to:
  /// **'Changes are saved only in this app\'s library, survive rescans, and never rewrite the original audio file.'**
  String get trackEditNote;

  /// No description provided for @lyricsSection.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get lyricsSection;

  /// No description provided for @lyricsInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Lyrics text'**
  String get lyricsInputLabel;

  /// No description provided for @lyricsInputHint.
  ///
  /// In en, this message translates to:
  /// **'Paste plain text or LRC timestamps, or import a local lyrics file.'**
  String get lyricsInputHint;

  /// No description provided for @pickLyricsFile.
  ///
  /// In en, this message translates to:
  /// **'Choose lyrics file'**
  String get pickLyricsFile;

  /// No description provided for @clearLyrics.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearLyrics;

  /// No description provided for @lyricsTextStats.
  ///
  /// In en, this message translates to:
  /// **'{lines} lines · {chars} chars'**
  String lyricsTextStats(int lines, int chars);

  /// No description provided for @lrcLyricsLabel.
  ///
  /// In en, this message translates to:
  /// **'LRC timed lyrics'**
  String get lrcLyricsLabel;

  /// No description provided for @plainLyricsLabel.
  ///
  /// In en, this message translates to:
  /// **'Plain text lyrics'**
  String get plainLyricsLabel;

  /// No description provided for @lyricsSourceFile.
  ///
  /// In en, this message translates to:
  /// **'Lyrics file'**
  String get lyricsSourceFile;

  /// No description provided for @lyricsSourcePaste.
  ///
  /// In en, this message translates to:
  /// **'Edited manually'**
  String get lyricsSourcePaste;

  /// No description provided for @lyricsEmptyPreview.
  ///
  /// In en, this message translates to:
  /// **'No lyrics yet. Add lyrics to preview them here.'**
  String get lyricsEmptyPreview;

  /// No description provided for @addLyrics.
  ///
  /// In en, this message translates to:
  /// **'Add lyrics'**
  String get addLyrics;

  /// No description provided for @lyricsImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read that file. Choose a .lrc or .txt text file up to 2 MB.'**
  String get lyricsImportFailed;

  /// No description provided for @musicInfoSection.
  ///
  /// In en, this message translates to:
  /// **'Music information'**
  String get musicInfoSection;

  /// No description provided for @fileAndSourceSection.
  ///
  /// In en, this message translates to:
  /// **'File and source'**
  String get fileAndSourceSection;

  /// No description provided for @sheetDragHandleLabel.
  ///
  /// In en, this message translates to:
  /// **'Drag down or tap to close panel'**
  String get sheetDragHandleLabel;

  /// No description provided for @processing.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get processing;

  /// No description provided for @changeTrackCover.
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get changeTrackCover;

  /// No description provided for @coverReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Cannot read cover. Choose an image up to 32 MB.'**
  String get coverReadFailed;

  /// No description provided for @trackEditSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save changes. Check your input and try again.'**
  String get trackEditSaveFailed;

  /// No description provided for @editShort.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editShort;

  /// No description provided for @searchScopeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get searchScopeAll;

  /// No description provided for @multiSelectChip.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get multiSelectChip;

  /// No description provided for @searchNoResultsFor.
  ///
  /// In en, this message translates to:
  /// **'No results for \"{query}\"'**
  String searchNoResultsFor(String query);

  /// No description provided for @searchNoResultsHint.
  ///
  /// In en, this message translates to:
  /// **'Try another spelling of the song title, artist or playlist.'**
  String get searchNoResultsHint;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @backToLibrary.
  ///
  /// In en, this message translates to:
  /// **'Back to music library'**
  String get backToLibrary;

  /// No description provided for @artistsNote.
  ///
  /// In en, this message translates to:
  /// **'{count} artists · Sorted by name, unknown artists last'**
  String artistsNote(int count);

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'All Music'**
  String get libraryTitle;

  /// No description provided for @playlistCreateFirst.
  ///
  /// In en, this message translates to:
  /// **'Create your first playlist'**
  String get playlistCreateFirst;

  /// No description provided for @playlistEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Collect songs you love into a playlist and play them in your own order.'**
  String get playlistEmptyHint;

  /// No description provided for @playlistAddSongs.
  ///
  /// In en, this message translates to:
  /// **'Add songs'**
  String get playlistAddSongs;

  /// No description provided for @playlistSearchSongsHint.
  ///
  /// In en, this message translates to:
  /// **'Search songs in this playlist'**
  String get playlistSearchSongsHint;

  /// No description provided for @playlistSearchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching songs in this playlist'**
  String get playlistSearchNoResults;

  /// No description provided for @playlistMoreActions.
  ///
  /// In en, this message translates to:
  /// **'Playlist actions'**
  String get playlistMoreActions;

  /// No description provided for @languageChinese.
  ///
  /// In en, this message translates to:
  /// **'中文'**
  String get languageChinese;

  /// No description provided for @languageCurrentSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system (currently {name})'**
  String languageCurrentSystem(String name);

  /// No description provided for @settingsPlaybackNote.
  ///
  /// In en, this message translates to:
  /// **'Transition · {name}'**
  String settingsPlaybackNote(String name);

  /// No description provided for @settingsPlaybackNoteLyrics.
  ///
  /// In en, this message translates to:
  /// **'Transition · {name} · Auto lyrics on'**
  String settingsPlaybackNoteLyrics(String name);

  /// No description provided for @accentZhuxian.
  ///
  /// In en, this message translates to:
  /// **'Zhuxian'**
  String get accentZhuxian;

  /// No description provided for @accentXinghua.
  ///
  /// In en, this message translates to:
  /// **'Xinghua'**
  String get accentXinghua;

  /// No description provided for @accentHuangying.
  ///
  /// In en, this message translates to:
  /// **'Huangying'**
  String get accentHuangying;

  /// No description provided for @accentLvyao.
  ///
  /// In en, this message translates to:
  /// **'Lvyao'**
  String get accentLvyao;

  /// No description provided for @accentQingyu.
  ///
  /// In en, this message translates to:
  /// **'Qingyu'**
  String get accentQingyu;

  /// No description provided for @accentCanglang.
  ///
  /// In en, this message translates to:
  /// **'Canglang'**
  String get accentCanglang;

  /// No description provided for @accentZizhu.
  ///
  /// In en, this message translates to:
  /// **'Zizhu'**
  String get accentZizhu;

  /// No description provided for @accentCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get accentCustom;

  /// No description provided for @playbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Playback experience'**
  String get playbackTitle;

  /// No description provided for @playbackGeneralGroup.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get playbackGeneralGroup;

  /// No description provided for @playbackTransitionGroup.
  ///
  /// In en, this message translates to:
  /// **'Song transition'**
  String get playbackTransitionGroup;

  /// No description provided for @playbackSoundGroup.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get playbackSoundGroup;

  /// No description provided for @autoPlayTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-play on launch'**
  String get autoPlayTitle;

  /// No description provided for @autoPlayNote.
  ///
  /// In en, this message translates to:
  /// **'Restore the last song and keep playing'**
  String get autoPlayNote;

  /// No description provided for @skipErrorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Skip unplayable songs'**
  String get skipErrorsTitle;

  /// No description provided for @skipErrorsNote.
  ///
  /// In en, this message translates to:
  /// **'Move to the next song when one cannot play'**
  String get skipErrorsNote;

  /// No description provided for @autoLyricsTitle.
  ///
  /// In en, this message translates to:
  /// **'Fetch lyrics automatically'**
  String get autoLyricsTitle;

  /// No description provided for @autoLyricsNote.
  ///
  /// In en, this message translates to:
  /// **'Fetch and cache lyrics online when none are local'**
  String get autoLyricsNote;

  /// No description provided for @lyricsServiceUrl.
  ///
  /// In en, this message translates to:
  /// **'Service address'**
  String get lyricsServiceUrl;

  /// No description provided for @lyricsToken.
  ///
  /// In en, this message translates to:
  /// **'Token'**
  String get lyricsToken;

  /// No description provided for @lyricsTokenHint.
  ///
  /// In en, this message translates to:
  /// **'Stored only on this device, never in backups'**
  String get lyricsTokenHint;

  /// No description provided for @transitionRhythm.
  ///
  /// In en, this message translates to:
  /// **'Beat blend'**
  String get transitionRhythm;

  /// No description provided for @transitionNatural.
  ///
  /// In en, this message translates to:
  /// **'Natural blend'**
  String get transitionNatural;

  /// No description provided for @transitionCrossfade.
  ///
  /// In en, this message translates to:
  /// **'Crossfade'**
  String get transitionCrossfade;

  /// No description provided for @transitionGapless.
  ///
  /// In en, this message translates to:
  /// **'Gapless'**
  String get transitionGapless;

  /// No description provided for @transitionOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get transitionOff;

  /// No description provided for @transitionRhythmNote.
  ///
  /// In en, this message translates to:
  /// **'Align beats and overlap'**
  String get transitionRhythmNote;

  /// No description provided for @transitionNaturalNote.
  ///
  /// In en, this message translates to:
  /// **'Analyze head/tail volume to find a natural join'**
  String get transitionNaturalNote;

  /// No description provided for @transitionCrossfadeNote.
  ///
  /// In en, this message translates to:
  /// **'Previous fades out, next fades in, fixed overlap'**
  String get transitionCrossfadeNote;

  /// No description provided for @transitionGaplessNote.
  ///
  /// In en, this message translates to:
  /// **'Remove gaps between songs'**
  String get transitionGaplessNote;

  /// No description provided for @transitionOffNote.
  ///
  /// In en, this message translates to:
  /// **'Play to the end, then cut to the next song'**
  String get transitionOffNote;

  /// No description provided for @transitionSecondsLabel.
  ///
  /// In en, this message translates to:
  /// **'Overlap'**
  String get transitionSecondsLabel;

  /// No description provided for @transitionMaxSecondsLabel.
  ///
  /// In en, this message translates to:
  /// **'Max overlap'**
  String get transitionMaxSecondsLabel;

  /// No description provided for @playFadeTitle.
  ///
  /// In en, this message translates to:
  /// **'Play fade in/out'**
  String get playFadeTitle;

  /// No description provided for @playFadeNote.
  ///
  /// In en, this message translates to:
  /// **'Fade in on play, fade out on pause'**
  String get playFadeNote;

  /// No description provided for @vinylNoiseTitle.
  ///
  /// In en, this message translates to:
  /// **'Vinyl noise'**
  String get vinylNoiseTitle;

  /// No description provided for @vinylNoiseNote.
  ///
  /// In en, this message translates to:
  /// **'Vinyl crackle layered while playing'**
  String get vinylNoiseNote;

  /// No description provided for @vinylNoiseWeak.
  ///
  /// In en, this message translates to:
  /// **'Subtle'**
  String get vinylNoiseWeak;

  /// No description provided for @vinylNoiseMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get vinylNoiseMedium;

  /// No description provided for @vinylNoiseRich.
  ///
  /// In en, this message translates to:
  /// **'Rich'**
  String get vinylNoiseRich;

  /// No description provided for @vinylNoiseValue.
  ///
  /// In en, this message translates to:
  /// **'{level} · {percent}%'**
  String vinylNoiseValue(String level, int percent);

  /// No description provided for @secondsValue.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String secondsValue(String seconds);

  /// No description provided for @playingFrom.
  ///
  /// In en, this message translates to:
  /// **'Playing from'**
  String get playingFrom;

  /// No description provided for @sourceMyLibrary.
  ///
  /// In en, this message translates to:
  /// **'My library'**
  String get sourceMyLibrary;

  /// No description provided for @sourceSearchResults.
  ///
  /// In en, this message translates to:
  /// **'Search results'**
  String get sourceSearchResults;

  /// No description provided for @currentPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Current playlist'**
  String get currentPlaylist;

  /// No description provided for @currentPlaylistCount.
  ///
  /// In en, this message translates to:
  /// **'Current playlist · {count} songs'**
  String currentPlaylistCount(int count);

  /// No description provided for @removeFromQueue.
  ///
  /// In en, this message translates to:
  /// **'Remove {title} from playlist'**
  String removeFromQueue(String title);

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// P0 UX batch label: themeModeSystem
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// P0 UX batch label: loadingLibrary
  ///
  /// In en, this message translates to:
  /// **'Loading library…'**
  String get loadingLibrary;

  /// P0 UX batch label: showPassword
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// P0 UX batch label: hidePassword
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// P0 UX batch label: emptyLibraryPlayToast
  ///
  /// In en, this message translates to:
  /// **'No songs in library yet. Scan or import music first.'**
  String get emptyLibraryPlayToast;

  /// P0 UX batch label: searchLibraryEntry
  ///
  /// In en, this message translates to:
  /// **'Songs, artists, playlists or albums'**
  String get searchLibraryEntry;

  /// No description provided for @removeTracksTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {count} tracks from library?'**
  String removeTracksTitle(int count);

  /// No description provided for @removeTracksAction.
  ///
  /// In en, this message translates to:
  /// **'Remove from library'**
  String get removeTracksAction;

  /// No description provided for @removeFilesOption.
  ///
  /// In en, this message translates to:
  /// **'Also delete local audio files'**
  String get removeFilesOption;

  /// No description provided for @removeFilesAction.
  ///
  /// In en, this message translates to:
  /// **'Delete files too'**
  String get removeFilesAction;

  /// No description provided for @removeTracksBody.
  ///
  /// In en, this message translates to:
  /// **'Tracks will also leave favorites, playlists, history and the queue. Files stay on the device and may return on rescan.'**
  String get removeTracksBody;

  /// No description provided for @removeFilesWarning.
  ///
  /// In en, this message translates to:
  /// **'Tracks will leave the library, favorites, history, all playlists and the queue. Deleted files cannot be restored in the app.'**
  String get removeFilesWarning;

  /// No description provided for @removePlaylistFilesWarning.
  ///
  /// In en, this message translates to:
  /// **'Playlist tracks will leave the library, other playlists, favorites, history and the queue. Deleted files cannot be restored in the app.'**
  String get removePlaylistFilesWarning;

  /// No description provided for @removeFilesUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Requires Android 11 or later and up to 2,000 system media library files.'**
  String get removeFilesUnsupported;

  /// No description provided for @removalFailed.
  ///
  /// In en, this message translates to:
  /// **'Operation incomplete. Check the files and library.'**
  String get removalFailed;

  /// No description provided for @tracksRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed {count} tracks from library'**
  String tracksRemoved(int count);

  /// P0 UX batch label: batchDelete
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get batchDelete;

  /// P0 UX batch label: databaseDowngradeTitle
  ///
  /// In en, this message translates to:
  /// **'Library database is from a newer version'**
  String get databaseDowngradeTitle;

  /// P0 UX batch label: customColor0
  ///
  /// In en, this message translates to:
  /// **'Crimson'**
  String get customColor0;

  /// P0 UX batch label: customColor1
  ///
  /// In en, this message translates to:
  /// **'Scarlet'**
  String get customColor1;

  /// P0 UX batch label: customColor2
  ///
  /// In en, this message translates to:
  /// **'Berry'**
  String get customColor2;

  /// P0 UX batch label: customColor3
  ///
  /// In en, this message translates to:
  /// **'Begonia'**
  String get customColor3;

  /// P0 UX batch label: customColor4
  ///
  /// In en, this message translates to:
  /// **'Coral'**
  String get customColor4;

  /// P0 UX batch label: customColor5
  ///
  /// In en, this message translates to:
  /// **'Ochre'**
  String get customColor5;

  /// P0 UX batch label: customColor6
  ///
  /// In en, this message translates to:
  /// **'Chestnut'**
  String get customColor6;

  /// P0 UX batch label: customColor7
  ///
  /// In en, this message translates to:
  /// **'Terracotta'**
  String get customColor7;

  /// P0 UX batch label: customColor8
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get customColor8;

  /// P0 UX batch label: customColor9
  ///
  /// In en, this message translates to:
  /// **'Russet'**
  String get customColor9;

  /// P0 UX batch label: customColor10
  ///
  /// In en, this message translates to:
  /// **'Autumn gold'**
  String get customColor10;

  /// P0 UX batch label: customColor11
  ///
  /// In en, this message translates to:
  /// **'Golden tea'**
  String get customColor11;

  /// P0 UX batch label: customColor12
  ///
  /// In en, this message translates to:
  /// **'Moss'**
  String get customColor12;

  /// P0 UX batch label: customColor13
  ///
  /// In en, this message translates to:
  /// **'Olive'**
  String get customColor13;

  /// P0 UX batch label: customColor14
  ///
  /// In en, this message translates to:
  /// **'Pine'**
  String get customColor14;

  /// P0 UX batch label: customColor15
  ///
  /// In en, this message translates to:
  /// **'Bamboo'**
  String get customColor15;

  /// P0 UX batch label: customColor16
  ///
  /// In en, this message translates to:
  /// **'Verdant'**
  String get customColor16;

  /// P0 UX batch label: customColor17
  ///
  /// In en, this message translates to:
  /// **'Emerald pine'**
  String get customColor17;

  /// P0 UX batch label: customColor18
  ///
  /// In en, this message translates to:
  /// **'Jade'**
  String get customColor18;

  /// P0 UX batch label: customColor19
  ///
  /// In en, this message translates to:
  /// **'Lake green'**
  String get customColor19;

  /// P0 UX batch label: customColor20
  ///
  /// In en, this message translates to:
  /// **'Aqua'**
  String get customColor20;

  /// P0 UX batch label: customColor21
  ///
  /// In en, this message translates to:
  /// **'Peacock'**
  String get customColor21;

  /// P0 UX batch label: customColor22
  ///
  /// In en, this message translates to:
  /// **'Deep sea'**
  String get customColor22;

  /// P0 UX batch label: customColor23
  ///
  /// In en, this message translates to:
  /// **'Azurite'**
  String get customColor23;

  /// Database version downgrade guard explanation
  ///
  /// In en, this message translates to:
  /// **'This library was created by a newer minusic (data version {dbVersion}, supported by this app {appVersion}). This version cannot open it safely.\n\nPlease reinstall the newer app to keep using it with your favorites, playlists and edits intact. Do not uninstall the app, as that deletes local library data.'**
  String databaseDowngradeBody(int dbVersion, int appVersion);

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Scan locally or pick a song to get started.'**
  String get libraryEmptyBody;

  /// No description provided for @libraryScanCta.
  ///
  /// In en, this message translates to:
  /// **'Scan local music'**
  String get libraryScanCta;

  /// No description provided for @libraryLoadingHint.
  ///
  /// In en, this message translates to:
  /// **'Loading; content will replace this without changing row height.'**
  String get libraryLoadingHint;

  /// No description provided for @libraryErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Some content is unavailable'**
  String get libraryErrorTitle;

  /// No description provided for @libraryErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Loaded content is kept. View the cause and retry.'**
  String get libraryErrorBody;

  /// No description provided for @libraryRetryCta.
  ///
  /// In en, this message translates to:
  /// **'View and retry'**
  String get libraryRetryCta;

  /// No description provided for @selectAllClear.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get selectAllClear;

  /// No description provided for @doneAction.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneAction;

  /// No description provided for @multiSelectTracks.
  ///
  /// In en, this message translates to:
  /// **'Select songs'**
  String get multiSelectTracks;

  /// No description provided for @musicFileSize.
  ///
  /// In en, this message translates to:
  /// **'File size'**
  String get musicFileSize;

  /// No description provided for @trackUnplayable.
  ///
  /// In en, this message translates to:
  /// **'Unplayable'**
  String get trackUnplayable;

  /// No description provided for @customColor24.
  ///
  /// In en, this message translates to:
  /// **'Sky blue'**
  String get customColor24;

  /// No description provided for @customColor25.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get customColor25;

  /// No description provided for @customColor26.
  ///
  /// In en, this message translates to:
  /// **'Deep indigo'**
  String get customColor26;

  /// No description provided for @customColor27.
  ///
  /// In en, this message translates to:
  /// **'Ultramarine'**
  String get customColor27;

  /// No description provided for @customColor28.
  ///
  /// In en, this message translates to:
  /// **'Blue violet'**
  String get customColor28;

  /// No description provided for @customColor29.
  ///
  /// In en, this message translates to:
  /// **'Wisteria'**
  String get customColor29;

  /// No description provided for @customColor30.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get customColor30;

  /// No description provided for @customColor31.
  ///
  /// In en, this message translates to:
  /// **'Mulberry'**
  String get customColor31;

  /// No description provided for @customColor32.
  ///
  /// In en, this message translates to:
  /// **'Plum'**
  String get customColor32;

  /// No description provided for @customColor33.
  ///
  /// In en, this message translates to:
  /// **'Mauve'**
  String get customColor33;

  /// No description provided for @customColor34.
  ///
  /// In en, this message translates to:
  /// **'Ink blue'**
  String get customColor34;

  /// No description provided for @customColor35.
  ///
  /// In en, this message translates to:
  /// **'Graphite'**
  String get customColor35;

  /// No description provided for @welcomeLocal.
  ///
  /// In en, this message translates to:
  /// **'Rediscover your music'**
  String get welcomeLocal;

  /// No description provided for @backupLocal.
  ///
  /// In en, this message translates to:
  /// **'Keep a local copy'**
  String get backupLocal;

  /// No description provided for @backupSafetyHint.
  ///
  /// In en, this message translates to:
  /// **'Preview changes before restoring. The app backs up your current data before replacing it.'**
  String get backupSafetyHint;

  /// No description provided for @motionTitle.
  ///
  /// In en, this message translates to:
  /// **'Motion'**
  String get motionTitle;

  /// No description provided for @motionReduced.
  ///
  /// In en, this message translates to:
  /// **'Reduced'**
  String get motionReduced;

  /// No description provided for @motionStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get motionStandard;

  /// No description provided for @motionLively.
  ///
  /// In en, this message translates to:
  /// **'Lively'**
  String get motionLively;

  /// No description provided for @hapticLevelTitle.
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get hapticLevelTitle;

  /// No description provided for @hapticSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get hapticSoft;

  /// No description provided for @hapticStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get hapticStandard;

  /// No description provided for @hapticCrisp.
  ///
  /// In en, this message translates to:
  /// **'Crisp'**
  String get hapticCrisp;

  /// No description provided for @pauseWhenMutedNote.
  ///
  /// In en, this message translates to:
  /// **'Pause at zero media volume. Resume manually.'**
  String get pauseWhenMutedNote;

  /// No description provided for @lockScreenPlayerNote.
  ///
  /// In en, this message translates to:
  /// **'Show the current track and controls when locking with Minusic open.'**
  String get lockScreenPlayerNote;

  /// No description provided for @pauseWhenMuted.
  ///
  /// In en, this message translates to:
  /// **'Pause when muted'**
  String get pauseWhenMuted;

  /// No description provided for @lockScreenPlayer.
  ///
  /// In en, this message translates to:
  /// **'Show player on lock screen'**
  String get lockScreenPlayer;

  /// No description provided for @failureUnsupportedFormat.
  ///
  /// In en, this message translates to:
  /// **'Format not supported'**
  String get failureUnsupportedFormat;

  /// No description provided for @failureIoTemporary.
  ///
  /// In en, this message translates to:
  /// **'File temporarily unreadable'**
  String get failureIoTemporary;

  /// No description provided for @failureSourceOffline.
  ///
  /// In en, this message translates to:
  /// **'File offline or permission revoked'**
  String get failureSourceOffline;

  /// No description provided for @failureDecodeFailed.
  ///
  /// In en, this message translates to:
  /// **'This audio can\'t be played right now'**
  String get failureDecodeFailed;

  /// No description provided for @skippedUnplayableSingle.
  ///
  /// In en, this message translates to:
  /// **'Skipped “{title}” (can\'t play)'**
  String skippedUnplayableSingle(String title);

  /// No description provided for @skippedUnplayableMultiple.
  ///
  /// In en, this message translates to:
  /// **'Skipped {count} unplayable songs'**
  String skippedUnplayableMultiple(int count);

  /// No description provided for @queueAllUnplayable.
  ///
  /// In en, this message translates to:
  /// **'No playable songs in this queue'**
  String get queueAllUnplayable;

  /// No description provided for @loopOneFailedStopped.
  ///
  /// In en, this message translates to:
  /// **'This song can\'t be played; repeat stopped'**
  String get loopOneFailedStopped;

  /// No description provided for @naturalTrackUnplayableStopped.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play this song; playback stopped'**
  String get naturalTrackUnplayableStopped;

  /// No description provided for @manualTrackUnplayableStopped.
  ///
  /// In en, this message translates to:
  /// **'This song can\'t be played'**
  String get manualTrackUnplayableStopped;

  /// No description provided for @retryTrack.
  ///
  /// In en, this message translates to:
  /// **'Retry {title}'**
  String retryTrack(String title);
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
