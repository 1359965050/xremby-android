import 'package:equatable/equatable.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/library/data/models/library_filter.dart';

enum LibraryStatus { initial, loading, loadingMore, success, failure }

class LibraryState extends Equatable {
  const LibraryState({
    this.status = LibraryStatus.initial,
    this.items = const [],
    this.currentTab = 0,
    this.filter = const LibraryFilterState(),
    this.error,
    this.parentId,
    this.collectionType,
    this.personId,
    this.startIndex = 0,
    this.hasMore = true,
  });

  static const int pageSize = 28;

  final LibraryStatus status;
  final List<EmbyItem> items;
  final int currentTab;
  final LibraryFilterState filter;
  final String? error;
  final String? parentId;
  final String? collectionType;
  final String? personId;
  final int startIndex;
  final bool hasMore;

  LibraryState copyWith({
    LibraryStatus? status,
    List<EmbyItem>? items,
    int? currentTab,
    LibraryFilterState? filter,
    String? error,
    String? parentId,
    String? collectionType,
    String? personId,
    int? startIndex,
    bool? hasMore,
  }) =>
      LibraryState(
        status: status ?? this.status,
        items: items ?? this.items,
        currentTab: currentTab ?? this.currentTab,
        filter: filter ?? this.filter,
        error: error ?? this.error,
        parentId: parentId ?? this.parentId,
        collectionType: collectionType ?? this.collectionType,
        personId: personId ?? this.personId,
        startIndex: startIndex ?? this.startIndex,
        hasMore: hasMore ?? this.hasMore,
      );

  @override
  List<Object?> get props => [
        status,
        items,
        currentTab,
        filter,
        error,
        parentId,
        collectionType,
        personId,
        startIndex,
        hasMore,
      ];
}

extension LibraryFilterStateExtension on LibraryFilterState {
  // Added a default constructor for Equatable support if needed, 
  // but LibraryFilterState in the project already has one.
}
