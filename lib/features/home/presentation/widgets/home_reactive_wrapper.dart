import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:xremby/features/home/models/home_view_snapshot.dart';

/// 一个通用的响应式包装器，用于实现颗粒度精准刷新
/// 它监听 [HomeViewSnapshot] 流，但只在 [selector] 提取的数据发生变化时触发 [builder]
class HomeReactiveWrapper<T> extends StatelessWidget {
  const HomeReactiveWrapper({
    super.key,
    required this.snapshotStream,
    required this.selector,
    required this.builder,
    required this.initialData,
  });

  final Stream<HomeViewSnapshot> snapshotStream;
  final T Function(HomeViewSnapshot) selector;
  final Widget Function(BuildContext context, T data) builder;
  final T initialData;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: StreamBuilder<T>(
          stream: snapshotStream
              .map(selector)
              .distinct((prev, curr) =>
                  const DeepCollectionEquality().equals(prev, curr)),
          initialData: initialData,
          builder: (context, snapshot) {
            // [安全转换] StreamBuilder 的 data 默认是 T?，回退到 initialData 确保非空
            final T data = snapshot.data ?? initialData;
            return builder(context, data);
          },
        ),
      );
}
