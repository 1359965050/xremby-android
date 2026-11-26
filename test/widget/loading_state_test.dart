import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xremby/shared/components/app_loading_indicator.dart';
import 'package:xremby/shared/components/loading_state.dart';

void main() {
  group('LoadingStateWidget', () {
    testWidgets('显示加载指示器当 isLoading 为 true', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoadingStateWidget(isLoading: true, child: Text('Content')),
        ),
      );

      expect(find.byType(AppLoadingIndicator), findsOneWidget);
      expect(find.text('Content'), findsNothing);
    });

    testWidgets('显示内容当 isLoading 为 false', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoadingStateWidget(isLoading: false, child: Text('Content')),
        ),
      );

      expect(find.byType(AppLoadingIndicator), findsNothing);
      expect(find.text('Content'), findsOneWidget);
    });

    testWidgets('显示加载消息', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoadingStateWidget(
            isLoading: true,
            message: 'Loading data...',
            child: Text('Content'),
          ),
        ),
      );

      expect(find.text('Loading data...'), findsOneWidget);
    });
  });
}
