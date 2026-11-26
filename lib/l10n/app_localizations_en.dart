// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Xianren Player';

  @override
  String get home => 'Home';

  @override
  String get library => 'Library';

  @override
  String get search => 'Search';

  @override
  String get settings => 'Settings';

  @override
  String get profile => 'Profile';

  @override
  String get login => 'Login';

  @override
  String get logout => 'Logout';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get serverAddress => 'Server Address';

  @override
  String get loginButton => 'Sign In';

  @override
  String get loginSuccess => 'Login successful';

  @override
  String loginFailed(String error) {
    return 'Login failed: $error';
  }

  @override
  String get movies => 'Movies';

  @override
  String get tvShows => 'TV Shows';

  @override
  String get music => 'Music';

  @override
  String get photos => 'Photos';

  @override
  String get collections => 'Collections';

  @override
  String get favorites => 'Favorites';

  @override
  String get recentlyAdded => 'Recently Added';

  @override
  String get continueWatching => 'Continue Watching';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get stop => 'Stop';

  @override
  String get next => 'Next';

  @override
  String get previous => 'Previous';

  @override
  String get seekForward => 'Forward';

  @override
  String get seekBackward => 'Backward';

  @override
  String get fullscreen => 'Fullscreen';

  @override
  String get exitFullscreen => 'Exit Fullscreen';

  @override
  String get subtitles => 'Subtitles';

  @override
  String get audioTracks => 'Audio Tracks';

  @override
  String get quality => 'Quality';

  @override
  String get loading => 'Loading...';

  @override
  String get loadingMore => 'Loading more...';

  @override
  String get noData => 'No data';

  @override
  String get error => 'Error';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get refresh => 'Refresh';

  @override
  String get networkError => 'Network error, please check your connection';

  @override
  String get serverError => 'Server error, please try again later';

  @override
  String get unknownError => 'Unknown error';

  @override
  String get connectionLost => 'Connection lost';

  @override
  String get connectionRestored => 'Connection restored';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsPlayback => 'Playback';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsCache => 'Cache';

  @override
  String get clearCache => 'Clear Cache';

  @override
  String get cacheCleared => 'Cache cleared';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get version => 'Version';

  @override
  String get buildNumber => 'Build';

  @override
  String get copyright => '© 2024 Xianren Player';

  @override
  String get mediaMatcherTitle => 'Media Match';

  @override
  String get mediaMatcherSubtitle =>
      'Select the corresponding resource from Emby';

  @override
  String get referenceInfo => 'Reference';

  @override
  String episodesCount(int count) {
    return '$count Episodes';
  }

  @override
  String remainingMinutes(int minutes) {
    return '$minutes mins left';
  }

  @override
  String get searchHint => 'Search Emby Library...';

  @override
  String get filterAll => 'All';

  @override
  String get filterSeries => 'Series';

  @override
  String get filterMovies => 'Movies';

  @override
  String get searching => 'Searching...';

  @override
  String get noMatchFound => 'No matching resources found';

  @override
  String get modifySearchKeyword => 'Try modifying search keywords';

  @override
  String get select => 'Select';

  @override
  String get matchDetailTitle => 'Smart Match Details';

  @override
  String get coreMatchBasis => 'Core Basis:';

  @override
  String get comprehensiveFit => 'Match Score';

  @override
  String get close => 'Close';

  @override
  String get selectThis => 'Select This';

  @override
  String get playNow => 'Play Now';

  @override
  String get viewDetail => 'View Details';

  @override
  String updateFound(String version) {
    return 'New version v$version found';
  }

  @override
  String currentVersion(String version) {
    return 'Current version: v$version';
  }

  @override
  String downloadingProgress(String percent) {
    return 'Downloading: $percent%';
  }

  @override
  String get downloadCompleted => 'Download completed, preparing installation';

  @override
  String get updateNow => 'Update Now';

  @override
  String get later => 'Later';

  @override
  String installFailed(String error) {
    return 'Failed to start installation: $error';
  }

  @override
  String get installManualTip =>
      'Please try to install manually from the system download directory.';

  @override
  String get navHome => 'Home';

  @override
  String get navActivity => 'Activity';

  @override
  String get navServers => 'Servers';

  @override
  String get navSettings => 'Settings';

  @override
  String get typeMovie => 'Movie';

  @override
  String get typeSeries => 'Series';

  @override
  String get typeEpisode => 'Episode';

  @override
  String get typeMusicVideo => 'Music Video';

  @override
  String get typeVideo => 'Video';

  @override
  String get timeJustNow => 'Just now';

  @override
  String timeMinutesAgo(int count) {
    return '${count}m ago';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}h ago';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}d ago';
  }

  @override
  String timeFormatMD(int month, int day) {
    return '$month/$day';
  }

  @override
  String playedEpisodes(int played, int total) {
    return '$played / $total Eps';
  }

  @override
  String remainingWithTotal(String remaining, String total) {
    return '$remaining left · $total';
  }

  @override
  String get selectPlaybackVersion => 'Select Playback Version';

  @override
  String get selectSubtitleTrack => 'Select Subtitle Track';

  @override
  String get noSubtitle => 'No Subtitles';

  @override
  String subtitleWithIndex(int index) {
    return 'Subtitle #$index';
  }

  @override
  String get mediaDetailInfo => 'Media Details';

  @override
  String get fileAttributes => 'File Attributes';

  @override
  String get container => 'Container';

  @override
  String get totalBitrate => 'Total Bitrate';

  @override
  String videoTrackWithIndex(int index) {
    return 'Video Track #$index';
  }

  @override
  String audioTrackWithIndex(int index) {
    return 'Audio Track #$index';
  }

  @override
  String get codec => 'Codec';

  @override
  String get resolution => 'Resolution';

  @override
  String get frameRate => 'Frame Rate';

  @override
  String get dynamicRange => 'Dynamic Range';

  @override
  String get pixelFormat => 'Pixel Format';

  @override
  String get language => 'Language';

  @override
  String get channels => 'Channels';

  @override
  String get sampleRate => 'Sample Rate';

  @override
  String get nowPlaying => 'Now Playing';

  @override
  String get preparingContent => 'Preparing content...';

  @override
  String get playbackError => 'Playback error';

  @override
  String get networkDisconnectedWaiting =>
      'Network disconnected, waiting for reconnection...';

  @override
  String networkSwitchedReloading(int attempt, int max) {
    return 'Network switched, reloading ($attempt/$max)...';
  }

  @override
  String connectionInterruptedRetrying(int attempt, int max) {
    return 'Connection interrupted, retrying ($attempt/$max)...';
  }

  @override
  String loadingTimeoutRetrying(int attempt, int max) {
    return 'Loading timed out, reconnecting ($attempt/$max)...';
  }

  @override
  String get hwDecFallbackMessage =>
      'Hardware decoder compatibility issue detected, switched to compatible mode';

  @override
  String get noNextEpisode => 'Already on the last episode';

  @override
  String get noPreviousEpisode => 'Already on the first episode';

  @override
  String get backgroundPlayback => 'Background Playback';

  @override
  String get backgroundPlaybackSubtitle =>
      'Keep media controls in lock screen and notification bar when in background';

  @override
  String get alreadyLatest => 'Already latest version';

  @override
  String get allMirrorsFailed =>
      'All mirrors failed, please check your network and retry';

  @override
  String get downloadCanceled => 'Download canceled';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsOther => 'Other';

  @override
  String get settingsDanmu => 'Danmu';

  @override
  String get settingsLibrary => 'Library';

  @override
  String get decodingAndRendering => 'Decoding & Rendering';

  @override
  String get hardwareDecoding => 'Hardware Decoding';

  @override
  String get hardwareDecoder => 'Hardware Decoder';

  @override
  String get maxCacheSize => 'Max Cache Size';

  @override
  String get subtitleEffects => 'Subtitle Effects';

  @override
  String get assStyleStrategy => 'ASS Style Policy';

  @override
  String get embeddedFonts => 'Embedded Fonts';

  @override
  String get embeddedFontsSubtitle =>
      'Read ASS/SSA fonts embedded in MKV files';

  @override
  String get subtitleBlending => 'Subtitle Blending';

  @override
  String get subtitleBlendingSubtitle =>
      'Optimize subtitle rendering for 4K/HDR playback';

  @override
  String get extendedFeatures => 'Extended Features';

  @override
  String get pipTitle => 'Picture-in-Picture';

  @override
  String get pipSubtitle => 'Enable Picture-in-Picture mode on this device';

  @override
  String get castTitle => 'Cast';

  @override
  String get castSubtitle => 'Cast video playback to external DLNA devices';

  @override
  String get interactionControls => 'Interaction Controls';

  @override
  String get fastForwardDuration => 'Fast Forward Duration';

  @override
  String get fastBackwardDuration => 'Rewind Duration';

  @override
  String get controlsAutoHideTime => 'Controls Auto-Hide';

  @override
  String get controlsAutoHideTimeTitle => 'Controls Auto-Hide Delay';

  @override
  String get longPressRate => 'Long-Press Speed';

  @override
  String get assOverrideFollowOriginal => 'Keep Original';

  @override
  String get assOverrideAllow => 'Allow Override';

  @override
  String get assOverrideForce => 'Force Override';

  @override
  String get done => 'Done';

  @override
  String get trackAuto => 'Auto';

  @override
  String get trackDisabled => 'Disabled';

  @override
  String get fitContain => 'Fit';

  @override
  String get fitCover => 'Fill';

  @override
  String get fitFill => 'Stretch';

  @override
  String get playlistEpisodesTitle => 'Episodes';

  @override
  String playlistItemCount(int count) {
    return '$count items';
  }

  @override
  String episodeNumberLabel(int number) {
    return 'Episode $number';
  }

  @override
  String get recordHistoryTab => 'History';

  @override
  String get loadFailed => 'Failed to load';

  @override
  String get noRecords => 'No records';

  @override
  String get noPlayHistory => 'No playback history';

  @override
  String get noFavoritesContent => 'No favorites yet';

  @override
  String longPressSpeedPlaying(String rate) {
    return '${rate}x Speed';
  }

  @override
  String get searchMoviesAndShowsHint => 'Search movies, shows...';

  @override
  String get noSearchResults => 'No matching results';

  @override
  String get noSearchHistory => 'No search history';

  @override
  String get recentSearches => 'Recent Searches';

  @override
  String get clear => 'Clear';

  @override
  String get loadLocalSubtitle => 'Load Local Subtitle (.ass/.srt/.vtt)';

  @override
  String get embyExternalSubtitles => 'Remote Subtitles';

  @override
  String get externalSubtitleTag => 'External';

  @override
  String subtitleLoaded(String name) {
    return 'Subtitle loaded: $name';
  }

  @override
  String get subtitleLoadFailed => 'Failed to load subtitle';

  @override
  String get unsupportedSubtitleFormat =>
      'Unsupported subtitle format (.ass / .srt / .vtt)';

  @override
  String get statsForNerds => 'Stats for Nerds';

  @override
  String get statsResolution => 'Resolution';

  @override
  String get statsVideoCodec => 'Video Codec';

  @override
  String get statsAudioCodec => 'Audio Codec';

  @override
  String get statsHwDec => 'HW Decoder';

  @override
  String get statsFps => 'FPS';

  @override
  String get statsBuffer => 'Buffer';

  @override
  String get statsNetworkSpeed => 'Speed';

  @override
  String get statsDroppedFrames => 'Dropped';

  @override
  String get statsSwDec => 'Software';

  @override
  String get screenLockedHint => 'Screen locked, tap the lock icon to unlock';

  @override
  String get ratio16x9 => '16:9';

  @override
  String get ratioOriginal => 'Original';

  @override
  String get updateMirrorSettingTitle => 'Update Mirror';

  @override
  String get updateMirrorAuto => 'Auto (Fallback)';

  @override
  String get updateMirrorDirect => 'GitHub Direct';

  @override
  String updateMirrorDownloading(String mirror, int attempt, int total) {
    return 'Downloading via $mirror ($attempt/$total)...';
  }

  @override
  String get updateOpenReleasePage => 'Open Release Page';

  @override
  String get updateCancelDownload => 'Cancel Download';

  @override
  String updateCheckSourceLabel(String source) {
    return 'Source: $source';
  }

  @override
  String get updateSelectMirrorTitle => 'Select Update Mirror';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutDeveloper => 'Developer';

  @override
  String get aboutExportLog => 'Export Logs';

  @override
  String get aboutCheckUpdate => 'Check for Updates';
}
