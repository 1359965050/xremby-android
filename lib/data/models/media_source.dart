/// 媒体源 (对应 API 中的 MediaSourceInfo)
/// 代表一个具体的播放源，如 1080p 版本、720p 版本或原始文件
class MediaSource {
  MediaSource({
    required this.id,
    required this.name,
    this.path,
    this.protocol,
    this.container,
    this.videoType,
    this.bitrate,
    this.runTimeTicks,
    this.mediaStreams = const [],
    this.supportsDirectPlay = false,
    this.supportsDirectStream = false,
    this.supportsTranscoding = true,
    this.isDefault = false,
    this.artist,
    this.size,
  });

  factory MediaSource.fromJson(Map<String, dynamic> json) => MediaSource(
    id: json['Id'] as String? ?? '',
    name: json['Name'] as String? ?? 'Default',
    path: json['Path'] as String?,
    protocol: json['Protocol'] as String?,
    container: json['Container'] as String?,
    videoType: json['VideoType'] as String?,
    bitrate: (json['Bitrate'] as num?)?.toInt(),
    runTimeTicks: (json['RunTimeTicks'] as num?)?.toInt(),
    mediaStreams:
        (json['MediaStreams'] as List?)
            ?.map((e) => MediaStream.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [],
    supportsDirectPlay: json['SupportsDirectPlay'] as bool? ?? false,
    supportsDirectStream: json['SupportsDirectStream'] as bool? ?? false,
    supportsTranscoding: json['SupportsTranscoding'] as bool? ?? true,
    isDefault: json['Default'] as bool? ?? json['IsDefault'] as bool? ?? false,
    artist: json['Artist'] as String?,
    size: (json['Size'] as num?)?.toInt(),
  );

  Map<String, dynamic> toJson() => {
    'Id': id,
    'Name': name,
    'Path': path,
    'Protocol': protocol,
    'Container': container,
    'VideoType': videoType,
    'Bitrate': bitrate,
    'RunTimeTicks': runTimeTicks,
    'MediaStreams': mediaStreams.map((e) => e.toJson()).toList(),
    'SupportsDirectPlay': supportsDirectPlay,
    'SupportsDirectStream': supportsDirectStream,
    'SupportsTranscoding': supportsTranscoding,
    'Default': isDefault,
    'IsDefault': isDefault,
    'Artist': artist,
    'Size': size,
  };

  final String id;
  final String name;
  final String? path;
  final String? protocol;
  final String? container;
  final String? videoType;
  final int? bitrate;
  final int? runTimeTicks;
  final List<MediaStream> mediaStreams;
  final bool supportsDirectPlay;
  final bool supportsDirectStream;
  final bool supportsTranscoding;
  final bool isDefault;
  final String? artist;
  final int? size;

  // 便捷方法
  String get displayName {
    if (name.isNotEmpty && name != 'Default') return name;
    final parts = <String>[];
    if (container != null) parts.add(container!.toUpperCase());
    if (videoType != null) parts.add(videoType!);
    if (bitrate != null) {
      parts.add('${(bitrate! / 1000000).toStringAsFixed(1)} Mbps');
    }
    return parts.isEmpty ? '默认版本' : parts.join(' - ');
  }

  /// 获取清洗后的简洁名称 (剥离冗余的剧集标题前缀)
  String get cleanName {
    if (name.isEmpty || name == 'Default') return displayName;
    // Emby 的剧集版本通常采用 '标题 - 版本名' 或 '标题-版本名' 格式
    if (name.contains(' - ')) {
      return name.split(' - ').last.trim();
    } else if (name.contains('-')) {
      // 避免误伤带连字符的单词，仅在前后包含中文/数字等特征时进一步处理
      // 这里的逻辑优先匹配最后一个横杠后的内容，这符合绝大多数字幕组命名规范
      final parts = name.split('-');
      if (parts.length > 1) {
        return parts.last.trim();
      }
    }
    return name;
  }
}

/// 媒体流 (对应 API 中的 MediaStream)
/// 代表具体的视频流、音频流或字幕流
class MediaStream {
  MediaStream({
    required this.type,
    this.codec,
    this.language,
    this.displayTitle,
    this.displayLanguage,
    this.isDefault = false,
    this.isForced = false,
    this.index = -1,
    this.channels,
    this.sampleRate,
    this.bitRate,
    this.width,
    this.height,
    this.aspectRatio,
    this.averageFrameRate,
    this.realFrameRate,
    this.level,
    this.pixelFormat,
    this.bitDepth,
    this.refFrames,
    this.colorSpace,
    this.colorTransfer,
    this.colorPrimaries,
    this.videoRange,
    this.deliveryMethod,
    this.deliveryUrl,
    this.externalId,
    this.isExternal = false,
  });

