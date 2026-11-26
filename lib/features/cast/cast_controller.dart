import 'dart:async';
import 'package:dlna_dart/dlna.dart';
import 'package:flutter/foundation.dart';

/// 投屏协议类型
enum CastProtocolType {
  dlna,
  airplay,
  chromecast,
}

/// 统一的投屏设备抽象契约
abstract class CastDevice {
  String get id;
  String get name;
  String get description;
  CastProtocolType get protocol;

  Future<void> setUrl(String url, {String title = ''});
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> seek(String position);
}

/// DLNA 协议的设备包装实现
class DlnaCastDevice implements CastDevice {
  DlnaCastDevice(this.device);

  final DLNADevice device;

  @override
  String get id => device.info.URLBase;

  @override
  String get name => device.info.friendlyName;

  @override
  String get description => 'DLNA • ${device.info.deviceType}';

  @override
  CastProtocolType get protocol => CastProtocolType.dlna;

  @override
  Future<void> setUrl(String url, {String title = ''}) => device.setUrl(url, title: title);

  @override
  Future<void> play() => device.play();

  @override
  Future<void> pause() => device.pause();

  @override
  Future<void> stop() => device.stop();

  @override
  Future<void> seek(String position) => device.seek(position);
}

/// 投屏控制器（仅保留真实可发现设备，不注入模拟设备）
class CastController extends ChangeNotifier {
  final DLNAManager _dlnaManager = DLNAManager();
  List<CastDevice> _devices = [];
  CastDevice? _selectedDevice;
  bool _isSearching = false;
  bool _isDisposed = false;

  StreamSubscription<Map<String, DLNADevice>>? _searchSubscription;
  Timer? _searchTimeoutTimer;

  List<CastDevice> get devices => _devices;
  CastDevice? get selectedDevice => _selectedDevice;
  bool get isSearching => _isSearching;
  bool get isConnected => _selectedDevice != null;

  Future<void> startSearch() async {
    _searchTimeoutTimer?.cancel();
    _devices = [];
    _isSearching = true;
    notifyListeners();

    try {
      // 启动真实的 DLNA 局域网搜索
      final manager = await _dlnaManager.start();
      await _searchSubscription?.cancel();
      _searchSubscription = manager.devices.stream.listen((deviceMap) {
        if (_isDisposed) return;
        final dlnaList = deviceMap.values.map(DlnaCastDevice.new).toList();
        _mergeDevices(dlnaList, CastProtocolType.dlna);
      });
    } catch (e) {
      debugPrint('DLNA Search Error: $e');
      _isSearching = false;
      if (!_isDisposed) {
        notifyListeners();
      }
      return;
    }

    // 搜索 30 秒超时自动停止
    _searchTimeoutTimer = Timer(const Duration(seconds: 30), () {
      if (!_isDisposed && _isSearching) {
        unawaited(stopSearch());
      }
    });
  }

  void _mergeDevices(List<CastDevice> newDevices, CastProtocolType? filterType) {
    // 过滤同类型旧设备，保留其他协议设备
    final filteredList = _devices.where((d) {
      if (filterType != null) {
        return d.protocol != filterType;
      }
      return !newDevices.any((n) => n.id == d.id);
    }).toList();

    _devices = [...filteredList, ...newDevices];
    notifyListeners();
  }

  Future<void> stopSearch() async {
    _searchTimeoutTimer?.cancel();
    _searchTimeoutTimer = null;
    
    await _searchSubscription?.cancel();
    _searchSubscription = null;

    try {
      await _dlnaManager.stop();
    } catch (_) {}

    _isSearching = false;
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  Future<void> connectToDevice(CastDevice device) async {
    _selectedDevice = device;
    notifyListeners();
  }

  void disconnect() {
    _selectedDevice = null;
    notifyListeners();
  }

  Future<void> castUrl(String url, {String title = ''}) async {
    if (_selectedDevice == null) return;
    try {
      await _selectedDevice!.setUrl(url, title: title);
      await _selectedDevice!.play();
    } catch (e) {
      debugPrint('Cast Error: $e');
    }
  }

  Future<void> pause() async {
    await _selectedDevice?.pause();
  }

  Future<void> play() async {
    await _selectedDevice?.play();
  }

  Future<void> stop() async {
    await _selectedDevice?.stop();
    disconnect();
  }

  Future<void> seek(Duration position) async {
    // 格式化 Duration 为 HH:MM:SS
    final result = [
      position.inHours,
      position.inMinutes.remainder(60),
      position.inSeconds.remainder(60),
    ].map((seg) => seg.toString().padLeft(2, '0')).join(':');

    await _selectedDevice?.seek(result);
  }

  @override
  void dispose() {
    _isDisposed = true;
    _searchTimeoutTimer?.cancel();
    _searchSubscription?.cancel();
    super.dispose();
  }
}
