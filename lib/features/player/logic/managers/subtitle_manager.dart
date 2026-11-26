import 'package:flutter/material.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/player/core/subtitle_style.dart';
import 'package:xremby/features/player/data/models/subtitle_style.dart';

/// 字幕管理器，专门处理字幕的加载、偏移和样式保存
class SubtitleManager {
  SubtitleManager({required this.subtitleStyleService});
  final SubtitleStyleService subtitleStyleService;

  // 字幕样式
  SubtitleStyle _subtitleStyle = SubtitleStyle(
    backgroundColor: Colors.black.withValues(alpha: 0.5),
  );

  // 字幕延迟
  Duration _subtitleDelay = Duration.zero;

  /// 初始化字幕管理器
  Future<void> initialize() async {
    // 加载保存的字幕样式
    _subtitleStyle = await subtitleStyleService.loadStyle();
  }

  /// 获取当前字幕样式
  SubtitleStyle get subtitleStyle => _subtitleStyle;

  /// 更新字幕样式
  void updateSubtitleStyle(SubtitleStyle style) {
    _subtitleStyle = style;
    subtitleStyleService.saveStyle(style);
    // 设置字幕样式到视频引擎
  }

  /// 获取当前字幕延迟
  Duration get subtitleDelay => _subtitleDelay;

  /// 设置字幕延迟
  void setSubtitleDelay(Duration delay) {
    _subtitleDelay = delay;
    // 设置字幕延迟到视频引擎
  }

  /// 加载字幕
  Future<void> loadSubtitles(EmbyItem item) async {
    // 从EmbyItem中提取字幕信息并加载
    // 这里需要根据EmbyItem的实际结构来实现
  }

  /// 切换字幕
  Future<void> switchSubtitle(String subtitleId) async {
    // 切换到指定字幕
  }

  /// 禁用字幕
  Future<void> disableSubtitles() async {
    // 禁用当前字幕
  }

  /// 获取可用字幕列表
  Future<List<Map<String, dynamic>>> getAvailableSubtitles(
    EmbyItem item,
  ) async => [];
}
