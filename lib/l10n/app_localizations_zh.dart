// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => '仙人播放器';

  @override
  String get home => '首页';

  @override
  String get library => '媒体库';

  @override
  String get search => '搜索';

  @override
  String get settings => '设置';

  @override
  String get profile => '个人中心';

  @override
  String get login => '登录';

  @override
  String get logout => '退出登录';

  @override
  String get username => '用户名';

  @override
  String get password => '密码';

  @override
  String get serverAddress => '服务器地址';

  @override
  String get loginButton => '登 录';

  @override
  String get loginSuccess => '登录成功';

  @override
  String loginFailed(String error) {
    return '登录失败：$error';
  }

  @override
  String get movies => '电影';

  @override
  String get tvShows => '电视剧';

  @override
  String get music => '音乐';

  @override
  String get photos => '照片';

  @override
  String get collections => '合集';

  @override
  String get favorites => '收藏';

  @override
  String get recentlyAdded => '最近添加';

  @override
  String get continueWatching => '继续观看';

  @override
  String get play => '播放';

  @override
  String get pause => '暂停';

  @override
  String get stop => '停止';

  @override
  String get next => '下一个';

  @override
  String get previous => '上一个';

  @override
  String get seekForward => '快进';

  @override
  String get seekBackward => '快退';

  @override
  String get fullscreen => '全屏';

  @override
  String get exitFullscreen => '退出全屏';

  @override
  String get subtitles => '字幕';

  @override
  String get audioTracks => '音轨';

  @override
  String get quality => '画质';

  @override
  String get loading => '加载中...';

  @override
  String get loadingMore => '加载更多...';

  @override
  String get noData => '暂无数据';

  @override
  String get error => '错误';

  @override
  String get retry => '重试';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确认';

  @override
  String get save => '保存';

  @override
  String get delete => '删除';

  @override
  String get edit => '编辑';

  @override
  String get refresh => '刷新';

  @override
  String get networkError => '网络错误，请检查网络连接';

  @override
  String get serverError => '服务器错误，请稍后重试';

  @override
  String get unknownError => '未知错误';

  @override
  String get connectionLost => '网络连接已断开';

  @override
  String get connectionRestored => '网络连接已恢复';

  @override
  String get settingsGeneral => '通用';

  @override
  String get settingsPlayback => '播放';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsAbout => '关于';

  @override
  String get settingsCache => '缓存';

  @override
  String get clearCache => '清除缓存';

  @override
  String get cacheCleared => '缓存已清除';

  @override
  String get themeLight => '浅色模式';

  @override
  String get themeDark => '深色模式';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get version => '版本';

  @override
  String get buildNumber => '构建号';

  @override
  String get copyright => '© 2024 仙人播放器';

  @override
  String get mediaMatcherTitle => '资源匹配';

  @override
  String get mediaMatcherSubtitle => '从 Emby 媒体库中选择对应的资源';

  @override
  String get referenceInfo => '参考信息';

  @override
  String episodesCount(int count) {
    return '$count 话';
  }

  @override
  String remainingMinutes(int minutes) {
    return '还剩 $minutes 分钟';
  }

  @override
  String get searchHint => '搜索 Emby 媒体库...';

  @override
  String get filterAll => '全部';

  @override
  String get filterSeries => '剧集';

  @override
  String get filterMovies => '电影';

  @override
  String get searching => '正在搜索...';

  @override
  String get noMatchFound => '未找到匹配资源';

  @override
  String get modifySearchKeyword => '请尝试修改搜索关键词';

  @override
  String get select => '选择';

  @override
  String get matchDetailTitle => '智能模型计算详情';

  @override
  String get coreMatchBasis => '核心匹配依据:';

  @override
  String get comprehensiveFit => '综合契合度';

  @override
  String get close => '关闭';

  @override
  String get selectThis => '选择此项';

  @override
  String get playNow => '立即播放';

  @override
  String get viewDetail => '查看详情';

  @override
  String updateFound(String version) {
    return '发现新版本 $version';
  }

  @override
  String currentVersion(String version) {
    return '当前版本: $version';
  }

  @override
  String downloadingProgress(String percent) {
    return '正在下载: $percent%';
  }

  @override
  String get downloadCompleted => '下载完成，准备启动安装';

  @override
  String get updateNow => '立即更新';

  @override
  String get later => '稍后';

  @override
  String installFailed(String error) {
    return '启动安装失败: $error';
  }

  @override
  String get installManualTip => '请尝试在系统下载目录中手动安装。';

  @override
  String get navHome => '首页';

  @override
  String get navActivity => '记录';

  @override
  String get navServers => '服务器';

  @override
  String get navSettings => '设置';

  @override
  String get typeMovie => '电影';

  @override
  String get typeSeries => '剧集';

  @override
  String get typeEpisode => '单集';

  @override
  String get typeMusicVideo => '音乐视频';

  @override
  String get typeVideo => '视频';

  @override
  String get timeJustNow => '刚刚';

  @override
  String timeMinutesAgo(int count) {
    return '$count 分钟前';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count 小时前';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count 天前';
  }

  @override
  String timeFormatMD(int month, int day) {
    return '$month月$day日';
  }

  @override
  String playedEpisodes(int played, int total) {
    return '$played / $total 集';
  }

  @override
  String remainingWithTotal(String remaining, String total) {
    return '剩余 $remaining · $total';
  }

  @override
  String get selectPlaybackVersion => '选择播放版本';

  @override
  String get selectSubtitleTrack => '选择字幕轨道';

  @override
  String get noSubtitle => '不显示字幕';

  @override
  String subtitleWithIndex(int index) {
    return '字幕 #$index';
  }

  @override
  String get mediaDetailInfo => '媒体详细信息';

  @override
  String get fileAttributes => '文件属性';

  @override
  String get container => '容器';

  @override
  String get totalBitrate => '总码率';

  @override
  String videoTrackWithIndex(int index) {
    return '视频轨道 #$index';
  }

  @override
  String audioTrackWithIndex(int index) {
    return '音频轨道 #$index';
  }

  @override
  String get codec => '编码';

  @override
  String get resolution => '分辨率';

  @override
  String get frameRate => '帧率';

  @override
  String get dynamicRange => '动态范围';

  @override
  String get pixelFormat => '像素格式';

  @override
  String get language => '语言';

  @override
  String get channels => '频道';

  @override
  String get sampleRate => '采样率';

  @override
  String get nowPlaying => '正在播放';

  @override
  String get preparingContent => '正在准备内容...';

  @override
  String get playbackError => '播放出错';

  @override
  String get networkDisconnectedWaiting => '网络已断开，等待重新连接...';

  @override
  String networkSwitchedReloading(int attempt, int max) {
    return '网络已切换，正在重新加载 ($attempt/$max)...';
  }

  @override
  String connectionInterruptedRetrying(int attempt, int max) {
    return '连接中断，正在重试 ($attempt/$max)...';
  }

  @override
  String loadingTimeoutRetrying(int attempt, int max) {
    return '加载超时，正在重新连接 ($attempt/$max)...';
  }

  @override
  String get hwDecFallbackMessage => '检测到硬解兼容性问题，已自动切换为兼容模式';

  @override
  String get noNextEpisode => '已经是最后一集了';

  @override
  String get noPreviousEpisode => '已经是第一集了';

  @override
  String get backgroundPlayback => '后台播放';

  @override
  String get backgroundPlaybackSubtitle => '切入后台时保留系统媒体中心与锁屏控制';

  @override
  String get alreadyLatest => '当前已是最新版本';

  @override
  String get allMirrorsFailed => '所有下载镜像均不可用，请检查网络后重试';

  @override
  String get downloadCanceled => '下载已被取消';

  @override
  String get settingsData => '数据';

  @override
  String get settingsOther => '其它';

  @override
  String get settingsDanmu => '弹幕';

  @override
  String get settingsLibrary => '媒体库';

  @override
  String get decodingAndRendering => '解码与渲染';

  @override
  String get hardwareDecoding => '硬件解码';

  @override
  String get hardwareDecoder => '硬件解码器';

  @override
  String get maxCacheSize => '最大缓存大小';

  @override
  String get subtitleEffects => '字幕效果';

  @override
  String get assStyleStrategy => '特效样式策略';

  @override
  String get embeddedFonts => '内嵌字体';

  @override
  String get embeddedFontsSubtitle => '读取 MKV 内封装的特效字体文件';

  @override
  String get subtitleBlending => '字幕渲染合成';

  @override
  String get subtitleBlendingSubtitle => '优化 4K/HDR 场景下的辅助渲染';

  @override
  String get extendedFeatures => '扩展功能';

  @override
  String get pipTitle => '画中画';

  @override
  String get pipSubtitle => '在该设备上开启画中画功能';

  @override
  String get castTitle => '投屏';

  @override
  String get castSubtitle => '支持将视频投射至外部 DLNA 设备';

  @override
  String get interactionControls => '交互控制';

  @override
  String get fastForwardDuration => '快进时长';

  @override
  String get fastBackwardDuration => '快退时长';

  @override
  String get controlsAutoHideTime => '控制栏隐藏时间';

  @override
  String get controlsAutoHideTimeTitle => '控制栏自隐藏时间';

  @override
  String get longPressRate => '长按倍速';

  @override
  String get assOverrideFollowOriginal => '跟随原版';

  @override
  String get assOverrideAllow => '允许覆盖';

  @override
  String get assOverrideForce => '强制覆盖';

  @override
  String get done => '完成';

  @override
  String get trackAuto => '自动';

  @override
  String get trackDisabled => '禁用';

  @override
  String get fitContain => '适应';

  @override
  String get fitCover => '填充';

  @override
  String get fitFill => '拉伸';

  @override
  String get playlistEpisodesTitle => '选集';

  @override
  String playlistItemCount(int count) {
    return '$count 个项目';
  }

  @override
  String episodeNumberLabel(int number) {
    return '第 $number 集';
  }

  @override
  String get recordHistoryTab => '记录';

  @override
  String get loadFailed => '加载失败';

  @override
  String get noRecords => '暂无记录';

  @override
  String get noPlayHistory => '暂无播放记录';

  @override
  String get noFavoritesContent => '暂无收藏内容';

  @override
  String longPressSpeedPlaying(String rate) {
    return '${rate}x 快速播放中';
  }

  @override
  String get searchMoviesAndShowsHint => '搜索影片、剧集...';

  @override
  String get noSearchResults => '未找到相关内容';

  @override
  String get noSearchHistory => '暂无搜索历史';

  @override
  String get recentSearches => '最近搜索';

  @override
  String get clear => '清空';

  @override
  String get loadLocalSubtitle => '加载本地字幕 (.ass/.srt/.vtt)';

  @override
  String get embyExternalSubtitles => '服务端外挂字幕';

  @override
  String get externalSubtitleTag => '外挂';

  @override
  String subtitleLoaded(String name) {
    return '已加载字幕: $name';
  }

  @override
  String get subtitleLoadFailed => '外挂字幕加载失败';

  @override
  String get unsupportedSubtitleFormat => '不支持的字幕格式（仅支持 .ass / .srt / .vtt）';

  @override
  String get statsForNerds => '实时播放信息';

  @override
  String get statsResolution => '分辨率';

  @override
  String get statsVideoCodec => '视频编码';

  @override
  String get statsAudioCodec => '音频编码';

  @override
  String get statsHwDec => '解码方式';

  @override
  String get statsFps => '帧率';

  @override
  String get statsBuffer => '缓冲时长';

  @override
  String get statsNetworkSpeed => '实时网速';

  @override
  String get statsDroppedFrames => '丢帧数';

  @override
  String get statsSwDec => '软解';

  @override
  String get screenLockedHint => '屏幕已锁定，点击锁图标解锁';

  @override
  String get ratio16x9 => '16:9';

  @override
  String get ratioOriginal => '原始比例';

  @override
  String get updateMirrorSettingTitle => '更新镜像源';

  @override
  String get updateMirrorAuto => '自动（智能回退）';

  @override
  String get updateMirrorDirect => 'GitHub 官方直连';

  @override
  String updateMirrorDownloading(String mirror, int attempt, int total) {
    return '正在通过 $mirror 下载 ($attempt/$total)...';
  }

  @override
  String get updateOpenReleasePage => '前往发布页';

  @override
  String get updateCancelDownload => '取消下载';

  @override
  String updateCheckSourceLabel(String source) {
    return '更新源: $source';
  }

  @override
  String get updateSelectMirrorTitle => '选择更新镜像源';

  @override
  String get aboutTitle => '关于';

  @override
  String get aboutDeveloper => '开发者';

  @override
  String get aboutExportLog => '导出日志';

  @override
  String get aboutCheckUpdate => '检查更新';
}
