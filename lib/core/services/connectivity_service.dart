import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 网络连接状态
enum ConnectionStatus {
  /// 已连接 (WiFi 或移动网络)
  connected,

  /// WiFi 连接
  wifi,

  /// 移动网络连接
  mobile,

  /// 无网络连接
  disconnected,

  /// 状态未知
  unknown,
}

/// 网络变化事件（包含同类型网络切换，例如 WiFi A -> WiFi B）
class NetworkChangeEvent {
  const NetworkChangeEvent({
    required this.isConnected,
    required this.isNetworkSwitch,
    required this.reason,
  });

  final bool isConnected;
  final bool isNetworkSwitch;
  final String reason;
}

/// 连接监控服务
///
/// 提供网络连接状态监控和变化通知
class ConnectivityService {
  ConnectivityService({required LogService logger, Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity(),
      _logger = logger;

  static const EventChannel _networkEventChannel = EventChannel(
    'com.xianren.xremby/network',
  );

  final Connectivity _connectivity;
  final LogService _logger;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  StreamSubscription<dynamic>? _nativeSubscription;
  final StreamController<ConnectionStatus> _statusController =
      StreamController<ConnectionStatus>.broadcast();
  final StreamController<NetworkChangeEvent> _networkChangeController =
      StreamController<NetworkChangeEvent>.broadcast();

  ConnectionStatus _currentStatus = ConnectionStatus.unknown;
  bool _isInitialized = false;

  /// 初始化连接监控
  Future<void> initialize() async {
    if (_isInitialized) return;

    _logger.d('正在初始化连接监控服务...', tag: 'Connectivity');

    // 获取初始状态
    await _checkConnectivity();

    // 监听连接变化
    _subscription = _connectivity.onConnectivityChanged.listen(
      _handleConnectivityChange,
      onError: (Object error) {
        _logger.e('连接监控错误', tag: 'Connectivity', error: error);
      },
    );

    // 监听 Android 原生默认网络变化（可精确感知 WiFi -> 另一个 WiFi 的同类型切换）
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        _nativeSubscription = _networkEventChannel
            .receiveBroadcastStream()
            .listen(
              _handleNativeNetworkEvent,
              onError: (Object error) {
                if (error is! MissingPluginException) {
                  _logger.w('原生网络监听异常: $error', tag: 'Connectivity');
                }
              },
            );
      } catch (e) {
        _logger.w('跳过原生网络监听注册: $e', tag: 'Connectivity');
      }
    }

    _isInitialized = true;
    _logger.i('连接监控服务已启动，当前状态: $_currentStatus', tag: 'Connectivity');
  }

