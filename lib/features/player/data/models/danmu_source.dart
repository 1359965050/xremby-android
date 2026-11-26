import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

/// 弹幕源配置模型
class DanmuSource extends Equatable {
  const DanmuSource({
    required this.id,
    required this.name,
    required this.url,
    this.token = '',
    this.isActive = false,
  });

  /// 转换旧版 JSON
  factory DanmuSource.fromJson(Map<String, dynamic> json) => DanmuSource(
        id: json['id'] as String? ?? const Uuid().v4(),
        name: json['name'] as String? ?? '未命名源',
        url: (json['apiUrl'] ?? json['url']) as String? ?? '',
        token: (json['token'] ?? '') as String,
        isActive: (json['isActive'] ?? json['isDefault']) as bool? ?? false,
      );

  final String id;
  final String name;
  final String url;
  final String token;
  final bool isActive;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'url': url,
        'token': token,
        'isActive': isActive,
      };

  DanmuSource copyWith({
    String? name,
    String? url,
    String? token,
    bool? isActive,
  }) =>
      DanmuSource(
        id: id,
        name: name ?? this.name,
        url: url ?? this.url,
        token: token ?? this.token,
        isActive: isActive ?? this.isActive,
      );

  @override
  List<Object?> get props => [id, name, url, token, isActive];
}
