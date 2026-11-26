import 'package:flutter/material.dart';
import 'package:xremby/shared/ui/loaders/quantum_loader.dart';

class MobileQuantumLoader extends StatelessWidget {
  const MobileQuantumLoader({super.key, this.size = 64, this.color = Colors.white});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => QuantumLoader(size: size, color: color);
}
