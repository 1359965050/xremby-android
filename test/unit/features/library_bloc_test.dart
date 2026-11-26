import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:xremby/data/repositories/library_repository.dart';
import 'package:xremby/features/library/presentation/manager/library_bloc.dart';
import 'package:xremby/features/library/presentation/manager/library_event.dart';
import 'package:xremby/features/library/presentation/manager/library_state.dart';
import 'package:xremby/shared/utils/logger.dart';

class MockLibraryRepository extends Mock implements LibraryRepository {}

void main() {
  late LibraryBloc libraryBloc;
  late MockLibraryRepository mockLibraryRepository;

  setUp(() {
    LogService.reset(); 
    mockLibraryRepository = MockLibraryRepository();
    libraryBloc = LibraryBloc(
      libraryRepository: mockLibraryRepository,
      logger: LogService(),
    );
  });

  tearDown(() {
    libraryBloc.close();
  });

  group('LibraryBloc 逻辑验证', () {
    test('初始状态', () {
      expect(libraryBloc.state.status, LibraryStatus.initial);
    });

    blocTest<LibraryBloc, LibraryState>(
      '获取数据成功',
      build: () {
        when(() => mockLibraryRepository.getItemsStream(
              parentId: any(named: 'parentId'),
              recursive: any(named: 'recursive'),
              includeItemTypes: any(named: 'includeItemTypes'),
              sortBy: any(named: 'sortBy'),
              sortOrder: any(named: 'sortOrder'),
              limit: any(named: 'limit'),
              startIndex: any(named: 'startIndex'),
              fields: any(named: 'fields'),
              personId: any(named: 'personId'),
              years: any(named: 'years'),
              genres: any(named: 'genres'),
              minCommunityRating: any(named: 'minCommunityRating'),
            )).thenAnswer((_) => Stream.value([]));
        return libraryBloc;
      },
      act: (bloc) => bloc.add(const LibraryFetchStarted(parentId: '123')),
      expect: () => [
        isA<LibraryState>().having((s) => s.status, 'status', LibraryStatus.loading),
        isA<LibraryState>().having((s) => s.status, 'status', LibraryStatus.success),
      ],
    );

    blocTest<LibraryBloc, LibraryState>(
      '获取数据失败时发出 failure 状态',
      build: () {
        when(() => mockLibraryRepository.getItemsStream(
              parentId: any(named: 'parentId'),
              recursive: any(named: 'recursive'),
              includeItemTypes: any(named: 'includeItemTypes'),
              sortBy: any(named: 'sortBy'),
              sortOrder: any(named: 'sortOrder'),
              limit: any(named: 'limit'),
              startIndex: any(named: 'startIndex'),
              fields: any(named: 'fields'),
              personId: any(named: 'personId'),
              years: any(named: 'years'),
              genres: any(named: 'genres'),
              minCommunityRating: any(named: 'minCommunityRating'),
            )).thenAnswer((_) => Stream.error(Exception('API Error')));
        return libraryBloc;
      },
      act: (bloc) => bloc.add(const LibraryFetchStarted(parentId: '123')),
      expect: () => [
        isA<LibraryState>().having((s) => s.status, 'status', LibraryStatus.loading),
        isA<LibraryState>().having((s) => s.status, 'status', LibraryStatus.failure),
      ],
    );
  });
}
