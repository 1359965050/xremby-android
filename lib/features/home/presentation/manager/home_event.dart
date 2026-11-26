import 'package:equatable/equatable.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/features/home/models/home_view_snapshot.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();
  @override
  List<Object?> get props => [];
}

class HomeStarted extends HomeEvent {}

class HomeRefreshRequested extends HomeEvent {
  const HomeRefreshRequested({this.isSilent = false});
  final bool isSilent;
  @override
  List<Object?> get props => [isSilent];
}

class HomeSnapshotUpdated extends HomeEvent {
  const HomeSnapshotUpdated(this.snapshot);
  final HomeViewSnapshot snapshot;
  @override
  List<Object?> get props => [snapshot];
}

class HomeErrorOccurred extends HomeEvent {
  const HomeErrorOccurred(this.error);
  final String error;
  @override
  List<Object?> get props => [error];
}

class HomeLoadingStatusChanged extends HomeEvent {
  const HomeLoadingStatusChanged(this.isLoading);
  final bool isLoading;
  @override
  List<Object?> get props => [isLoading];
}

class HomeInitialDataLoaded extends HomeEvent {
  const HomeInitialDataLoaded({
    this.libraries,
    this.latestItems = const {},
    this.resumeItems,
  });
  
  final List<EmbyItem>? libraries;
  final Map<String, List<EmbyItem>> latestItems;
  final List<EmbyItem>? resumeItems;

  @override
  List<Object?> get props => [libraries, latestItems, resumeItems];
}
