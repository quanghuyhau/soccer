import 'package:flutter/material.dart';

import '../../domain/entities/ticker_entity.dart';
import '../cubit/live_ticker_state.dart';
import 'price_board_theme.dart';

/// Horizontal row of dark green/red market summary cards modeled after
/// VNIndex / VN30 / HNXIndex cards on Vietnamese stock boards.
class MarketIndexCards extends StatelessWidget {
  const MarketIndexCards({
    super.key,
    required this.state,
  });

  final LiveTickerState state;

  @override
  Widget build(BuildContext context) {
    final featured = state.orderedTickers.take(3).toList();
    return SizedBox(
      height: 82,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        children: [
          _BoardSummaryCard(state: state),
          for (final ticker in featured) ...[
            const SizedBox(width: 6),
            _TickerIndexCard(ticker: ticker),
          ],
        ],
      ),
    );
  }
}

class _BoardSummaryCard extends StatelessWidget {
  const _BoardSummaryCard({required this.state});

  final LiveTickerState state;

  @override
  Widget build(BuildContext context) {
    final avg = state.boardAverageChangePercent;
    final isPositive = avg >= 0;
    final bgColor = isPositive
        ? const Color(0xFF0A4718)
        : const Color(0xFF5A0B0B);
    final accentColor = isPositive
        ? PriceBoardPalette.greenText
        : PriceBoardPalette.redText;

    return Container(
      width: 172,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  state.activeBoard.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${isPositive ? '+' : ''}${avg.toStringAsFixed(2)}%',
                style: TextStyle(
                  color: accentColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Text(
            'Ticks: ${state.totalMessagesReceived}  •  ${state.orderedTickers.length}/${state.subscribedSymbols.length} mã',
            style: const TextStyle(
              color: Color(0xFFD0E6D5),
              fontSize: 10.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _BreadthChip(
                icon: '▲',
                count: state.advancersCount,
                color: PriceBoardPalette.greenText,
              ),
              _BreadthChip(
                icon: '■',
                count: state.unchangedCount,
                color: PriceBoardPalette.yellowText,
              ),
              _BreadthChip(
                icon: '▼',
                count: state.declinersCount,
                color: PriceBoardPalette.redText,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TickerIndexCard extends StatelessWidget {
  const _TickerIndexCard({required this.ticker});

  final TickerEntity ticker;

  @override
  Widget build(BuildContext context) {
    final isPositive = ticker.changePercent >= 0;
    final bgColor = isPositive
        ? const Color(0xFF0A4718)
        : const Color(0xFF5A0B0B);
    final accentColor = PriceBoardPalette.statusColorForChange(
      ticker.changePercent,
    );

    return Container(
      width: 158,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                ticker.shortCode,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                PriceBoardPalette.formatPrice(ticker.price),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Text(
            '${PriceBoardPalette.formatSignedChange(ticker.changeAmount)} (${isPositive ? '+' : ''}${ticker.changePercent.toStringAsFixed(2)}%)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accentColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            'KL: ${PriceBoardPalette.formatVolume(ticker.volume)}',
            style: const TextStyle(
              color: Color(0xFFD0D8D2),
              fontSize: 10.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _BreadthChip extends StatelessWidget {
  const _BreadthChip({
    required this.icon,
    required this.count,
    required this.color,
  });

  final String icon;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(icon, style: TextStyle(color: color, fontSize: 9.5)),
        const SizedBox(width: 3),
        Text(
          '$count',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
