import 'package:flutter/material.dart';

import '../../../../core/designsystem/app_dimens.dart';
import '../../../../core/designsystem/app_theme.dart';
import '../../domain/entities/match_entity.dart';

class MatchCard extends StatelessWidget {
  const MatchCard({super.key, required this.match});

  final MatchEntity match;

  @override
  Widget build(BuildContext context) {
    final scoreText = (match.homeScore != null && match.awayScore != null)
        ? '${match.homeScore} - ${match.awayScore}'
        : 'vs';
    final dateText =
        '${match.kickoffAt.day.toString().padLeft(2, '0')}/'
        '${match.kickoffAt.month.toString().padLeft(2, '0')}/'
        '${match.kickoffAt.year}';

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  match.league,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: context.appColors.textSecondary,
                      ),
                ),
                Text(
                  match.status != null && match.status!.isNotEmpty
                      ? '$dateText • ${match.status}'
                      : dateText,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.appColors.textSecondary,
                      ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    match.homeTeam,
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Text(
                    scoreText,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: context.appColors.brandPrimary,
                        ),
                  ),
                ),
                Expanded(
                  child: Text(
                    match.awayTeam,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
