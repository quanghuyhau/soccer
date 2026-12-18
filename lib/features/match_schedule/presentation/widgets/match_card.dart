import 'package:flutter/material.dart';

import '../../../../core/designsystem/app_dimens.dart';
import '../../../../core/designsystem/app_theme.dart';
import '../../domain/entities/match_entity.dart';

class MatchCard extends StatelessWidget {
  const MatchCard({
    super.key,
    required this.match,
    this.onTap,
  });

  final MatchEntity match;
  final VoidCallback? onTap;

  bool _isManUtd(String name) {
    final lower = name.toLowerCase();
    return lower.contains('manchester united') || lower.contains('man united');
  }

  @override
  Widget build(BuildContext context) {
    final kickoff = match.kickoffAt;
    final dateText =
        '${kickoff.day.toString().padLeft(2, '0')}/'
        '${kickoff.month.toString().padLeft(2, '0')}/'
        '${kickoff.year}';
    final timeText =
        '${kickoff.hour.toString().padLeft(2, '0')}:'
        '${kickoff.minute.toString().padLeft(2, '0')}';

    final centerText = switch (match.status) {
      MatchStatus.finished || MatchStatus.live
          when match.homeScore != null && match.awayScore != null =>
        '${match.homeScore} - ${match.awayScore}',
      _ => timeText,
    };

    final statusBadge = switch (match.status) {
      MatchStatus.live => 'LIVE',
      MatchStatus.finished => match.statusDetail ?? 'FT',
      MatchStatus.scheduled => dateText,
    };

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    match.league,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: context.appColors.textSecondary,
                        ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  match.status == MatchStatus.finished
                      ? '$dateText • $statusBadge'
                      : statusBadge,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: match.status == MatchStatus.live
                            ? context.appColors.error
                            : context.appColors.textSecondary,
                        fontWeight: match.status == MatchStatus.live
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _TeamColumn(
                    name: match.homeTeam,
                    logoUrl: match.homeLogoUrl,
                    highlight: _isManUtd(match.homeTeam),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Text(
                    centerText,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: context.appColors.brandPrimary,
                        ),
                  ),
                ),
                Expanded(
                  child: _TeamColumn(
                    name: match.awayTeam,
                    logoUrl: match.awayLogoUrl,
                    highlight: _isManUtd(match.awayTeam),
                  ),
                ),
              ],
            ),
            if (match.venue != null && match.venue!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                match.venue!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.appColors.textSecondary,
                    ),
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }
}

class _TeamColumn extends StatelessWidget {
  const _TeamColumn({
    required this.name,
    required this.logoUrl,
    required this.highlight,
  });

  final String name;
  final String? logoUrl;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (logoUrl != null)
          Image.network(
            logoUrl!,
            width: 32,
            height: 32,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.shield_outlined, size: 32),
          )
        else
          const Icon(Icons.shield_outlined, size: 32),
        const SizedBox(height: AppSpacing.xs),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
              ),
        ),
      ],
    );
  }
}
