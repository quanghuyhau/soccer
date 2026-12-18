import 'package:flutter/material.dart';

import '../../../../core/designsystem/app_dimens.dart';
import '../../../../core/designsystem/app_theme.dart';
import '../../../../core/ui/widgets/empty_view.dart';
import '../../domain/entities/match_entity.dart';

/// Detail screen reached via `AppNavigator.toMatchDetail(context, match)`.
class MatchDetailPage extends StatelessWidget {
  const MatchDetailPage({
    super.key,
    required this.matchId,
    this.match,
  });

  final String matchId;
  final MatchEntity? match;

  @override
  Widget build(BuildContext context) {
    final item = match;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết trận đấu'),
      ),
      body: item == null
          ? EmptyView(message: 'Không tìm thấy thông tin trận #$matchId.')
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        children: [
                          Text(
                            item.league,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: context.appColors.textSecondary,
                                ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              Expanded(
                                child: _TeamBadge(
                                  name: item.homeTeam,
                                  logoUrl: item.homeLogoUrl,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                ),
                                child: Text(
                                  item.homeScore != null &&
                                          item.awayScore != null
                                      ? '${item.homeScore} - ${item.awayScore}'
                                      : 'VS',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: context.appColors.brandPrimary,
                                      ),
                                ),
                              ),
                              Expanded(
                                child: _TeamBadge(
                                  name: item.awayTeam,
                                  logoUrl: item.awayLogoUrl,
                                ),
                              ),
                            ],
                          ),
                          if (item.statusDetail != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Chip(label: Text(item.statusDetail!)),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _InfoRow(
                    icon: Icons.schedule,
                    label: 'Thời gian',
                    value: _formatDateTime(item.kickoffAt),
                  ),
                  if (item.venue != null && item.venue!.isNotEmpty)
                    _InfoRow(
                      icon: Icons.stadium_outlined,
                      label: 'Sân vận động',
                      value: item.venue!,
                    ),
                  _InfoRow(
                    icon: Icons.tag,
                    label: 'Mã trận đấu',
                    value: '#${item.id}',
                  ),
                ],
              ),
            ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$h:$min • $d/$m/${dt.year}';
  }
}

class _TeamBadge extends StatelessWidget {
  const _TeamBadge({required this.name, this.logoUrl});

  final String name;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (logoUrl != null)
          Image.network(
            logoUrl!,
            width: 52,
            height: 52,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.shield_outlined, size: 52),
          )
        else
          const Icon(Icons.shield_outlined, size: 52),
        const SizedBox(height: AppSpacing.sm),
        Text(
          name,
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: context.appColors.brandPrimary),
      title: Text(label, style: Theme.of(context).textTheme.labelMedium),
      subtitle: Text(value, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}
