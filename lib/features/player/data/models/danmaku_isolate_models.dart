import 'package:flutter/material.dart';
import 'package:xremby/features/player/vendor/danmaku_vendor.dart';

/// 跨 Isolate 通讯的指令类型
enum DanmakuIsolateCommandType {
  init,           // 初始化 (屏幕尺寸等)
  spawn,          // 发射/注入新弹幕
  updateTime,     // 时间脉冲
  seek,           // 跳转
  pause,          // 暂停
  resume,         // 恢复
  speed,          // 播放倍速变更
  options,        // 样式配置变更
  clear,          // 清屏
  dispose,        // 销毁
}

/// 发往 Isolate 的封装指令
class DanmakuIsolateCommand {
  DanmakuIsolateCommand({
    required this.type,
    this.data,
    this.timestamp,
  });

  final DanmakuIsolateCommandType type;
  final dynamic data;
  final int? timestamp;
}

/// UI 线程传给 Isolate 的基础弹幕数据
/// 必须排除所有 Engine 相关的对象 (如 TextPainter)
class DanmakuItemData {
  DanmakuItemData({
    required this.id,
    required this.text,
    required this.time,
    required this.color,
    required this.type,
    required this.width,
  });

  final int id;
  final String text;
  final int time;
  final Color color;
  final DanmakuItemType type;
  final double width;
}

/// Isolate 传回 UI 线程的渲染绘图指令
/// 追求极致轻量化
class DanmakuDrawCommand {
  DanmakuDrawCommand({
    required this.id,
    required this.x,
    required this.y,
    required this.type,
  });

  final int id;
  final double x;
  final double y;
  final DanmakuItemType type;
}

/// 每一帧的快照包
class DanmakuFrameSnapshot {
  DanmakuFrameSnapshot({
    required this.commands,
    required this.currentTime,
  });

  final List<DanmakuDrawCommand> commands;
  final int currentTime;
}
