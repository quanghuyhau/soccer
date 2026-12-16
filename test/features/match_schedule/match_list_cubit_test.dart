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
  Future<AppResult<List<MatchEntity>>> getMatches({
    required String leagueId,
  }) async =>
      _result;
}

void main() {
  group('MatchModel', () {
    test('parses TheSportsDB JSON with string-encoded scores', () {
      final model = MatchModel.fromJson({
        'idEvent': '1032723',
        'strLeague': 'English Premier League',
        'strHomeTeam': 'Aston Villa',
        'strAwayTeam': 'Liverpool',
        'intHomeScore': '7',
        'intAwayScore': '2',
        'dateEvent': '2020-10-04',
        'strTime': '18:15:00',
        'strStatus': 'FT',
      });

      final entity = model.toEntity();
      expect(entity.id, '1032723');
      expect(entity.league, 'English Premier League');
      expect(entity.homeTeam, 'Aston Villa');
      expect(entity.awayTeam, 'Liverpool');
      expect(entity.homeScore, 7);
      expect(entity.awayScore, 2);
      expect(entity.status, 'FT');
    });
  });

  group('MatchListCubit', () {
    test('emits Loading then Loaded on success', () async {
      final matches = [
        MatchEntity(
          id: '1',
          homeTeam: 'Arsenal',
          awayTeam: 'Chelsea',
          kickoffAt: DateTime(2026, 12, 20, 20),
          league: 'English Premier League',
          homeScore: 2,
          awayScore: 1,
        ),
      ];
      final cubit = MatchListCubit(
        GetMatchesUseCase(_FakeMatchRepository(Success(matches))),
      );

      final states = <MatchListState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.loadMatches(leagueId: '4328');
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
