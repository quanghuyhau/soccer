import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'base_cubit.dart';
import 'effect_listener.dart';

/// Reusable screen wrapper combining [BlocProvider] and [EffectListener]
/// to eliminate repetitive boilerplate across features.
class BasePage<C extends BaseCubit<dynamic, E>, E> extends StatelessWidget {
  const BasePage({
    super.key,
    required this.create,
    required this.child,
    this.onEffect,
  });

  final C Function(BuildContext context) create;
  final void Function(BuildContext context, E effect)? onEffect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<C>(
      create: create,
      child: onEffect != null
          ? EffectListener<C, E>(
              onEffect: onEffect!,
              child: child,
            )
          : child,
    );
  }
}
