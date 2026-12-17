import 'package:flutter_test/flutter_test.dart';
import 'package:soccer/core/common/app_result.dart';
import 'package:soccer/features/player_stats/data/models/player_stat_model.dart';
import 'package:soccer/features/player_stats/domain/entities/player_stat_entity.dart';
import 'package:soccer/features/player_stats/domain/repositories/player_stats_repository.dart';
import 'package:soccer/features/player_stats/domain/usecases/get_man_utd_player_stats_usecase.dart';
import 'package:soccer/features/player_stats/presentation/cubit/player_stats_cubit.dart';
import 'package:soccer/features/player_stats/presentation/cubit/player_stats_state.dart';

class _FakePlayerStatsRepository implements PlayerStatsRepository {
  _FakePlayerStatsRepository(this._result);

  final AppResult<List<PlayerStatEntity>> _result;

  @override
  Future<AppResult<List<PlayerStatEntity>>> getManUtdPlayerStats() async =>
      _result;
}

void main() {
  group('PlayerStatModel', () {
    test('parses FPL bootstrap-static player JSON', () {
      final model = PlayerStatModel.fromJson({
        'id': 360,
        'code': 141746,
        'web_name': 'B.Fernandes',
        'first_name': 'Bruno',
        'second_name': 'Borges Fernandes',
        'element_type': 3,
        'goals_scored': 8,
        'assists': 10,
        'yellow_cards': 5,
        'red_cards': 1,
        'minutes': 1420,
        'clean_sheets': 4,
      });

      final entity = model.toEntity();
      expect(entity.name, 'B.Fernandes');
      expect(entity.position, PlayerPosition.mid);
      expect(entity.goals, 8);
      expect(entity.assists, 10);
      expect(entity.yellowCards, 5);
      expect(entity.redCards, 1);
      expect(entity.minutes, 1420);
      expect(entity.photoUrl, contains('p141746.png'));
    });
  });

  group('PlayerStatsCubit', () {
    test('sorts players by goals, assists, yellow cards, and red cards',
        () async {
      const bruno = PlayerStatEntity(
        id: 1,
        name: 'B.Fernandes',
        fullName: 'Bruno Fernandes',
        position: PlayerPosition.mid,
        goals: 6,
        assists: 9,
        yellowCards: 4,
        redCards: 1,
        minutes: 1300,
        cleanSheets: 3,
      );
      const hojlund = PlayerStatEntity(
        id: 2,
        name: 'Højlund',
        fullName: 'Rasmus Højlund',
        position: PlayerPosition.fwd,
        goals: 10,
        assists: 2,
        yellowCards: 1,
        redCards: 0,
        minutes: 1100,
        cleanSheets: 2,
      );
      const casemiro = PlayerStatEntity(
        id: 3,
        name: 'Casemiro',
        fullName: 'Carlos Henrique Casimiro',
        position: PlayerPosition.mid,
        goals: 1,
        assists: 1,
        yellowCards: 7,
        redCards: 2,
        minutes: 950,
        cleanSheets: 2,
      );

      final cubit = PlayerStatsCubit(
        GetManUtdPlayerStatsUseCase(
          _FakePlayerStatsRepository(const Success([bruno, hojlund, casemiro])),
        ),
      );

      await cubit.loadStats();
      var state = cubit.state as PlayerStatsLoaded;
      expect(state.players.first.name, 'Højlund');

      cubit.changeSort(PlayerStatSort.assists);
      state = cubit.state as PlayerStatsLoaded;
      expect(state.players.first.name, 'B.Fernandes');

      cubit.changeSort(PlayerStatSort.yellowCards);
      state = cubit.state as PlayerStatsLoaded;
      expect(state.players.first.name, 'Casemiro');

      cubit.changeSort(PlayerStatSort.redCards);
      state = cubit.state as PlayerStatsLoaded;
      expect(state.players.first.name, 'Casemiro');

      await cubit.close();
    });
  });
}
