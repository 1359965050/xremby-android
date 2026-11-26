import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:xremby/features/player/data/models/danmu_source.dart';

/// 弹幕配置服务
///
/// 管理弹幕相关的用户偏好设置，支持持久化，并通知状态变化
class DanmuSettings extends ChangeNotifier {
  DanmuSettings._({
    required List<DanmuSource> sources,
    required bool autoLoad,
    required double fontSize,
    required double opacity,
    required double speed,
    required double area,
    required bool showTop,
    required bool showBottom,
    required bool showScroll,
    required bool showColor,
    required bool rememberSource,
    required int maxCount,
    required double lineSpacing,
  }) : _sources = sources,
       _autoLoad = autoLoad,
       _fontSize = fontSize,
       _opacity = opacity,
       _speed = speed,
       _area = area,
       _showTop = showTop,
       _showBottom = showBottom,
       _showScroll = showScroll,
       _showColor = showColor,
       _rememberSource = rememberSource,
       _maxCount = maxCount,
       _lineSpacing = lineSpacing;

  // === 单例管理 ===
  static DanmuSettings? _instance;

  /// 检查单例是否已初始化
  static bool get isInitialized => _instance != null;

  /// 获取单例实例
  static DanmuSettings get instance {
    if (_instance == null) {
      throw StateError(
        'DanmuSettings must be initialized before use. Call DanmuSettings.ensureInitialized()',
      );
    }
    return _instance!;
  }

  /// 确保单例已初始化
  static Future<DanmuSettings> ensureInitialized() async {
    if (_instance != null) return _instance!;
    _instance = await load();
    return _instance!;
  }

  // === 配置项 (私有字段) ===
  final List<DanmuSource> _sources;
  bool _autoLoad;
  double _fontSize;
  double _opacity;
  double _speed;
  double _area;
  bool _showTop;
  bool _showBottom;
  bool _showScroll;
  bool _showDanmu = true; // Default to true, no longer persisted globally via this class if needed?
  // Actually, keeping it as a session variable or removing it? 
  // User said "去除全局开关", let's make it always true or session-based.
  bool get showDanmu => _showDanmu;
  set showDanmu(bool value) {
    if (_showDanmu == value) return;
    _showDanmu = value;
    notifyListeners();
  }
  
  double _verticalOffset = 0.1;
  double _delay = 0.0;
  bool _showOutline = true;
  bool _showColor;
  bool _rememberSource;
  int _maxCount;
  double _lineSpacing;

  // === Getters & Setters ===

  List<DanmuSource> get sources => List.unmodifiable(_sources);

  DanmuSource? get selectedSource {
    try {
      return _sources.firstWhere((s) => s.isActive);
    } catch (_) {
      return _sources.isNotEmpty ? _sources.first : null;
    }
  }

  String get apiUrl => selectedSource?.url ?? '';
  set apiUrl(String value) {
    final source = selectedSource;
    if (source != null) {
      updateSource(source.copyWith(url: value));
    } else {
      addSource(DanmuSource(
        id: const Uuid().v4(),
        name: '默认源',
        url: value,
        isActive: true,
      ));
    }
  }

  String get token => selectedSource?.token ?? '';
  set token(String value) {
    final source = selectedSource;
    if (source != null) {
      updateSource(source.copyWith(token: value));
    }
  }

  bool get autoLoad => _autoLoad;
  set autoLoad(bool value) {
    if (_autoLoad == value) return;
    _autoLoad = value;
    notifyListeners();
  }

  double get fontSize => _fontSize;
  set fontSize(double value) {
    if (_fontSize == value) return;
    _fontSize = value;
    notifyListeners();
  }

  double get opacity => _opacity;
  set opacity(double value) {
    if (_opacity == value) return;
    _opacity = value;
    notifyListeners();
  }

  double get speed => _speed;
  set speed(double value) {
    if (_speed == value) return;
    _speed = value;
    notifyListeners();
  }

  double get area => _area;
  set area(double value) {
    if (_area == value) return;
    _area = value;
    notifyListeners();
  }

  bool get showTop => _showTop;
  set showTop(bool value) {
    if (_showTop == value) return;
    _showTop = value;
    notifyListeners();
  }

  bool get showBottom => _showBottom;
  set showBottom(bool value) {
    if (_showBottom == value) return;
    _showBottom = value;
    notifyListeners();
  }

