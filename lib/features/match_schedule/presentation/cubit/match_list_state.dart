import '../../../../core/ui/ui_error.dart';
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
  const MatchListError(this.error);
  final UiError error;
}

/// One-shot side effects for the match list screen.
sealed class MatchListEffect {
  const MatchListEffect();
}

final class MatchListSessionExpiredEffect extends MatchListEffect {
  const MatchListSessionExpiredEffect();
}
