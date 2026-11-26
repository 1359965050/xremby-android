import 'dart:convert';
import 'package:flutter/foundation.dart';

/// 首页组件类型
enum HomeComponentType {
  /// 媒体库列表
  library('library'),
  
  /// 继续观看
  resume('resume'),
  
  /// 特定媒体库的最新内容
  latest('latest'),
  
  /// 轮播图
  carousel('carousel');

  const HomeComponentType(this.value);
  final String value;

  static HomeComponentType fromString(String val) => HomeComponentType.values.firstWhere(
    (e) => e.value == val,
    orElse: () => HomeComponentType.library,
  );
}

/// 首页组件配置模型
@immutable
class HomeComponent {
  const HomeComponent({
    required this.id,
    required this.type,
    this.libraryId,
    required this.title,
    this.isVisible = true,
  });

  factory HomeComponent.fromJson(Map<String, dynamic> json) => HomeComponent(
    id: json['id'] as String,
    type: HomeComponentType.fromString(json['type'] as String),
    libraryId: json['libraryId'] as String?,
    title: json['title'] as String? ?? '',
    isVisible: json['isVisible'] as bool? ?? true,
  );

  /// 唯一标识符 (对于 latest 类型，通常是 type+libraryId)
  final String id;
  
  /// 组件类型
  final HomeComponentType type;
  
  /// 关联的媒体库 ID (仅当类型为 latest 或 library 时有效)
  final String? libraryId;
  
  /// 显示标题
  final String title;

  /// 是否可见
  final bool isVisible;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.value,
    'libraryId': libraryId,
    'title': title,
    'isVisible': isVisible,
  };

  HomeComponent copyWith({
    String? id,
    HomeComponentType? type,
    String? libraryId,
    String? title,
    bool? isVisible,
  }) => HomeComponent(
    id: id ?? this.id,
    type: type ?? this.type,
    libraryId: libraryId ?? this.libraryId,
    title: title ?? this.title,
    isVisible: isVisible ?? this.isVisible,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeComponent &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// 用于在 SharedPreferences 中序列化列表的辅助工具
String encodeHomeLayout(List<HomeComponent> components) =>
    jsonEncode(components.map((c) => c.toJson()).toList());

List<HomeComponent> decodeHomeLayout(String jsonStr) {
  final List<dynamic> list = jsonDecode(jsonStr) as List<dynamic>;
  return list.map((item) => HomeComponent.fromJson(item as Map<String, dynamic>)).toList();
}
