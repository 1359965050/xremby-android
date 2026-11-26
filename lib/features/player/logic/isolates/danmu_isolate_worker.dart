import 'dart:async';
import 'dart:collection';
import 'dart:isolate';

import 'package:xremby/features/player/data/models/danmaku_isolate_models.dart';
import 'package:xremby/features/player/vendor/danmaku_vendor.dart';

/// 弹幕 Isolate 的入口函数
void danmakuIsolateEntry(SendPort coordinatorSendPort) {
  final workerReceivePort = ReceivePort();
  
  // 1. 将自己的 SendPort 发送回 UI 线程
  coordinatorSendPort.send(workerReceivePort.sendPort);

  // 2. 初始化 Worker
  final worker = DanmakuIsolateWorker(
    sendPort: coordinatorSendPort,
    receivePort: workerReceivePort,
  );
  worker.start();
}

/// 弹幕 Isolate 逻辑实现
class DanmakuIsolateWorker {
  DanmakuIsolateWorker({
    required this.sendPort,
    required this.receivePort,
  });

  final SendPort sendPort;
  final ReceivePort receivePort;

  // 状态
  final SplayTreeMap<int, List<DanmakuItemData>> _timeline = SplayTreeMap();
  final Map<int, DanmakuItemData> _activeItems = {};
  final Map<int, DanmakuItemData> _trackLastItems = {};
  
  int _currentTime = 0;
  bool _isPlaying = false;
  double _playbackRate = 1.0;
  double _canvasWidth = 1920.0;
  double _canvasHeight = 1080.0;
  
  final DanmakuOption _options = DanmakuOption();
  Timer? _ticker;

  void start() {
    receivePort.listen((dynamic message) {
      if (message is DanmakuIsolateCommand) {
        _handleCommand(message);
      }
    }, onDone: _stopTicker);
  }

  void _handleCommand(DanmakuIsolateCommand cmd) {
    switch (cmd.type) {
      case DanmakuIsolateCommandType.init:
        final map = cmd.data as Map;
        _canvasWidth = (map['width'] as num).toDouble();
        _canvasHeight = (map['height'] as num).toDouble();
        break;
      case DanmakuIsolateCommandType.spawn:
        final item = cmd.data as DanmakuItemData;
        _timeline.putIfAbsent(item.time, () => []).add(item);
        break;
      case DanmakuIsolateCommandType.updateTime:
        _updateClock(cmd.timestamp ?? 0);
        break;
      case DanmakuIsolateCommandType.seek:
        _handleSeek(cmd.timestamp ?? 0);
        break;
      case DanmakuIsolateCommandType.pause:
        _isPlaying = false;
        _stopTicker();
        break;
      case DanmakuIsolateCommandType.resume:
        _isPlaying = true;
        _startTicker();
        break;
      case DanmakuIsolateCommandType.speed:
        _playbackRate = (cmd.data as num).toDouble();
        break;
      case DanmakuIsolateCommandType.options:
        // 此处应同步配置
        break;
      case DanmakuIsolateCommandType.clear:
        _activeItems.clear();
        _trackLastItems.clear();
        break;
      case DanmakuIsolateCommandType.dispose:
        _stopTicker();
        break;
    }
  }

  void _updateClock(int timeMs) {
    // 处理时间脉冲，逻辑与 vendor.dart 类似
    final start = _currentTime;
    final end = timeMs;
    _currentTime = timeMs;

    if (end > start) {
      final keys = _timeline.keys
          .skipWhile((k) => k < start)
          .takeWhile((k) => k <= end);

      for (final k in keys) {
        final list = _timeline[k];
        if (list != null) {
          for (final item in list) {
            if (!_activeItems.containsKey(item.id)) {
              _spawnItem(item);
            }
          }
        }
      }
    }
  }

  void _spawnItem(DanmakuItemData item) {
    // 轨道分配算法 (Collision Detection)
    final double lineHeight = _options.fontSize * _options.lineSpacing;
    final double topOffset = _canvasHeight * _options.topMargin;
    final double availableHeight = (_canvasHeight - topOffset - (_canvasHeight * _options.bottomMargin)) * _options.area;
    final int maxTracks = (availableHeight / lineHeight).floor();

    if (maxTracks <= 0) return;

    int bestTrack = -1;
    final double safeGap = _options.fontSize * 2.5;

    for (int i = 0; i < maxTracks; i++) {
        final last = _trackLastItems[i];
        if (last == null || !_activeItems.containsKey(last.id)) {
            bestTrack = i;
            break;
        }

        // 简化的 x 坐标估算 (目前在 Isolate 中维护 x)
        final double currentGap = _canvasWidth - (last.runtimeX + last.width);
        if (currentGap > safeGap) {
            bestTrack = i;
            break;
        }
    }

    if (bestTrack != -1) {
        // 计算补全偏移 (防止跳转时的位移偏差)
        final int ageMs = _currentTime - item.time;
        double distance = 0;
        if (ageMs > 0) {
            final speedPerMs = (2.0 * _options.speed * _playbackRate * 0.95) / 16.66;
            distance = ageMs * speedPerMs;
        }

        item.runtimeX = _canvasWidth - distance;
        item.runtimeY = topOffset + (bestTrack * lineHeight) + 2;
        _activeItems[item.id] = item;
        _trackLastItems[bestTrack] = item;
    }
  }

  void _handleSeek(int timeMs) {
    _activeItems.clear();
    _trackLastItems.clear();
    _currentTime = timeMs;
  }

  void _startTicker() {
    _stopTicker();
    // 模拟 Ticker，每 ~16ms 发一帧快照包
    _ticker = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!_isPlaying) return;
      _tickFrame();
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _tickFrame() {
    const double dt = 1.0;
    final double speed = 2.0 * _options.speed * dt * _playbackRate * 0.95;

    final List<DanmakuDrawCommand> drawCommands = [];
    final idsToRemove = <int>[];

    _activeItems.forEach((id, item) {
      item.runtimeX -= speed;
      if (item.runtimeX + item.width < 0) {
        idsToRemove.add(id);
      } else {
        drawCommands.add(DanmakuDrawCommand(
          id: id,
          x: item.runtimeX,
          y: item.runtimeY,
          type: item.type,
        ));
      }
    });

    idsToRemove.forEach(_activeItems.remove);

    // 回传快照包
    sendPort.send(DanmakuFrameSnapshot(
      commands: drawCommands,
      currentTime: _currentTime,
    ));
  }
}

/// 扩展 DanmakuItemData 以持有运行中的位置信息 (Isolate 专用)
extension on DanmakuItemData {
  static final _xMap = Expando<double>();
  static final _yMap = Expando<double>();

  double get runtimeX => _xMap[this] ?? 0.0;
  set runtimeX(double value) => _xMap[this] = value;

  double get runtimeY => _yMap[this] ?? 0.0;
  set runtimeY(double value) => _yMap[this] = value;
}
