import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/home_component.dart';

/// 首页布局管理服务
class HomeLayoutService extends ChangeNotifier {
  HomeLayoutService(this._prefs) {
    load();
  }

  static const String _storageKey = 'home_layout_config';
  final SharedPreferences _prefs;

  List<HomeComponent> _components = [];
  List<HomeComponent> get components => List.unmodifiable(_components);

  /// 预加载基础布局（不需要等待库列表）
  void load() {
    final savedJson = _prefs.getString(_storageKey);
    List<HomeComponent> source = [];

    if (savedJson != null) {
      try {
        source = decodeHomeLayout(savedJson);
      } catch (e) {
        debugPrint('Failed to decode home layout: $e');
      }
    }

    _components = _syncWithLibraries(source, []);
    notifyListeners();
  }

  /// 初始化并同步当前激活的媒体库
  Future<void> init(List<EmbyItem> libraries) async {
    final savedJson = _prefs.getString(_storageKey);
    List<HomeComponent> source = [];

    if (savedJson != null) {
      try {
        source = decodeHomeLayout(savedJson);
      } catch (e) {
        debugPrint('Failed to decode home layout: $e');
      }
    }

    _components = _syncWithLibraries(source, libraries);
    notifyListeners();
  }

  /// 同步本地配置与服务器当前的媒体库
  List<HomeComponent> _syncWithLibraries(List<HomeComponent> source, List<EmbyItem> libraries) {
    final result = List<HomeComponent>.from(source);

    // 1. 确保基础组件存在（轮播、媒体库、继续观看）
    final baseConfigs = [
      (id: 'carousel', type: HomeComponentType.carousel, title: '精选推荐'),
      (id: 'library', type: HomeComponentType.library, title: '我的媒体库'),
      (id: 'resume', type: HomeComponentType.resume, title: '继续观看'),
    ];

    for (var i = 0; i < baseConfigs.length; i++) {
      final config = baseConfigs[i];
      final index = result.indexWhere((c) => c.id == config.id);
      
      if (index == -1) {
        // 如果不存在，按默认顺序插入到起始位置（仅在首次初始化或配置损坏时发生）
        result.insert(i, HomeComponent(
          id: config.id, 
          type: config.type, 
          title: config.title,
        ));
      } else {
        // 如果存在，强制置为可见，并同步标题
        result[index] = result[index].copyWith(
          title: config.title,
          isVisible: true,
        );
      }
    }

    // 2. 清理失效的最新内容（仅在明确获取到库列表时执行）
    if (libraries.isNotEmpty) {
      result.removeWhere((c) => 
        c.type == HomeComponentType.latest && 
        c.libraryId != null &&
        !libraries.any((l) => l.id == c.libraryId)
      );
    }

    // 3. 补全或同步缺失的媒体库最新内容
    for (final lib in libraries) {
      final latestId = 'latest_${lib.id}';
      final index = result.indexWhere((c) => c.id == latestId);
      
      if (index == -1) {
        result.add(HomeComponent(
          id: latestId,
          type: HomeComponentType.latest,
          libraryId: lib.id,
          title: lib.name,
        ));
      } else {
        // 同步最新的库名称（防止更名后显示旧名称）
        result[index] = result[index].copyWith(title: lib.name);
      }
    }

    return result;
  }

  /// 重新排序并保存
  Future<void> reorder(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = _components.removeAt(oldIndex);
    _components.insert(newIndex, item);
    
    await _save();
    notifyListeners();
  }

  /// 保存到本地
  Future<void> _save() async {
    await _prefs.setString(_storageKey, encodeHomeLayout(_components));
  }

  /// 重置为默认
  Future<void> reset(List<EmbyItem> libraries) async {
    _components = _syncWithLibraries([], libraries);
    await _save();
    notifyListeners();
  }
}
