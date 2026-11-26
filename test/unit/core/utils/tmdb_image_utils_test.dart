import 'package:flutter_test/flutter_test.dart';
import 'package:xremby/shared/utils/tmdb_image_utils.dart';

void main() {
  group('TmdbImageUtils', () {
    group('getThumbnailUrl', () {
      test('应该返回 w92 尺寸的缩略图 URL', () {
        const posterPath = '/abc123.jpg';
        final url = TmdbImageUtils.getThumbnailUrl(posterPath);

        expect(url, contains('image.tmdb.org'));
        expect(url, contains('w92'));
        expect(url, endsWith(posterPath));
      });

      test('传入 null 应返回空字符串', () {
        final url = TmdbImageUtils.getThumbnailUrl(null);
        expect(url, isEmpty);
      });

      test('传入空字符串应返回空字符串', () {
        final url = TmdbImageUtils.getThumbnailUrl('');
        expect(url, isEmpty);
      });
    });

    group('getLargePosterUrl', () {
      test('应该返回 w780 尺寸的大图 URL', () {
        const posterPath = '/poster.jpg';
        final url = TmdbImageUtils.getLargePosterUrl(posterPath);

        expect(url, contains('image.tmdb.org'));
        expect(url, contains('w780'));
        expect(url, endsWith(posterPath));
      });

      test('传入 null 应返回空字符串', () {
        final url = TmdbImageUtils.getLargePosterUrl(null);
        expect(url, isEmpty);
      });
    });

    group('getPosterUrlWithSize', () {
      test('应该返回指定尺寸的 URL - small', () {
        const posterPath = '/test.jpg';
        final url = TmdbImageUtils.getPosterUrlWithSize(
          posterPath,
          TmdbPosterSize.small,
        );

        expect(url, contains('w92'));
      });

      test('应该返回指定尺寸的 URL - medium', () {
        const posterPath = '/test.jpg';
        final url = TmdbImageUtils.getPosterUrlWithSize(
          posterPath,
          TmdbPosterSize.medium,
        );

        expect(url, contains('w185'));
      });

      test('应该返回指定尺寸的 URL - large', () {
        const posterPath = '/test.jpg';
        final url = TmdbImageUtils.getPosterUrlWithSize(
          posterPath,
          TmdbPosterSize.large,
        );

        expect(url, contains('w342'));
      });

      test('应该返回指定尺寸的 URL - original', () {
        const posterPath = '/test.jpg';
        final url = TmdbImageUtils.getPosterUrlWithSize(
          posterPath,
          TmdbPosterSize.original,
        );

        expect(url, contains('original'));
      });
    });

    group('TmdbPosterSize', () {
      test('枚举应该包含核心预期尺寸', () {
        expect(TmdbPosterSize.values, contains(TmdbPosterSize.small));
        expect(TmdbPosterSize.values, contains(TmdbPosterSize.medium));
        expect(TmdbPosterSize.values, contains(TmdbPosterSize.large));
        expect(TmdbPosterSize.values, contains(TmdbPosterSize.original));
      });
    });

    group('TmdbBackdropSize', () {
      test('枚举应该包含核心预期尺寸', () {
        expect(TmdbBackdropSize.values, contains(TmdbBackdropSize.small));
        expect(TmdbBackdropSize.values, contains(TmdbBackdropSize.medium));
        expect(TmdbBackdropSize.values, contains(TmdbBackdropSize.large));
        expect(TmdbBackdropSize.values, contains(TmdbBackdropSize.original));
      });
    });
  });
}
