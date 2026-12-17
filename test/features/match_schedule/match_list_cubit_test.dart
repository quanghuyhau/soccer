import 'package:flutter_test/flutter_test.dart';
import 'package:soccer/core/common/app_error.dart';
import 'package:soccer/core/common/app_result.dart';
import 'package:soccer/core/ui/ui_error.dart';
import 'package:soccer/features/match_schedule/data/models/match_model.dart';
import 'package:soccer/features/match_schedule/domain/entities/match_entity.dart';
import 'package:soccer/features/match_schedule/domain/repositories/match_repository.dart';
import 'package:soccer/features/match_schedule/domain/usecases/get_matches_usecase.dart';
import 'package:soccer/features/match_schedule/presentation/cubit/match_list_cubit.dart';
import 'package:soccer/features/match_schedule/presentation/cubit/match_list_state.dart';

class _FakeMatchRepository implements MatchRepository {
  _FakeMatchRepository(this._result);

  final AppResult<List<MatchEntity>> _result;

  @override
  Future<AppResult<List<MatchEntity>>> getMatches() async => _result;
}

void main() {
  group('MatchModel', () {
    test('parses football-data.org v4 Manchester United match JSON', () {
      final model = MatchModel.fromJson({
        'id': 497410,
        'utcDate': '2026-12-12T15:00:00Z',
        'status': 'FINISHED',
        'matchday': 16,
        'competition': {'name': 'Premier League'},
        'homeTeam': {
          'id': 66,
          'name': 'Manchester United FC',
          'shortName': 'Man United',
          'crest': 'https://crests.football-data.org/66.png',
        },
        'awayTeam': {
          'id': 64,
          'name': 'Liverpool FC',
          'shortName': 'Liverpool',
          'crest': 'https://crests.football-data.org/64.png',
        },
        'score': {
          'fullTime': {'home': 2, 'away': 1},
        },
      });

      final entity = model.toEntity();
      expect(entity.id, '497410');
      expect(entity.league, 'Premier League • Vòng 16');
      expect(entity.homeTeam, 'Man United');
      expect(entity.awayTeam, 'Liverpool');
      expect(entity.homeScore, 2);
      expect(entity.awayScore, 1);
      expect(entity.status, MatchStatus.finished);
      expect(entity.statusDetail, 'FT');
      expect(entity.homeLogoUrl, 'https://crests.football-data.org/66.png');
    });
  });

  group('MatchListCubit', () {
    test('emits Loading then Loaded on success', () async {
      final matches = [
        MatchEntity(
          id: '1',
          homeTeam: 'Man United',
          awayTeam: 'Arsenal',
          kickoffAt: DateTime(2026, 12, 20, 20),
          status: MatchStatus.scheduled,
        ),
      ];
      final cubit = MatchListCubit(
        GetMatchesUseCase(_FakeMatchRepository(Success(matches))),
      );

      final states = <MatchListState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.loadMatches();
      await Future<void>.delayed(Duration.zero);

      expect(states, [
        isA<MatchListLoading>(),
        isA<MatchListLoaded>().having((s) => s.matches, 'matches', matches),
      ]);

      await sub.cancel();
      await cubit.close();
    });

    test('emits UiSessionExpiredError and sends session expired effect on 401',
        () async {
      final cubit = MatchListCubit(
        GetMatchesUseCase(
          _FakeMatchRepository(const Failure(UnauthorizedError())),
        ),
      );

      final states = <MatchListState>[];
      final effects = <MatchListEffect>[];
      final stateSub = cubit.stream.listen(states.add);
      final effectSub = cubit.effects.listen(effects.add);

      await cubit.loadMatches();
      await Future<void>.delayed(Duration.zero);

      expect(states, [
        isA<MatchListLoading>(),
        isA<MatchListError>().having(
          (s) => s.error,
          'error',
          isA<UiSessionExpiredError>(),
        ),
      ]);
      expect(effects, [isA<MatchListSessionExpiredEffect>()]);

      await stateSub.cancel();
      await effectSub.cancel();
      await cubit.close();
    });
  });
}
