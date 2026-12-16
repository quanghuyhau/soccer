import 'package:flutter_test/flutter_test.dart';
import 'package:soccer/core/common/app_error.dart';
import 'package:soccer/core/common/app_result.dart';
import 'package:soccer/core/ui/ui_error.dart';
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
  group('MatchListCubit', () {
    test('emits Loading then Loaded on success', () async {
      final matches = [
        MatchEntity(
          id: '1',
          homeTeam: 'Arsenal',
          awayTeam: 'Chelsea',
          kickoffAt: DateTime(2026, 12, 20, 20),
          homeScore: 2,
          awayScore: 1,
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
