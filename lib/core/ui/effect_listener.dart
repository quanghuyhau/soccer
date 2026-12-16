import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'base_cubit.dart';

/// Subscribes to one-shot [Effect]s emitted by a [BaseCubit] in a single place
/// on the screen widget.
class EffectListener<C extends BaseCubit<dynamic, E>, E>
    extends StatefulWidget {
  const EffectListener({
    super.key,
    required this.onEffect,
    required this.child,
  });

  final void Function(BuildContext context, E effect) onEffect;
  final Widget child;

  @override
  State<EffectListener<C, E>> createState() => _EffectListenerState<C, E>();
}

class _EffectListenerState<C extends BaseCubit<dynamic, E>, E>
    extends State<EffectListener<C, E>> {
  StreamSubscription<E>? _subscription;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<C>();
    _subscription = cubit.effects.listen((effect) {
      if (!mounted) return;
      widget.onEffect(context, effect);
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
