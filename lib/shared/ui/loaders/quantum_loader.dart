import 'dart:math';
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class QuantumLoader extends StatefulWidget {

  const QuantumLoader({
    super.key,
    this.size = 60.0,
    this.color,
    this.accentColor,
  });
  final double size;
  final Color? color;
  final Color? accentColor;

  @override
  State<QuantumLoader> createState() => _QuantumLoaderState();
}

class _QuantumLoaderState extends State<QuantumLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final effectiveColor = widget.color ?? theme.primary;
    final effectiveAccentColor = widget.accentColor ?? theme.accent;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => CustomPaint(
        size: Size(widget.size, widget.size),
        painter: _QuantumPainter(
          progress: _controller.value,
          color: effectiveColor,
          accentColor: effectiveAccentColor,
        ),
      ),
    );
  }
}

class _QuantumPainter extends CustomPainter {

  _QuantumPainter({
    required this.progress,
    required this.color,
    required this.accentColor,
  });
  final double progress;
  final Color color;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // 1. 核心能量点 (脉冲)
    final pulseScale = 0.5 + 0.3 * sin(progress * 2 * pi);
    paint.style = PaintingStyle.fill;
    paint.color = accentColor.withValues(alpha: 0.8);
    canvas.drawCircle(center, radius * 0.15 * pulseScale, paint);

    // 恢复描边模式
    paint.style = PaintingStyle.stroke;

    // 2. 内圈：快速旋转的细环
    // 顺时针旋转
    paint.strokeWidth = 2;
    paint.color = color.withValues(alpha: 0.9);
    paint.maskFilter = const MaskFilter.blur(BlurStyle.solid, 2);
    
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * 2 * pi * 2); // 2倍速
    
    // 绘制两个不对称的弧
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius * 0.5),
      0,
      pi / 2,
      false,
      paint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius * 0.5),
      pi,
      pi,
      false,
      paint,
    );
    canvas.restore();

    // 3. 外圈：较慢反向旋转的粗环 (带发光)
    // 逆时针旋转
    paint.strokeWidth = 3;
    paint.color = color.withValues(alpha: 0.6);
    paint.maskFilter = const MaskFilter.blur(BlurStyle.solid, 4);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-progress * 2 * pi); 
    
    // 绘制三个断裂的弧
    for (int i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: radius * 0.9),
        i * 2 * pi / 3,
        pi / 2, // 长度
        false,
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QuantumPainter oldDelegate) => true;
}