  bool get showScroll => _showScroll;
  set showScroll(bool value) {
    if (_showScroll == value) return;
    _showScroll = value;
    notifyListeners();
  }



  double get verticalOffset => _verticalOffset;
  set verticalOffset(double value) {
    if (_verticalOffset == value) return;
    _verticalOffset = value;
    notifyListeners();
  }

  double get delay => _delay;
  set delay(double value) {
    if (_delay == value) return;
    _delay = value;
    notifyListeners();
  }

  bool get showOutline => _showOutline;
  set showOutline(bool value) {
    if (_showOutline == value) return;
    _showOutline = value;
    notifyListeners();
  }

  bool get showColor => _showColor;
  set showColor(bool value) {
    if (_showColor == value) return;
    _showColor = value;
    notifyListeners();
  }

  bool get rememberSource => _rememberSource;
  set rememberSource(bool value) {
    if (_rememberSource == value) return;
    _rememberSource = value;
    save();
    notifyListeners();
  }

  int get maxCount => _maxCount;
  set maxCount(int value) {
    if (_maxCount == value) return;
    _maxCount = value;
    notifyListeners();
  }

  double get lineSpacing => _lineSpacing;
  set lineSpacing(double value) {
    if (_lineSpacing == value) return;
    _lineSpacing = value;
    notifyListeners();
  }


  // === 列表操作 ===

  void addSource(DanmuSource source) {
    _sources.add(source);
    if (source.isActive) {
      for (final s in _sources) {
        if (s.id != source.id) {
          final index = _sources.indexOf(s);
          _sources[index] = s.copyWith(isActive: false);
        }
      }
    }
    save();
    notifyListeners();
  }

  void removeSource(String id) {
    _sources.removeWhere((s) => s.id == id);
    if (_sources.isNotEmpty && !sources.any((s) => s.isActive)) {
      _sources[0] = _sources[0].copyWith(isActive: true);
    }
    save();
    notifyListeners();
  }

  void selectSource(String id) {
    for (int i = 0; i < _sources.length; i++) {
       _sources[i] = _sources[i].copyWith(isActive: _sources[i].id == id);
    }
    save();
    notifyListeners();
  }

  void updateSource(DanmuSource source) {
    final index = _sources.indexWhere((s) => s.id == source.id);
    if (index != -1) {
      _sources[index] = source;
      if (source.isActive) {
        for (int i = 0; i < _sources.length; i++) {
          if (i != index) {
            _sources[i] = _sources[i].copyWith(isActive: false);
          }
        }
      }
      save();
      notifyListeners();
    }
  }

  // === 持久化 ===

  static const String _keySources = 'danmu_sources_json'; // 统一使用 cubit 的 key 以便共享
  static const String _keyAutoLoad = 'danmu_auto_load';
  static const String _keyFontSize = 'danmu_font_size';
  static const String _keyOpacity = 'danmu_opacity';
  static const String _keySpeed = 'danmu_speed';
  static const String _keyArea = 'danmu_area';
  static const String _keyShowTop = 'danmu_show_top';
  static const String _keyShowBottom = 'danmu_show_bottom';
  static const String _keyShowScroll = 'danmu_show_scroll';
  static const String _keyShowDanmu = 'danmu_show_danmu';

  static const String _keyVerticalOffset = 'danmu_vertical_offset';
  static const String _keyDelay = 'danmu_delay';
  static const String _keyShowOutline = 'danmu_show_outline';
  static const String _keyShowColor = 'danmu_show_color';
  static const String _keyRememberSource = 'remember_danmu_source'; // Unified key with cubit
  static const String _keyMaxCount = 'danmu_max_count';
  static const String _keyLineSpacing = 'danmu_line_spacing';

  // 旧版 Key 用于迁移
  static const String _keyOldApiUrl = 'danmu_api_url';
  static const String _keyOldToken = 'danmu_token';

  /// 重置为默认值
  void resetToDefault() {
    _fontSize = 16.0;
    _opacity = 1.0;
    _speed = 1.0;
    _area = 0.5;
    _showTop = true;
    _showBottom = true;
    _showScroll = true;
    _delay = 0.0;
    _showOutline = true;
    _showColor = true;
    _maxCount = 65;
    _lineSpacing = 1.35;
    save();
    notifyListeners();
  }

