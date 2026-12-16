import 'package:injectable/injectable.dart';

import '../../../../core/logging/app_log.dart';
import '../../../../core/ui/base_cubit.dart';
import '../../../../core/ui/ui_error.dart';
import '../../domain/usecases/get_matches_usecase.dart';
import 'match_list_state.dart';

final _log = AppLog.withTag('MatchList');

@injectable
class MatchListCubit extends BaseCubit<MatchListState, MatchListEffect> {
  MatchListCubit(this._getMatchesUseCase) : super(const MatchListInitial());

  final GetMatchesUseCase _getMatchesUseCase;
  String _selectedLeagueId = '4328';

  String get selectedLeagueId => _selectedLeagueId;

  Future<void> loadMatches({String? leagueId}) async {
    if (leagueId != null) {
      _selectedLeagueId = leagueId;
    }

    safeEmit(const MatchListLoading());
    _log.d(() => 'Loading match schedule for league $_selectedLeagueId');

    final result = await _getMatchesUseCase(
      GetMatchesParams(leagueId: _selectedLeagueId),
    );
    result.fold(
      onSuccess: (matches) => safeEmit(MatchListLoaded(matches)),
      onFailure: (error) {
        final uiError = error.toUiError();
        if (uiError is UiSessionExpiredError) {
          sendEffect(const MatchListSessionExpiredEffect());
        }
        safeEmit(MatchListError(uiError));
      },
    );
  }
}
