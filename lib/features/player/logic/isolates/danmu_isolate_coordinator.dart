import 'dart:isolate';

import 'package:flutter/material.dart';

import 'package:xremby/features/player/data/models/danmaku_isolate_models.dart';
import 'package:xremby/features/player/logic/isolates/danmu_isolate_worker.dart';
import 'package:xremby/features/player/vendor/danmaku_vendor.dart';

/// 弹幕 Isolate 协调器 (UI 线程)
class DanmakuIsolateCoordinator {
  DanmakuIsolateCoordinator({required this.option});

  final DanmakuOption option;
  
  Isolate? _isolate;
  ReceivePort? _receivePort;
  SendPort? _sendPort;
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  // 渲染信号源
  final ValueNotifier<DanmakuFrameSnapshot?> frameNotifier = ValueNotifier(null);

  // 活跃弹幕映射表 (ID -> Item)
  final Map<int, DanmakuItem> _activeItemMap = {};
  Map<int, DanmakuItem> get activeItemMap => _activeItemMap;

  // 弹幕 ID 计数器
  int _idCounter = 0;

  Future<void> init(double width, double height) async {
    _receivePort = ReceivePort();
    
    // 监听来自 Isolate 的快照数据
    _receivePort!.listen((message) {
      if (message is SendPort) {
        _sendPort = message;
        _isInitialized = true;
        _sendPort!.send(DanmakuIsolateCommand(
          type: DanmakuIsolateCommandType.init,
          data: {'width': width, 'height': height},
        ));
      } else if (message is DanmakuFrameSnapshot) {
        // 清理过期不再渲染的项
        final currentIds = message.commands.map((e) => e.id).toSet();
        _activeItemMap.removeWhere((id, _) => !currentIds.contains(id));
        
        frameNotifier.value = message;
      }
    });

    _isolate = await Isolate.spawn(
      danmakuIsolateEntry,
      _receivePort!.sendPort,
    );
  }

  /// 发射新弹幕 (触发 UI 线程 Layout)
  void spawnItems(List<DanmakuItem> items) {
    if (!_isInitialized) return;

    for (final item in items) {
       final id = ++_idCounter;
       item.id = id;

       // 1. 立即在 UI 线程进行 Text Layout 以获取宽度
       _layoutItem(item);

       // 2. 存储映射关系，供渲染器使用
       _activeItemMap[id] = item;

       // 3. 将数据与宽度打包发给 Isolate
       _sendPort?.send(DanmakuIsolateCommand(
         type: DanmakuIsolateCommandType.spawn,
         data: DanmakuItemData(
           id: id,
           text: item.text,
           time: item.time,
           color: item.color,
           type: item.type,
           width: item.width,
         ),
       ));
    }
  }

  void _layoutItem(DanmakuItem item) {
     if (item.cachedPainter != null) return;

     final painter = TextPainter(
        text: TextSpan(
            text: item.text,
            style: TextStyle(
                fontSize: option.fontSize,
                fontWeight: FontWeight.bold,
                color: item.color,
                shadows: option.showOutline
                   ? const [
                       Shadow(offset: Offset(0.5, 0.5), blurRadius: 2),
                       Shadow(offset: Offset(1.0, 1.0)),
                       Shadow(offset: Offset(-0.5, -0.5)),
                     ]
                   : null,
            ),
        ),
        textDirection: TextDirection.ltr,
     );
     painter.layout();
     item.cachedPainter = painter;
     item.width = painter.width;
     item.measured = true;
  }

  void updateTime(int timeMs) {
    _sendPort?.send(DanmakuIsolateCommand(
      type: DanmakuIsolateCommandType.updateTime,
      timestamp: timeMs,
    ));
  }

  void seek(int timeMs) {
    _sendPort?.send(DanmakuIsolateCommand(
      type: DanmakuIsolateCommandType.seek,
      timestamp: timeMs,
    ));
  }

  void pause() {
    _sendPort?.send(DanmakuIsolateCommand(type: DanmakuIsolateCommandType.pause));
  }

  void resume() {
    _sendPort?.send(DanmakuIsolateCommand(type: DanmakuIsolateCommandType.resume));
  }

  void setPlaybackRate(double rate) {
    _sendPort?.send(DanmakuIsolateCommand(
        type: DanmakuIsolateCommandType.speed,
        data: rate,
    ));
  }

  void clear() {
    _sendPort?.send(DanmakuIsolateCommand(type: DanmakuIsolateCommandType.clear));
  }

  void dispose() {
    _sendPort?.send(DanmakuIsolateCommand(type: DanmakuIsolateCommandType.dispose));
    _isolate?.kill(priority: Isolate.immediate);
    _receivePort?.close();
    frameNotifier.dispose();
  }
}
