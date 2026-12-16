import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Base Cubit separating persistent UI [State] from one-shot [Effect]s
/// (navigation, snackbar, dialogs), inspired by MVI.
abstract class BaseCubit<State, Effect> extends Cubit<State> {
  BaseCubit(super.initialState);

  final StreamController<Effect> _effectController =
      StreamController<Effect>.broadcast();

  /// One-shot side effects stream consumed by [EffectListener].
  Stream<Effect> get effects => _effectController.stream;

  /// Emits [nextState] only if this Cubit has not been closed.
  void safeEmit(State nextState) {
    if (isClosed) return;
    emit(nextState);
  }

  /// Sends a one-shot [effect] only if this Cubit is still active.
  void sendEffect(Effect effect) {
    if (isClosed || _effectController.isClosed) return;
    _effectController.add(effect);
  }

  @override
  Future<void> close() async {
    await _effectController.close();
    return super.close();
  }
}
