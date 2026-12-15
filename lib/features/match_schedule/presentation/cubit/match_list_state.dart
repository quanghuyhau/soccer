import '../../domain/entities/match_entity.dart';

sealed class MatchListState {
  const MatchListState();
}

final class MatchListInitial extends MatchListState {
  const MatchListInitial();
}

final class MatchListLoading extends MatchListState {
  const MatchListLoading();
}

final class MatchListLoaded extends MatchListState {
  const MatchListLoaded(this.matches);
  final List<MatchEntity> matches;
}

final class MatchListError extends MatchListState {
  const MatchListError(this.message);
  final String message;
}