  /// 从 SharedPreferences 加载配置
  static Future<DanmuSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    
    // 1. 加载源列表
    List<DanmuSource> sources = [];
    final sourcesJson = prefs.getString(_keySources);
    if (sourcesJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(sourcesJson) as List<dynamic>;
        sources = decoded.map((e) => DanmuSource.fromJson(e as Map<String, dynamic>)).toList();
      } catch (e) {
        debugPrint('DanmuSettings: Failed to decode sources: $e');
      }
    }

    // 2. 迁移逻辑：如果列表为空，且存在旧版 API 地址，则创建一个新源
    if (sources.isEmpty) {
      final oldUrl = prefs.getString(_keyOldApiUrl) ?? '';
      if (oldUrl.isNotEmpty) {
        final oldToken = prefs.getString(_keyOldToken) ?? '';
        sources.add(DanmuSource(
          id: const Uuid().v4(),
          name: '默认弹幕源',
          url: oldUrl,
          token: oldToken,
          isActive: true,
        ));
      }
    }

    final rememberSource = prefs.getBool(_keyRememberSource) ?? true;
    
    // 如果“记住弹幕源”关闭，则在加载时强制将第一项设为激活状态（即不沿用上次的 isActive 状态）
    if (!rememberSource && sources.isNotEmpty) {
      for (int i = 0; i < sources.length; i++) {
        sources[i] = sources[i].copyWith(isActive: i == 0);
      }
    }


    final settings = DanmuSettings._(
      sources: sources,
      autoLoad: prefs.getBool(_keyAutoLoad) ?? true,
      fontSize: prefs.getDouble(_keyFontSize) ?? 16.0,
      opacity: prefs.getDouble(_keyOpacity) ?? 1.0,
      speed: prefs.getDouble(_keySpeed) ?? 1.0,
      area: prefs.getDouble(_keyArea) ?? 0.5,
      showTop: prefs.getBool(_keyShowTop) ?? true,
      showBottom: prefs.getBool(_keyShowBottom) ?? true,
      showScroll: prefs.getBool(_keyShowScroll) ?? true,
      showColor: prefs.getBool(_keyShowColor) ?? true,
      rememberSource: rememberSource, 
      maxCount: prefs.getInt(_keyMaxCount) ?? 65,
      lineSpacing: prefs.getDouble(_keyLineSpacing) ?? 1.35,
    );
    settings.showDanmu = prefs.getBool(_keyShowDanmu) ?? true;
    return settings;
  }

  /// 保存配置到 SharedPreferences
  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    
    final sourcesJson = jsonEncode(_sources.map((e) => e.toJson()).toList());
    await prefs.setString(_keySources, sourcesJson);
    
    // 同步保存一份旧版 Key 以保持兼容性 (可选，建议只给 `apiUrl` 存一次)
    if (selectedSource != null) {
      await prefs.setString(_keyOldApiUrl, selectedSource!.url);
      await prefs.setString(_keyOldToken, selectedSource!.token);
    }

    await prefs.setBool(_keyAutoLoad, autoLoad);
    await prefs.setDouble(_keyFontSize, fontSize);
    await prefs.setDouble(_keyOpacity, opacity);
    await prefs.setDouble(_keySpeed, speed);
    await prefs.setDouble(_keyArea, area);
    await prefs.setBool(_keyShowTop, showTop);
    await prefs.setBool(_keyShowBottom, showBottom);
    await prefs.setBool(_keyShowScroll, showScroll);
    await prefs.setBool(_keyShowDanmu, showDanmu);
    await prefs.setDouble(_keyVerticalOffset, verticalOffset);
    await prefs.setDouble(_keyDelay, delay);
    await prefs.setBool(_keyShowOutline, showOutline);
    await prefs.setBool(_keyShowColor, showColor);
    await prefs.setBool(_keyRememberSource, rememberSource);
    await prefs.setInt(_keyMaxCount, maxCount);
    await prefs.setDouble(_keyLineSpacing, lineSpacing);
  }

  /// 获取完整的 API URL（包含 token）
  String get fullApiUrl {
    final source = selectedSource;
    if (source == null || source.url.isEmpty) return '';
    String url = source.url;
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    // [迁移] v2 API 结构通常不直接接 token，但在 DanmuService 中会处理。
    // 这里保持兼容原有的 [url]/[token] 拼法，或者由 DanmuService 处理
    if (source.token.isNotEmpty) url = '$url/${source.token}';
    return url;
  }

  bool get isConfigured => apiUrl.isNotEmpty;
  
  bool get hideTop => !showTop;
  bool get hideBottom => !showBottom;
  bool get hideScroll => !showScroll;
}