  factory MediaStream.fromJson(Map<String, dynamic> json) => MediaStream(
    type: json['Type'] as String? ?? 'Unknown',
    codec: json['Codec'] as String?,
    language: json['Language'] as String?,
    displayTitle: json['DisplayTitle'] as String?,
    displayLanguage: json['DisplayLanguage'] as String?,
    isDefault: json['IsDefault'] as bool? ?? false,
    isForced: json['IsForced'] as bool? ?? false,
    index: json['Index'] as int? ?? -1,
    channels: json['Channels'] as int?,
    sampleRate: json['SampleRate'] as int?,
    bitRate: json['BitRate'] as int?,
    width: json['Width'] as int?,
    height: json['Height'] as int?,
    aspectRatio: json['AspectRatio'] as String?,
    averageFrameRate: (json['AverageFrameRate'] as num?)?.toDouble(),
    realFrameRate: (json['RealFrameRate'] as num?)?.toDouble(),
    level: (json['Level'] as num?)?.toDouble(),
    pixelFormat: json['PixelFormat'] as String?,
    bitDepth: json['BitDepth'] as int?,
    refFrames: json['RefFrames'] as int?,
    colorSpace: json['ColorSpace'] as String?,
    colorTransfer: json['ColorTransfer'] as String?,
    colorPrimaries: json['ColorPrimaries'] as String?,
    videoRange: json['VideoRange'] as String?,
    deliveryMethod: json['DeliveryMethod'] as String?,
    deliveryUrl: json['DeliveryUrl'] as String?,
    externalId: json['ExternalId'] as String?,
    isExternal: json['IsExternal'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'Type': type,
    'Codec': codec,
    'Language': language,
    'DisplayTitle': displayTitle,
    'DisplayLanguage': displayLanguage,
    'IsDefault': isDefault,
    'IsForced': isForced,
    'Index': index,
    'Channels': channels,
    'SampleRate': sampleRate,
    'BitRate': bitRate,
    'Width': width,
    'Height': height,
    'AspectRatio': aspectRatio,
    'AverageFrameRate': averageFrameRate,
    'RealFrameRate': realFrameRate,
    'Level': level,
    'PixelFormat': pixelFormat,
    'BitDepth': bitDepth,
    'RefFrames': refFrames,
    'ColorSpace': colorSpace,
    'ColorTransfer': colorTransfer,
    'ColorPrimaries': colorPrimaries,
    'VideoRange': videoRange,
    'DeliveryMethod': deliveryMethod,
    'DeliveryUrl': deliveryUrl,
    'ExternalId': externalId,
    'IsExternal': isExternal,
  };

  final String type; // Video, Audio, Subtitle
  final String? codec;
  final String? language;
  final String? displayTitle;
  final String? displayLanguage;
  final bool isDefault;
  final bool isForced;
  final int index;

  // Audio specific
  final int? channels;
  final int? sampleRate;

  // Video/Common
  final int? bitRate;

  // Video specific
  final int? width;
  final int? height;
  final String? aspectRatio;
  final double? averageFrameRate;
  final double? realFrameRate;
  final double? level;
  final String? pixelFormat;
  final int? bitDepth;
  final int? refFrames;
  final String? colorSpace;
  final String? colorTransfer;
  final String? colorPrimaries;
  final String? videoRange;
  final String? deliveryMethod;
  final String? deliveryUrl;
  final String? externalId;
  final bool isExternal;

  bool get isVideo => type == 'Video';
  bool get isAudio => type == 'Audio';
  bool get isSubtitle => type == 'Subtitle';
}
