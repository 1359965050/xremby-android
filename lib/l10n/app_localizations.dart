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
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// Application name
  ///
  /// In en, this message translates to:
  /// **'Xianren Player'**
  String get appName;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @library.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get library;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @serverAddress.
  ///
  /// In en, this message translates to:
  /// **'Server Address'**
  String get serverAddress;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get loginButton;

  /// No description provided for @loginSuccess.
  ///
  /// In en, this message translates to:
  /// **'Login successful'**
  String get loginSuccess;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed: {error}'**
  String loginFailed(String error);

  /// No description provided for @movies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get movies;

  /// No description provided for @tvShows.
  ///
  /// In en, this message translates to:
  /// **'TV Shows'**
  String get tvShows;

  /// No description provided for @music.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get music;

  /// No description provided for @photos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photos;

  /// No description provided for @collections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get collections;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @recentlyAdded.
  ///
  /// In en, this message translates to:
  /// **'Recently Added'**
  String get recentlyAdded;

  /// No description provided for @continueWatching.
  ///
  /// In en, this message translates to:
  /// **'Continue Watching'**
  String get continueWatching;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @seekForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get seekForward;

  /// No description provided for @seekBackward.
  ///
  /// In en, this message translates to:
  /// **'Backward'**
  String get seekBackward;

  /// No description provided for @fullscreen.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get fullscreen;

  /// No description provided for @exitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit Fullscreen'**
  String get exitFullscreen;

  /// No description provided for @subtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get subtitles;

  /// No description provided for @audioTracks.
  ///
  /// In en, this message translates to:
  /// **'Audio Tracks'**
  String get audioTracks;

  /// No description provided for @quality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get quality;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @loadingMore.
  ///
  /// In en, this message translates to:
  /// **'Loading more...'**
  String get loadingMore;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get noData;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Network error, please check your connection'**
  String get networkError;

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'Server error, please try again later'**
  String get serverError;

  /// No description provided for @unknownError.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get unknownError;

  /// No description provided for @connectionLost.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get connectionLost;

  /// No description provided for @connectionRestored.
  ///
  /// In en, this message translates to:
  /// **'Connection restored'**
  String get connectionRestored;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsPlayback.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get settingsPlayback;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsCache.
  ///
  /// In en, this message translates to:
  /// **'Cache'**
  String get settingsCache;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear Cache'**
  String get clearCache;

  /// No description provided for @cacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared'**
  String get cacheCleared;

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

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @buildNumber.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get buildNumber;

  /// No description provided for @copyright.
  ///
  /// In en, this message translates to:
  /// **'© 2024 Xianren Player'**
  String get copyright;

  /// No description provided for @mediaMatcherTitle.
  ///
  /// In en, this message translates to:
  /// **'Media Match'**
  String get mediaMatcherTitle;

  /// No description provided for @mediaMatcherSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select the corresponding resource from Emby'**
  String get mediaMatcherSubtitle;

  /// No description provided for @referenceInfo.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get referenceInfo;

  /// No description provided for @episodesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Episodes'**
  String episodesCount(int count);

  /// No description provided for @remainingMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} mins left'**
  String remainingMinutes(int minutes);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search Emby Library...'**
  String get searchHint;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get filterSeries;

  /// No description provided for @filterMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get filterMovies;

  /// No description provided for @searching.
  ///
  /// In en, this message translates to:
  /// **'Searching...'**
  String get searching;

  /// No description provided for @noMatchFound.
  ///
  /// In en, this message translates to:
  /// **'No matching resources found'**
  String get noMatchFound;

  /// No description provided for @modifySearchKeyword.
  ///
  /// In en, this message translates to:
  /// **'Try modifying search keywords'**
  String get modifySearchKeyword;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @matchDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Match Details'**
  String get matchDetailTitle;

  /// No description provided for @coreMatchBasis.
  ///
  /// In en, this message translates to:
  /// **'Core Basis:'**
  String get coreMatchBasis;

  /// No description provided for @comprehensiveFit.
  ///
  /// In en, this message translates to:
  /// **'Match Score'**
  String get comprehensiveFit;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @selectThis.
  ///
  /// In en, this message translates to:
  /// **'Select This'**
  String get selectThis;

  /// No description provided for @playNow.
  ///
  /// In en, this message translates to:
  /// **'Play Now'**
  String get playNow;

  /// No description provided for @viewDetail.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetail;

  /// No description provided for @updateFound.
  ///
  /// In en, this message translates to:
  /// **'New version v{version} found'**
  String updateFound(String version);

  /// No description provided for @currentVersion.
  ///
  /// In en, this message translates to:
  /// **'Current version: v{version}'**
  String currentVersion(String version);

  /// No description provided for @downloadingProgress.
  ///
  /// In en, this message translates to:
  /// **'Downloading: {percent}%'**
  String downloadingProgress(String percent);

  /// No description provided for @downloadCompleted.
  ///
  /// In en, this message translates to:
  /// **'Download completed, preparing installation'**
  String get downloadCompleted;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get updateNow;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @installFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to start installation: {error}'**
  String installFailed(String error);

  /// No description provided for @installManualTip.
  ///
  /// In en, this message translates to:
  /// **'Please try to install manually from the system download directory.'**
  String get installManualTip;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get navActivity;

  /// No description provided for @navServers.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get navServers;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @typeMovie.
  ///
  /// In en, this message translates to:
  /// **'Movie'**
  String get typeMovie;

  /// No description provided for @typeSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get typeSeries;

  /// No description provided for @typeEpisode.
  ///
  /// In en, this message translates to:
  /// **'Episode'**
  String get typeEpisode;

  /// No description provided for @typeMusicVideo.
  ///
  /// In en, this message translates to:
  /// **'Music Video'**
  String get typeMusicVideo;

  /// No description provided for @typeVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get typeVideo;

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}m ago'**
  String timeMinutesAgo(int count);

  /// No description provided for @timeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}h ago'**
  String timeHoursAgo(int count);

  /// No description provided for @timeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}d ago'**
  String timeDaysAgo(int count);

  /// No description provided for @timeFormatMD.
  ///
  /// In en, this message translates to:
  /// **'{month}/{day}'**
  String timeFormatMD(int month, int day);

  /// No description provided for @playedEpisodes.
  ///
  /// In en, this message translates to:
  /// **'{played} / {total} Eps'**
  String playedEpisodes(int played, int total);

  /// No description provided for @remainingWithTotal.
  ///
  /// In en, this message translates to:
  /// **'{remaining} left · {total}'**
  String remainingWithTotal(String remaining, String total);

  /// No description provided for @selectPlaybackVersion.
  ///
  /// In en, this message translates to:
  /// **'Select Playback Version'**
  String get selectPlaybackVersion;

  /// No description provided for @selectSubtitleTrack.
  ///
  /// In en, this message translates to:
  /// **'Select Subtitle Track'**
  String get selectSubtitleTrack;

  /// No description provided for @noSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No Subtitles'**
  String get noSubtitle;

  /// No description provided for @subtitleWithIndex.
  ///
  /// In en, this message translates to:
  /// **'Subtitle #{index}'**
  String subtitleWithIndex(int index);

  /// No description provided for @mediaDetailInfo.
  ///
  /// In en, this message translates to:
  /// **'Media Details'**
  String get mediaDetailInfo;

  /// No description provided for @fileAttributes.
  ///
  /// In en, this message translates to:
  /// **'File Attributes'**
  String get fileAttributes;

  /// No description provided for @container.
  ///
  /// In en, this message translates to:
  /// **'Container'**
  String get container;

  /// No description provided for @totalBitrate.
  ///
  /// In en, this message translates to:
  /// **'Total Bitrate'**
  String get totalBitrate;

  /// No description provided for @videoTrackWithIndex.
  ///
  /// In en, this message translates to:
  /// **'Video Track #{index}'**
  String videoTrackWithIndex(int index);

  /// No description provided for @audioTrackWithIndex.
  ///
  /// In en, this message translates to:
  /// **'Audio Track #{index}'**
  String audioTrackWithIndex(int index);

  /// No description provided for @codec.
  ///
  /// In en, this message translates to:
  /// **'Codec'**
  String get codec;

  /// No description provided for @resolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get resolution;

  /// No description provided for @frameRate.
  ///
  /// In en, this message translates to:
  /// **'Frame Rate'**
  String get frameRate;

  /// No description provided for @dynamicRange.
  ///
  /// In en, this message translates to:
  /// **'Dynamic Range'**
  String get dynamicRange;

  /// No description provided for @pixelFormat.
  ///
  /// In en, this message translates to:
  /// **'Pixel Format'**
  String get pixelFormat;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @channels.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get channels;

  /// No description provided for @sampleRate.
  ///
  /// In en, this message translates to:
  /// **'Sample Rate'**
  String get sampleRate;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get nowPlaying;

  /// No description provided for @preparingContent.
  ///
  /// In en, this message translates to:
  /// **'Preparing content...'**
  String get preparingContent;

  /// No description provided for @playbackError.
  ///
  /// In en, this message translates to:
  /// **'Playback error'**
  String get playbackError;

  /// No description provided for @networkDisconnectedWaiting.
  ///
  /// In en, this message translates to:
  /// **'Network disconnected, waiting for reconnection...'**
  String get networkDisconnectedWaiting;

  /// No description provided for @networkSwitchedReloading.
  ///
  /// In en, this message translates to:
  /// **'Network switched, reloading ({attempt}/{max})...'**
  String networkSwitchedReloading(int attempt, int max);

  /// No description provided for @connectionInterruptedRetrying.
  ///
  /// In en, this message translates to:
  /// **'Connection interrupted, retrying ({attempt}/{max})...'**
  String connectionInterruptedRetrying(int attempt, int max);

  /// No description provided for @loadingTimeoutRetrying.
  ///
  /// In en, this message translates to:
  /// **'Loading timed out, reconnecting ({attempt}/{max})...'**
  String loadingTimeoutRetrying(int attempt, int max);

  /// No description provided for @hwDecFallbackMessage.
  ///
  /// In en, this message translates to:
  /// **'Hardware decoder compatibility issue detected, switched to compatible mode'**
  String get hwDecFallbackMessage;

  /// No description provided for @noNextEpisode.
  ///
  /// In en, this message translates to:
  /// **'Already on the last episode'**
  String get noNextEpisode;

  /// No description provided for @noPreviousEpisode.
  ///
  /// In en, this message translates to:
  /// **'Already on the first episode'**
  String get noPreviousEpisode;

  /// No description provided for @backgroundPlayback.
  ///
  /// In en, this message translates to:
  /// **'Background Playback'**
  String get backgroundPlayback;

  /// No description provided for @backgroundPlaybackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep media controls in lock screen and notification bar when in background'**
  String get backgroundPlaybackSubtitle;

  /// No description provided for @alreadyLatest.
  ///
  /// In en, this message translates to:
  /// **'Already latest version'**
  String get alreadyLatest;

  /// No description provided for @allMirrorsFailed.
  ///
  /// In en, this message translates to:
  /// **'All mirrors failed, please check your network and retry'**
  String get allMirrorsFailed;

  /// No description provided for @downloadCanceled.
  ///
  /// In en, this message translates to:
  /// **'Download canceled'**
  String get downloadCanceled;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsData;

  /// No description provided for @settingsOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get settingsOther;

  /// No description provided for @settingsDanmu.
  ///
  /// In en, this message translates to:
  /// **'Danmu'**
  String get settingsDanmu;

  /// No description provided for @settingsLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsLibrary;

  /// No description provided for @decodingAndRendering.
  ///
  /// In en, this message translates to:
  /// **'Decoding & Rendering'**
  String get decodingAndRendering;

  /// No description provided for @hardwareDecoding.
  ///
  /// In en, this message translates to:
  /// **'Hardware Decoding'**
  String get hardwareDecoding;

  /// No description provided for @hardwareDecoder.
  ///
  /// In en, this message translates to:
  /// **'Hardware Decoder'**
  String get hardwareDecoder;

  /// No description provided for @maxCacheSize.
  ///
  /// In en, this message translates to:
  /// **'Max Cache Size'**
  String get maxCacheSize;

  /// No description provided for @subtitleEffects.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Effects'**
  String get subtitleEffects;

  /// No description provided for @assStyleStrategy.
  ///
  /// In en, this message translates to:
  /// **'ASS Style Policy'**
  String get assStyleStrategy;

  /// No description provided for @embeddedFonts.
  ///
  /// In en, this message translates to:
  /// **'Embedded Fonts'**
  String get embeddedFonts;

  /// No description provided for @embeddedFontsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read ASS/SSA fonts embedded in MKV files'**
  String get embeddedFontsSubtitle;

  /// No description provided for @subtitleBlending.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Blending'**
  String get subtitleBlending;

  /// No description provided for @subtitleBlendingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optimize subtitle rendering for 4K/HDR playback'**
  String get subtitleBlendingSubtitle;

  /// No description provided for @extendedFeatures.
  ///
  /// In en, this message translates to:
  /// **'Extended Features'**
  String get extendedFeatures;

  /// No description provided for @pipTitle.
  ///
  /// In en, this message translates to:
  /// **'Picture-in-Picture'**
  String get pipTitle;

  /// No description provided for @pipSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Picture-in-Picture mode on this device'**
  String get pipSubtitle;

  /// No description provided for @castTitle.
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get castTitle;

  /// No description provided for @castSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cast video playback to external DLNA devices'**
  String get castSubtitle;

  /// No description provided for @interactionControls.
  ///
  /// In en, this message translates to:
  /// **'Interaction Controls'**
  String get interactionControls;

  /// No description provided for @fastForwardDuration.
  ///
  /// In en, this message translates to:
  /// **'Fast Forward Duration'**
  String get fastForwardDuration;

  /// No description provided for @fastBackwardDuration.
  ///
  /// In en, this message translates to:
  /// **'Rewind Duration'**
  String get fastBackwardDuration;

  /// No description provided for @controlsAutoHideTime.
  ///
  /// In en, this message translates to:
  /// **'Controls Auto-Hide'**
  String get controlsAutoHideTime;

  /// No description provided for @controlsAutoHideTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Controls Auto-Hide Delay'**
  String get controlsAutoHideTimeTitle;

  /// No description provided for @longPressRate.
  ///
  /// In en, this message translates to:
  /// **'Long-Press Speed'**
  String get longPressRate;

  /// No description provided for @assOverrideFollowOriginal.
  ///
  /// In en, this message translates to:
  /// **'Keep Original'**
  String get assOverrideFollowOriginal;

  /// No description provided for @assOverrideAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow Override'**
  String get assOverrideAllow;

  /// No description provided for @assOverrideForce.
  ///
  /// In en, this message translates to:
  /// **'Force Override'**
  String get assOverrideForce;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @trackAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get trackAuto;

  /// No description provided for @trackDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get trackDisabled;

  /// No description provided for @fitContain.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get fitContain;

  /// No description provided for @fitCover.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get fitCover;

  /// No description provided for @fitFill.
  ///
  /// In en, this message translates to:
  /// **'Stretch'**
  String get fitFill;

  /// No description provided for @playlistEpisodesTitle.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get playlistEpisodesTitle;

  /// No description provided for @playlistItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String playlistItemCount(int count);

  /// No description provided for @episodeNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Episode {number}'**
  String episodeNumberLabel(int number);

  /// No description provided for @recordHistoryTab.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get recordHistoryTab;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load'**
  String get loadFailed;

  /// No description provided for @noRecords.
  ///
  /// In en, this message translates to:
  /// **'No records'**
  String get noRecords;

  /// No description provided for @noPlayHistory.
  ///
  /// In en, this message translates to:
  /// **'No playback history'**
  String get noPlayHistory;

  /// No description provided for @noFavoritesContent.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get noFavoritesContent;

  /// No description provided for @longPressSpeedPlaying.
  ///
  /// In en, this message translates to:
  /// **'{rate}x Speed'**
  String longPressSpeedPlaying(String rate);

  /// No description provided for @searchMoviesAndShowsHint.
  ///
  /// In en, this message translates to:
  /// **'Search movies, shows...'**
  String get searchMoviesAndShowsHint;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No matching results'**
  String get noSearchResults;

  /// No description provided for @noSearchHistory.
  ///
  /// In en, this message translates to:
  /// **'No search history'**
  String get noSearchHistory;

  /// No description provided for @recentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent Searches'**
  String get recentSearches;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @loadLocalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Load Local Subtitle (.ass/.srt/.vtt)'**
  String get loadLocalSubtitle;

  /// No description provided for @embyExternalSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Remote Subtitles'**
  String get embyExternalSubtitles;

  /// No description provided for @externalSubtitleTag.
  ///
  /// In en, this message translates to:
  /// **'External'**
  String get externalSubtitleTag;

  /// No description provided for @subtitleLoaded.
  ///
  /// In en, this message translates to:
  /// **'Subtitle loaded: {name}'**
  String subtitleLoaded(String name);

  /// No description provided for @subtitleLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load subtitle'**
  String get subtitleLoadFailed;

  /// No description provided for @unsupportedSubtitleFormat.
  ///
  /// In en, this message translates to:
  /// **'Unsupported subtitle format (.ass / .srt / .vtt)'**
  String get unsupportedSubtitleFormat;

  /// No description provided for @statsForNerds.
  ///
  /// In en, this message translates to:
  /// **'Stats for Nerds'**
  String get statsForNerds;

  /// No description provided for @statsResolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get statsResolution;

  /// No description provided for @statsVideoCodec.
  ///
  /// In en, this message translates to:
  /// **'Video Codec'**
  String get statsVideoCodec;

  /// No description provided for @statsAudioCodec.
  ///
  /// In en, this message translates to:
  /// **'Audio Codec'**
  String get statsAudioCodec;

  /// No description provided for @statsHwDec.
  ///
  /// In en, this message translates to:
  /// **'HW Decoder'**
  String get statsHwDec;

  /// No description provided for @statsFps.
  ///
  /// In en, this message translates to:
  /// **'FPS'**
  String get statsFps;

  /// No description provided for @statsBuffer.
  ///
  /// In en, this message translates to:
  /// **'Buffer'**
  String get statsBuffer;

  /// No description provided for @statsNetworkSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get statsNetworkSpeed;

  /// No description provided for @statsDroppedFrames.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get statsDroppedFrames;

  /// No description provided for @statsSwDec.
  ///
  /// In en, this message translates to:
  /// **'Software'**
  String get statsSwDec;

  /// No description provided for @screenLockedHint.
  ///
  /// In en, this message translates to:
  /// **'Screen locked, tap the lock icon to unlock'**
  String get screenLockedHint;

  /// No description provided for @ratio16x9.
  ///
  /// In en, this message translates to:
  /// **'16:9'**
  String get ratio16x9;

  /// No description provided for @ratioOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get ratioOriginal;

  /// No description provided for @updateMirrorSettingTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Mirror'**
  String get updateMirrorSettingTitle;

  /// No description provided for @updateMirrorAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto (Fallback)'**
  String get updateMirrorAuto;

  /// No description provided for @updateMirrorDirect.
  ///
  /// In en, this message translates to:
  /// **'GitHub Direct'**
  String get updateMirrorDirect;

  /// No description provided for @updateMirrorDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading via {mirror} ({attempt}/{total})...'**
  String updateMirrorDownloading(String mirror, int attempt, int total);

  /// No description provided for @updateOpenReleasePage.
  ///
  /// In en, this message translates to:
  /// **'Open Release Page'**
  String get updateOpenReleasePage;

  /// No description provided for @updateCancelDownload.
  ///
  /// In en, this message translates to:
  /// **'Cancel Download'**
  String get updateCancelDownload;

  /// No description provided for @updateCheckSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String updateCheckSourceLabel(String source);

  /// No description provided for @updateSelectMirrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Update Mirror'**
  String get updateSelectMirrorTitle;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get aboutDeveloper;

  /// No description provided for @aboutExportLog.
  ///
  /// In en, this message translates to:
  /// **'Export Logs'**
  String get aboutExportLog;

  /// No description provided for @aboutCheckUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates'**
  String get aboutCheckUpdate;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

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
