import 'dart:math';
import 'package:flutter/material.dart';

class SpectrumAnim extends StatefulWidget {
  const SpectrumAnim({super.key, required this.color});
  final Color color;

  @override
  State<SpectrumAnim> createState() => _SpectrumAnimState();
}

class _SpectrumAnimState extends State<SpectrumAnim>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<double> _heights = [0.4, 0.8, 0.5];
  final Random _rnd = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) {
          setState(() {
            for (int i = 0; i < 3; i++) {
              _heights[i] = 0.3 + _rnd.nextDouble() * 0.7;
            }
          });
          _controller.forward(from: 0);
        }
      }
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) => AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 3,
          height: 12 * _heights[index],
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(1.5),
          ),
        )),
    );
}
