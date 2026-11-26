import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SubtitleStyle {
  SubtitleStyle({
    this.fontSize = 24.0,
    this.color = Colors.white,
    this.backgroundColor = const Color(0x80000000),
    this.outlineWidth = 2.0,
    this.outlineColor = Colors.black,
  });

  // 从JSON创建SubtitleStyle
  factory SubtitleStyle.fromJson(Map<String, dynamic> json) => SubtitleStyle(
    fontSize: (json['fontSize'] as num).toDouble(),
    color: Color((json['color'] as num).toInt()),
    backgroundColor: Color((json['backgroundColor'] as num).toInt()),
    outlineWidth: (json['outlineWidth'] as num).toDouble(),
    outlineColor: Color((json['outlineColor'] as num).toInt()),
  );

  // 默认样式工厂构造函数（保持向后兼容）
  factory SubtitleStyle.defaultStyle() => SubtitleStyle();
  final double fontSize;
  final Color color;
  final Color backgroundColor;
  final double outlineWidth;
  final Color outlineColor;

  // 转换为JSON
  Map<String, dynamic> toJson() => {
    'fontSize': fontSize,
    'color': color.toARGB32(),
    'backgroundColor': backgroundColor.toARGB32(),
    'outlineWidth': outlineWidth,
    'outlineColor': outlineColor.toARGB32(),
  };

  // 转换为播放器可用的样式字符串 (MPV 格式)
  String toStyleString() => [
    'FontSize=$fontSize',
    'PrimaryColour=${_colorToHex(color)}',
    'SecondaryColour=${_colorToHex(color)}',
    'OutlineColour=${_colorToHex(outlineColor)}',
    'BackColour=${_colorToHex(backgroundColor)}',
    'Outline=${outlineWidth.toInt()}',
    'Bold=1',
    'Italic=0',
    'Underline=0',
    'Alignment=2',
  ].join(',');

  // 颜色转十六进制字符串 (MPV 需要 &HBBGGRR& 格式，这里简化为 #RRGGBBAA)
  String _colorToHex(Color color) {
    final r = (color.r * 255.0).round().clamp(0, 255);
    final g = (color.g * 255.0).round().clamp(0, 255);
    final b = (color.b * 255.0).round().clamp(0, 255);
    final a = (color.a * 255.0).round().clamp(0, 255);
    return '#${r.toRadixString(16).padLeft(2, '0')}'
        '${g.toRadixString(16).padLeft(2, '0')}'
        '${b.toRadixString(16).padLeft(2, '0')}'
        '${a.toRadixString(16).padLeft(2, '0')}';
  }

  // 从SharedPreferences加载样式
  static Future<SubtitleStyle> loadFromPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    return SubtitleStyle(
      fontSize: prefs.getDouble('subtitle_font_size') ?? 24.0,
      color: Color(prefs.getInt('subtitle_color') ?? Colors.white.toARGB32()),
      backgroundColor: Color(
        prefs.getInt('subtitle_background_color') ?? 0x80000000,
      ),
      outlineWidth: prefs.getDouble('subtitle_outline_width') ?? 2.0,
      outlineColor: Color(
        prefs.getInt('subtitle_outline_color') ?? Colors.black.toARGB32(),
      ),
    );
  }

  // 保存样式到SharedPreferences
  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('subtitle_font_size', fontSize);
    await prefs.setInt('subtitle_color', color.toARGB32());
    await prefs.setInt('subtitle_background_color', backgroundColor.toARGB32());
    await prefs.setDouble('subtitle_outline_width', outlineWidth);
    await prefs.setInt('subtitle_outline_color', outlineColor.toARGB32());
  }

  // 转换为MPV格式的颜色字符串
  String toMPVColor(Color color) {
    // MPV期望颜色格式为: rgba(r,g,b,a)
    final r = color.r.toStringAsFixed(2);
    final g = color.g.toStringAsFixed(2);
    final b = color.b.toStringAsFixed(2);
    final a = color.a.toStringAsFixed(2);
    return 'rgba($r,$g,$b,$a)';
  }
}
