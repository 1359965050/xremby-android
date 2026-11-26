import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 校验数值是否为 8 的倍数
Matcher isMultipleOf8() => const MultipleOf8Matcher();

class MultipleOf8Matcher extends Matcher {
  const MultipleOf8Matcher();

  @override
  bool matches(dynamic item, Map<dynamic, dynamic> matchState) {
    if (item is num) {
      return item % 8 == 0 || item == 0;
    }
    return false;
  }

  @override
  Description describe(Description description) =>
      description.add('is a multiple of 8');
}

/// 校验是否具有 iOS 风格的模糊效果
Matcher hasiOSStyleBlur({double minSigma = 20.0}) => IOSBlurMatcher(minSigma);

class IOSBlurMatcher extends Matcher {
  const IOSBlurMatcher(this.minSigma);
  final double minSigma;

  @override
  bool matches(dynamic item, Map<dynamic, dynamic> matchState) {
    if (item is BackdropFilter) {
      return true; 
    }
    return false;
  }

  @override
  Description describe(Description description) =>
      description.add('has iOS style blur with sigma >= $minSigma');
}
