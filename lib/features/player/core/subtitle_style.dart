import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/features/player/data/models/subtitle_style.dart';
import 'package:xremby/shared/utils/logger.dart';

// 字幕样式服务类
class SubtitleStyleService {
  SubtitleStyleService({required this.logger});
  static const String _subtitleStyleKey = 'subtitle_style';
  final LogService logger;

  // 加载保存的字幕样式
  Future<SubtitleStyle> loadStyle() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final styleJson = prefs.getString(_subtitleStyleKey);

      if (styleJson != null) {
        return SubtitleStyle.fromJson(
          jsonDecode(styleJson) as Map<String, dynamic>,
        );
      }
    } catch (e) {
      logger.e('加载字幕样式失败: $e');
    }

    return SubtitleStyle(); // 返回默认样式
  }

  // 保存字幕样式
  Future<void> saveStyle(SubtitleStyle style) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final styleJson = jsonEncode(style.toJson());
      await prefs.setString(_subtitleStyleKey, styleJson);
      logger.d('字幕样式保存成功');
    } catch (e) {
      logger.e('保存字幕样式失败: $e');
    }
  }

  // 重置为默认样式
  Future<void> resetToDefault() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_subtitleStyleKey);
      logger.d('字幕样式已重置为默认值');
    } catch (e) {
      logger.e('重置字幕样式失败: $e');
    }
  }

  // 从十六进制颜色字符串获取Color对象
  Color? getColorFromString(String colorHex) {
    try {
      // 移除#号
      final hex = colorHex.replaceAll('#', '');
      // 如果是8位颜色码（包含透明度）
      if (hex.length == 8) {
        final alpha = int.parse(hex.substring(0, 2), radix: 16);
        final red = int.parse(hex.substring(2, 4), radix: 16);
        final green = int.parse(hex.substring(4, 6), radix: 16);
        final blue = int.parse(hex.substring(6, 8), radix: 16);
        return Color.fromARGB(alpha, red, green, blue);
      }
      // 如果是6位颜色码
      else if (hex.length == 6) {
        final red = int.parse(hex.substring(0, 2), radix: 16);
        final green = int.parse(hex.substring(2, 4), radix: 16);
        final blue = int.parse(hex.substring(4, 6), radix: 16);
        return Color.fromARGB(255, red, green, blue);
      }
    } catch (e) {
      logger.e('解析颜色字符串失败: $e');
    }
    return null;
  }

  // 将Color对象转换为十六进制字符串
  String colorToString(Color color) {
    final alpha = (color.a * 255.0).round().clamp(0, 255);
    final red = (color.r * 255.0).round().clamp(0, 255);
    final green = (color.g * 255.0).round().clamp(0, 255);
    final blue = (color.b * 255.0).round().clamp(0, 255);

    return '#${alpha.toRadixString(16).padLeft(2, '0')}'
        '${red.toRadixString(16).padLeft(2, '0')}'
        '${green.toRadixString(16).padLeft(2, '0')}'
        '${blue.toRadixString(16).padLeft(2, '0')}';
  }
}