  /// 检查当前连接状态
  Future<ConnectionStatus> _checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _currentStatus = _mapConnectivityResults(results);
      _statusController.add(_currentStatus);
      return _currentStatus;
    } catch (e) {
      _logger.e('检查连接状态失败', tag: 'Connectivity', error: e);
      _currentStatus = ConnectionStatus.unknown;
      return _currentStatus;
    }
  }

  /// 处理连接变化
  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final newStatus = _mapConnectivityResults(results);

    if (newStatus != _currentStatus) {
      final oldStatus = _currentStatus;
      _currentStatus = newStatus;
      _statusController.add(_currentStatus);

      _logger.i('网络状态变化: $oldStatus -> $newStatus', tag: 'Connectivity');

      // 记录重连或断开事件
      if (oldStatus == ConnectionStatus.disconnected &&
          newStatus != ConnectionStatus.disconnected) {
        _logger.i('网络已恢复连接', tag: 'Connectivity');
      } else if (newStatus == ConnectionStatus.disconnected) {
        _logger.w('网络连接已断开', tag: 'Connectivity');
      }

      _networkChangeController.add(
        NetworkChangeEvent(
          isConnected: isConnected,
          isNetworkSwitch: isConnected,
          reason: 'connectivity:$oldStatus->$newStatus',
        ),
      );
    }
  }

  /// 处理 Android 原生默认网络切换回调
  void _handleNativeNetworkEvent(dynamic rawEvent) {
    if (rawEvent is! Map) return;
    final type = rawEvent['type'] as String?;
    final connected = rawEvent['connected'] as bool? ?? false;

    if (type == 'lost' || !connected) {
      if (_currentStatus != ConnectionStatus.disconnected) {
        _currentStatus = ConnectionStatus.disconnected;
        _statusController.add(_currentStatus);
        _logger.w('原生网络回调：默认网络已断开', tag: 'Connectivity');
      }
      _networkChangeController.add(
        const NetworkChangeEvent(
          isConnected: false,
          isNetworkSwitch: false,
          reason: 'android:lost',
        ),
      );
      return;
    }

    if (type == 'available' || type == 'link_changed') {
      if (_currentStatus == ConnectionStatus.disconnected ||
          _currentStatus == ConnectionStatus.unknown) {
        _currentStatus = ConnectionStatus.connected;
        _statusController.add(_currentStatus);
      }
      _logger.i('原生网络回调：检测到网络切换 ($type)', tag: 'Connectivity');
      unawaited(_checkConnectivity());
      _networkChangeController.add(
        NetworkChangeEvent(
          isConnected: true,
          isNetworkSwitch: true,
          reason: 'android:$type',
        ),
      );
    }
  }

  /// 映射连接结果到状态
  ConnectionStatus _mapConnectivityResults(List<ConnectivityResult> results) {
    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      return ConnectionStatus.disconnected;
    }

    if (results.contains(ConnectivityResult.wifi)) {
      return ConnectionStatus.wifi;
    }

    if (results.contains(ConnectivityResult.mobile)) {
      return ConnectionStatus.mobile;
    }

    if (results.contains(ConnectivityResult.ethernet) ||
        results.contains(ConnectivityResult.vpn)) {
      return ConnectionStatus.connected;
    }

    return ConnectionStatus.connected;
  }

  /// 是否已初始化
  bool get isInitialized => _isInitialized;

  /// 当前连接状态
  ConnectionStatus get currentStatus => _currentStatus;

  /// 是否已连接
  bool get isConnected =>
      _currentStatus != ConnectionStatus.disconnected &&
      _currentStatus != ConnectionStatus.unknown;

  /// 是否使用 WiFi
  bool get isWifi => _currentStatus == ConnectionStatus.wifi;

  /// 是否使用移动网络
  bool get isMobile => _currentStatus == ConnectionStatus.mobile;

  /// 连接状态流
  Stream<ConnectionStatus> get statusStream => _statusController.stream;

  /// 网络切换事件流（含同类型网络切换）
  Stream<NetworkChangeEvent> get networkChangeStream =>
      _networkChangeController.stream;

  /// 手动刷新连接状态
  Future<ConnectionStatus> refresh() async {
    _logger.d('刷新连接状态', tag: 'Connectivity');
    return _checkConnectivity();
  }

  /// 等待网络恢复
  ///
  /// [timeout] 超时时间
  /// 返回 true 表示网络已恢复，false 表示超时
  Future<bool> waitForConnection({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (isConnected) return true;

    _logger.d('等待网络恢复...', tag: 'Connectivity');

    try {
      await statusStream
          .firstWhere(
            (status) =>
                status != ConnectionStatus.disconnected &&
                status != ConnectionStatus.unknown,
          )
          .timeout(timeout);
      return true;
    } catch (e) {
      _logger.w('等待网络恢复超时', tag: 'Connectivity');
      return false;
    }
  }

  /// 释放资源
  void dispose() {
    _subscription?.cancel();
    _nativeSubscription?.cancel();
    _statusController.close();
    _networkChangeController.close();
    _isInitialized = false;
    _logger.d('连接监控服务已停止', tag: 'Connectivity');
  }
}
