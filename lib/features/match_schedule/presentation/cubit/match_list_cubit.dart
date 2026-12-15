import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/get_matches_usecase.dart';
import 'match_list_state.dart';

@injectable
class MatchListCubit extends Cubit<MatchListState> {
  MatchListCubit(this._getMatchesUseCase) : super(const MatchListInitial());

  final GetMatchesUseCase _getMatchesUseCase;

  Future<void> loadMatches() async {
    emit(const MatchListLoading());

    final result = await _getMatchesUseCase(const NoParams());
    if (isClosed) return;

    result.when(
      success: (matches) => emit(MatchListLoaded(matches)),
      failure: (failure) => emit(MatchListError(failure.message)),
    );
  }
}
