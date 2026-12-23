import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/ui/effect_listener.dart';
import '../../../../core/ui/ui_error.dart';
import '../../../../core/ui/widgets/empty_view.dart';
import '../../../../core/ui/widgets/error_view.dart';
import '../../../../core/ui/widgets/loading_view.dart';
import '../../../player_stats/presentation/cubit/player_stats_cubit.dart';
import '../../../player_stats/presentation/widgets/player_stats_tab.dart';
import '../../domain/entities/match_entity.dart';
import '../cubit/match_list_cubit.dart';
import '../cubit/match_list_state.dart';
import '../widgets/match_card.dart';

class MatchListPage extends StatelessWidget {
  const MatchListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<MatchListCubit>(
          create: (_) => sl<MatchListCubit>()..loadMatches(),
        ),
        BlocProvider<PlayerStatsCubit>(
          create: (_) => sl<PlayerStatsCubit>()..loadStats(),
        ),
      ],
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
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Manchester United'),
          actions: [
            IconButton(
              tooltip: 'Bảng giá WebSocket',
              icon: const Icon(Icons.candlestick_chart_outlined),
              onPressed: () => AppNavigator.toLiveTicker(context),
            ),
            IconButton(
              tooltip: 'Bảng giá Vàng & Bạc',
              icon: const Icon(Icons.monetization_on_outlined),
              onPressed: () => AppNavigator.toGoldSilver(context),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Lịch thi đấu'),
              Tab(text: 'Kết quả'),
              Tab(text: 'Thống kê'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ScheduleTab(showFinished: false),
            _ScheduleTab(showFinished: true),
            const PlayerStatsTab(),
          ],
        ),
      ),
    );
  }
}

class _ScheduleTab extends StatelessWidget {
  const _ScheduleTab({required this.showFinished});

  final bool showFinished;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MatchListCubit, MatchListState>(
      builder: (context, state) {
        return switch (state) {
          MatchListInitial() || MatchListLoading() => const LoadingView(),
          MatchListError(:final error) => ErrorView(
              message: error.toMessage(context),
              onRetry: () => context.read<MatchListCubit>().loadMatches(),
            ),
          MatchListLoaded(:final matches) => _MatchTabList(
              matches: _filterAndSort(matches),
              emptyText: showFinished
                  ? 'Chưa có kết quả trận đấu nào trong mùa này.'
                  : 'Chưa có lịch thi đấu sắp tới của Manchester United.',
            ),
        };
      },
    );
  }

  List<MatchEntity> _filterAndSort(List<MatchEntity> matches) {
    if (showFinished) {
      return matches.where((m) => m.status == MatchStatus.finished).toList()
        ..sort((a, b) => b.kickoffAt.compareTo(a.kickoffAt));
    }
    return matches.where((m) => m.status != MatchStatus.finished).toList()
      ..sort((a, b) => a.kickoffAt.compareTo(b.kickoffAt));
  }
}

class _MatchTabList extends StatelessWidget {
  const _MatchTabList({
    required this.matches,
    required this.emptyText,
  });

  final List<MatchEntity> matches;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) {
      return EmptyView(message: emptyText);
    }

    return RefreshIndicator(
      onRefresh: () => context.read<MatchListCubit>().loadMatches(),
      child: ListView.builder(
        itemCount: matches.length,
        itemBuilder: (context, index) {
          final match = matches[index];
          return MatchCard(
            match: match,
            onTap: () => AppNavigator.toMatchDetail(context, match),
          );
        },
      ),
    );
  }
}
