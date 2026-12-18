import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/designsystem/app_dimens.dart';
import '../../../../core/designsystem/app_theme.dart';
import '../../../../core/ui/ui_error.dart';
import '../../../../core/ui/widgets/empty_view.dart';
import '../../../../core/ui/widgets/error_view.dart';
import '../../../../core/ui/widgets/loading_view.dart';
import '../../domain/entities/player_stat_entity.dart';
import '../cubit/player_stats_cubit.dart';
import '../cubit/player_stats_state.dart';

class PlayerStatsTab extends StatelessWidget {
  const PlayerStatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlayerStatsCubit, PlayerStatsState>(
      builder: (context, state) {
        return switch (state) {
          PlayerStatsInitial() || PlayerStatsLoading() => const LoadingView(),
          PlayerStatsError(:final error) => ErrorView(
              message: error.toMessage(context),
              onRetry: () => context.read<PlayerStatsCubit>().loadStats(),
            ),
          PlayerStatsLoaded(:final players, :final sortBy) => Column(
              children: [
                _SortBar(selected: sortBy),
                Expanded(
                  child: players.isEmpty
                      ? const EmptyView(
                          message: 'Chưa có dữ liệu thống kê cầu thủ MU.',
                        )
                      : RefreshIndicator(
                          onRefresh: () =>
                              context.read<PlayerStatsCubit>().loadStats(),
                          child: ListView.builder(
                            itemCount: players.length,
                            itemBuilder: (context, index) => _PlayerStatCard(
                              rank: index + 1,
                              player: players[index],
                            ),
                          ),
                        ),
                ),
              ],
            ),
        };
      },
    );
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.selected});

  final PlayerStatSort selected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: PlayerStatSort.values.map((sort) {
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: ChoiceChip(
              label: Text(sort.label),
              selected: sort == selected,
              onSelected: (_) {
                if (sort != selected) {
                  context.read<PlayerStatsCubit>().changeSort(sort);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PlayerStatCard extends StatelessWidget {
  const _PlayerStatCard({
    required this.rank,
    required this.player,
  });

  final int rank;
  final PlayerStatEntity player;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '#$rank',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: context.appColors.textSecondary,
                    ),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: player.photoUrl != null
                  ? Image.network(
                      player.photoUrl!,
                      width: 40,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _avatarFallback(context),
                    )
                  : _avatarFallback(context),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          player.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.appColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          player.position.shortLabel,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${player.minutes} phút thi đấu',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.appColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
            _StatBadge(emoji: '⚽', value: player.goals),
            _StatBadge(emoji: '🎯', value: player.assists),
            _StatBadge(emoji: '🟨', value: player.yellowCards),
            _StatBadge(emoji: '🟥', value: player.redCards),
          ],
        ),
      ),
    );
  }

  Widget _avatarFallback(BuildContext context) {
    return Container(
      width: 40,
      height: 48,
      color: context.appColors.surfaceVariant,
      alignment: Alignment.center,
      child: const Icon(Icons.person_outline, size: 22),
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({
    required this.emoji,
    required this.value,
  });

  final String emoji;
  final int value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 12)),
          Text(
            '$value',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: value > 0 ? FontWeight.bold : FontWeight.normal,
                  color: value > 0
                      ? context.appColors.textPrimary
                      : context.appColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}
