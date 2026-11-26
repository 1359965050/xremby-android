import 'package:equatable/equatable.dart';
import 'package:xremby/features/library/data/models/library_filter.dart';

abstract class LibraryEvent extends Equatable {
  const LibraryEvent();

  @override
  List<Object?> get props => [];
}

class LibraryFetchStarted extends LibraryEvent {
  const LibraryFetchStarted({
    this.parentId,
    this.collectionType,
    this.personId,
  });

  final String? parentId;
  final String? collectionType;
  final String? personId;

  @override
  List<Object?> get props => [parentId, collectionType, personId];
}

class LibraryTabChanged extends LibraryEvent {
  const LibraryTabChanged(this.tabIndex);
  final int tabIndex;

  @override
  List<Object?> get props => [tabIndex];
}

class LibraryFilterChanged extends LibraryEvent {
  const LibraryFilterChanged(this.filter);
  final LibraryFilterState filter;

  @override
  List<Object?> get props => [filter];
}

class LibraryRefreshRequested extends LibraryEvent {
  const LibraryRefreshRequested();
}
class LibraryLoadMoreRequested extends LibraryEvent {
  const LibraryLoadMoreRequested();
}
