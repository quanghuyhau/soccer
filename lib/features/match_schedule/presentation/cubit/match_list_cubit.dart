import 'package:injectable/injectable.dart';

import '../../../../core/logging/app_log.dart';
import '../../../../core/ui/base_cubit.dart';
import '../../../../core/ui/ui_error.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/get_matches_usecase.dart';
import 'match_list_state.dart';

final _log = AppLog.withTag('ManUtd');

@injectable
class MatchListCubit extends BaseCubit<MatchListState, MatchListEffect> {
  MatchListCubit(this._getMatchesUseCase) : super(const MatchListInitial());

  final GetMatchesUseCase _getMatchesUseCase;

  Future<void> loadMatches() async {
    safeEmit(const MatchListLoading());
    _log.d(() => 'Loading Manchester United schedule & results');

    final result = await _getMatchesUseCase(const NoParams());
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
