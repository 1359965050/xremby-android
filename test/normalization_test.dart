import 'package:flutter_test/flutter_test.dart';
import 'package:xremby/features/player/data/services/danmu_service.dart';

void main() {
  group('DanmuService Normalization Tests', () {
    late DanmuService service;

    setUp(() {
      service = DanmuService();
    });

    test('should remove complex source suffixes including ampersands', () {
      const input =
          '地狱模式 ～喜欢速通游戏的玩家在废设定异世界无双～(2026)【TV动画】from dandan&animeko&bahamut';
      final result = service.normalizeTitle(input);
      expect(result, '地狱模式 ～喜欢速通游戏的玩家在废设定异世界无双～');
    });

    test('should remove tv_series tags', () {
      const input = '地狱模式 ～喜欢速通游戏的玩家在废设定异世界无双～(2026)【tv_series】from renren';
      final result = service.normalizeTitle(input);
      expect(result, '地狱模式 ～喜欢速通游戏的玩家在废设定异世界无双～');
    });

    test('should remove Chinese source names', () {
      const input = 'Some Anime from 听风';
      final result = service.normalizeTitle(input);
      expect(result, 'some anime');
    });

    test('should remove mixed sources', () {
      const input = 'Mixed Source from dandan&xigua';
      final result = service.normalizeTitle(input);
      expect(result, 'mixed source');
    });

    test('should handle standard sources', () {
      const input = 'Another Anime from bilibili';
      final result = service.normalizeTitle(input);
      expect(result, 'another anime');
    });
  });

  group('DanmuService Source Extraction Tests', () {
    test('should extract simple source', () {
      const input = 'Anime from dandan';
      final result = DanmuService.extractSources(input);
      expect(result, ['dandan']);
    });

    test('should extract mixed sources with ampersand', () {
      const input = 'Anime from dandan&animeko';
      final result = DanmuService.extractSources(input);
      expect(result, ['dandan', 'animeko']);
    });

    test('should extract mixed sources with 3 items', () {
      const input = 'Anime from dandan&animeko&bahamut';
      final result = DanmuService.extractSources(input);
      expect(result, ['dandan', 'animeko', 'bahamut']);
    });

    test('should extract Chinese source', () {
      const input = 'Anime from 听风';
      final result = DanmuService.extractSources(input);
      expect(result, ['听风']);
    });

    test('should return other if no match', () {
      const input = 'Anime without source';
      final result = DanmuService.extractSources(input);
      expect(result, ['other']);
    });
  });
}
