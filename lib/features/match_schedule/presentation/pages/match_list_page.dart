import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/designsystem/app_dimens.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/ui/effect_listener.dart';
import '../../../../core/ui/ui_error.dart';
import '../../../../core/ui/widgets/error_view.dart';
import '../cubit/match_list_cubit.dart';
import '../cubit/match_list_state.dart';
import '../widgets/match_card.dart';

const _leagues = [
  (id: '4328', name: 'Premier League'),
  (id: '4335', name: 'La Liga'),
  (id: '4332', name: 'Serie A'),
];

class MatchListPage extends StatelessWidget {
  const MatchListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<MatchListCubit>(
      create: (_) => sl<MatchListCubit>()..loadMatches(),
      child: EffectListener<MatchListCubit, MatchListEffect>(
        onEffect: (context, effect) {
          switch (effect) {
            case MatchListSessionExpiredEffect():
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      Text(const UiSessionExpiredError().toMessage(context)),
                ),
              );
          }
        },
        child: const _MatchListView(),
      ),
    );
  }
}

class _MatchListView extends StatelessWidget {
  const _MatchListView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kết quả bóng đá'),
      ),
      body: Column(
        children: [
          _LeagueFilterBar(),
          Expanded(
            child: BlocBuilder<MatchListCubit, MatchListState>(
              builder: (context, state) {
                return switch (state) {
                  MatchListInitial() || MatchListLoading() => const Center(
                      child: CircularProgressIndicator(),
                    ),
                  MatchListError(:final error) => ErrorView(
                      message: error.toMessage(context),
                      onRetry: () =>
                          context.read<MatchListCubit>().loadMatches(),
                    ),
                  MatchListLoaded(:final matches) when matches.isEmpty =>
                    const Center(
                      child: Text('Chưa có trận đấu nào.'),
                    ),
                  MatchListLoaded(:final matches) => RefreshIndicator(
                      onRefresh: () =>
                          context.read<MatchListCubit>().loadMatches(),
                      child: ListView.builder(
                        itemCount: matches.length,
                        itemBuilder: (context, index) =>
                            MatchCard(match: matches[index]),
                      ),
                    ),
                };
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LeagueFilterBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MatchListCubit, MatchListState>(
      builder: (context, _) {
        final selectedId = context.read<MatchListCubit>().selectedLeagueId;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: _leagues.map((league) {
              final isSelected = league.id == selectedId;
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ChoiceChip(
                  label: Text(league.name),
                  selected: isSelected,
                  onSelected: (_) {
                    if (!isSelected) {
                      context
                          .read<MatchListCubit>()
                          .loadMatches(leagueId: league.id);
                    }
                  },
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}
