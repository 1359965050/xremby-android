import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:meta/meta.dart';

/// 服务器配置数据模型
///
/// 描述一个 Emby 媒体服务器的连接信息和用户凭据。
/// [serverId] 使用 baseUrl 的 SHA256 哈希值，用于后端求片数据的服务器隔离。
@immutable
class ServerProfile {
  const ServerProfile({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.userId,
    required this.userName,
    required this.accessToken,
    this.sessionId,
    this.isAdmin = false,
    required this.lastUsed,
    this.movieCount,
    this.seriesCount,
    this.statsLastUpdated,
    this.remark,
  });

  /// 从 JSON Map 反序列化
  factory ServerProfile.fromJson(Map<String, dynamic> json) => ServerProfile(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        baseUrl: json['baseUrl'] as String,
        userId: json['userId'] as String,
        userName: json['userName'] as String? ?? '',
        accessToken: json['accessToken'] as String,
        sessionId: json['sessionId'] as String?,
        isAdmin: json['isAdmin'] as bool? ?? false,
        lastUsed: json['lastUsed'] != null
            ? DateTime.parse(json['lastUsed'] as String)
            : DateTime.now(),
        movieCount: json['movieCount'] as int?,
        seriesCount: json['seriesCount'] as int?,
        statsLastUpdated: json['statsLastUpdated'] != null
            ? DateTime.parse(json['statsLastUpdated'] as String)
            : null,
        remark: json['remark'] as String?,
      );

  /// 唯一标识（UUID）
  final String id;

  /// 用户自定义名称（如 "家里的Emby"）
  final String name;

  /// 服务器完整地址 (例: http://192.168.1.100:8096)
  final String baseUrl;

  /// Emby 用户 ID
  final String userId;

  /// Emby 用户名
  final String userName;

  /// API 访问令牌
  final String accessToken;

  /// 会话 ID（可选）
  final String? sessionId;

  /// 是否管理员
  final bool isAdmin;


  /// 最后使用时间
  final DateTime lastUsed;

  /// 媒体库统计：电影总数
  final int? movieCount;

  /// 媒体库统计：剧集总数
  final int? seriesCount;
  
  /// 媒体库统计：最后更新时间
  final DateTime? statsLastUpdated;

  /// 用户备注
  final String? remark;

  /// 服务器标识 — baseUrl 的 SHA256 哈希值
  /// 用于后端求片数据的服务器隔离
  String get serverId {
    final bytes = utf8.encode(baseUrl.toLowerCase().trim());
    return sha256.convert(bytes).toString();
  }

  /// 序列化为 JSON Map
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'baseUrl': baseUrl,
        'userId': userId,
        'userName': userName,
        'accessToken': accessToken,
        'sessionId': sessionId,
        'isAdmin': isAdmin,
        'lastUsed': lastUsed.toIso8601String(),
        'movieCount': movieCount,
        'seriesCount': seriesCount,
        'statsLastUpdated': statsLastUpdated?.toIso8601String(),
        'remark': remark,
      };

  /// 创建一个副本并覆盖指定字段
  ServerProfile copyWith({
    String? id,
    String? name,
    String? baseUrl,
    String? userId,
    String? userName,
    String? accessToken,
    String? sessionId,
    bool? isAdmin,
    DateTime? lastUsed,
    int? movieCount,
    int? seriesCount,
    DateTime? statsLastUpdated,
    String? remark,
  }) =>
      ServerProfile(
        id: id ?? this.id,
        name: name ?? this.name,
        baseUrl: baseUrl ?? this.baseUrl,
        userId: userId ?? this.userId,
        userName: userName ?? this.userName,
        accessToken: accessToken ?? this.accessToken,
        sessionId: sessionId ?? this.sessionId,
        isAdmin: isAdmin ?? this.isAdmin,
        lastUsed: lastUsed ?? this.lastUsed,
        movieCount: movieCount ?? this.movieCount,
        seriesCount: seriesCount ?? this.seriesCount,
        statsLastUpdated: statsLastUpdated ?? this.statsLastUpdated,
        remark: remark ?? this.remark,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ServerProfile &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ServerProfile(name: $name, baseUrl: $baseUrl, user: $userName)';
}
