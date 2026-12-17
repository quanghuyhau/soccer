import 'package:injectable/injectable.dart';

import '../../../../core/logging/app_log.dart';
import '../../../../core/ui/base_cubit.dart';
import '../../../../core/ui/ui_error.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/player_stat_entity.dart';
import '../../domain/usecases/get_man_utd_player_stats_usecase.dart';
import 'player_stats_state.dart';

final _log = AppLog.withTag('PlayerStats');

@injectable
class PlayerStatsCubit extends BaseCubit<PlayerStatsState, PlayerStatsEffect> {
  PlayerStatsCubit(this._getStatsUseCase) : super(const PlayerStatsInitial());

  final GetManUtdPlayerStatsUseCase _getStatsUseCase;

  List<PlayerStatEntity> _rawPlayers = const [];
  PlayerStatSort _sortBy = PlayerStatSort.goals;

  Future<void> loadStats() async {
    safeEmit(const PlayerStatsLoading());
    _log.d(() => 'Loading Manchester United player statistics');

    final result = await _getStatsUseCase(const NoParams());
    result.fold(
      onSuccess: (players) {
        _rawPlayers = players;
        safeEmit(
          PlayerStatsLoaded(
            players: _sorted(_rawPlayers, _sortBy),
            sortBy: _sortBy,
          ),
        );
      },
      onFailure: (error) => safeEmit(PlayerStatsError(error.toUiError())),
    );
  }

  void changeSort(PlayerStatSort sort) {
    _sortBy = sort;
    if (_rawPlayers.isEmpty) return;
    safeEmit(
      PlayerStatsLoaded(
        players: _sorted(_rawPlayers, _sortBy),
        sortBy: _sortBy,
      ),
    );
  }

  List<PlayerStatEntity> _sorted(
    List<PlayerStatEntity> players,
    PlayerStatSort sortBy,
  ) {
    final copy = List<PlayerStatEntity>.from(players);
    copy.sort((a, b) {
      final primary = switch (sortBy) {
        PlayerStatSort.goals => b.goals.compareTo(a.goals),
        PlayerStatSort.assists => b.assists.compareTo(a.assists),
        PlayerStatSort.yellowCards => b.yellowCards.compareTo(a.yellowCards),
        PlayerStatSort.redCards => b.redCards.compareTo(a.redCards),
        PlayerStatSort.minutes => b.minutes.compareTo(a.minutes),
      };
      if (primary != 0) return primary;
      return b.minutes.compareTo(a.minutes);
    });
    return copy;
  }
}
