import 'package:equatable/equatable.dart';
import 'package:xremby/features/home/models/home_view_snapshot.dart';

enum HomeStatus { initial, loading, success, failure }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.initial,
    this.snapshot = HomeViewSnapshot.empty,
    this.error,
  });

  final HomeStatus status;
  final HomeViewSnapshot snapshot;
  final String? error;

  @override
  List<Object?> get props => [status, snapshot, error];

  HomeState copyWith({
    HomeStatus? status,
    HomeViewSnapshot? snapshot,
    String? error,
  }) =>
      HomeState(
        status: status ?? this.status,
        snapshot: snapshot ?? this.snapshot,
        error: error ?? this.error,
      );
}
