import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/realtime/realtime_connection_state.dart';
import '../../../../core/ui/effect_listener.dart';
import '../../domain/entities/metal_quote_entity.dart';
import '../cubit/gold_silver_cubit.dart';
import '../cubit/gold_silver_state.dart';

class GoldSilverScreen extends StatelessWidget {
  const GoldSilverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<GoldSilverCubit>(
      create: (_) => sl<GoldSilverCubit>()..start(),
      child: EffectListener<GoldSilverCubit, GoldSilverEffect>(
        onEffect: (context, effect) {
          switch (effect) {
            case GoldSilverQuoteSelectedEffect(:final quote):
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Chốt báo giá ${quote.name}: Mua ${_formatVnd(quote.bid)} đ | Bán ${_formatVnd(quote.ask)} đ (${quote.unit})',
                  ),
                ),
              );
          }
        },
        child: const _GoldSilverView(),
      ),
    );
  }
}

class _GoldSilverView extends StatefulWidget {
  const _GoldSilverView();

  @override
  State<_GoldSilverView> createState() => _GoldSilverViewState();
}

// Gắn WidgetsBindingObserver để tự ngắt WebSocket khi app xuống nền
// và nối lại khi user mở lại app.
class _GoldSilverViewState extends State<_GoldSilverView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cubit = context.read<GoldSilverCubit>();
    if (state == AppLifecycleState.paused) {
      cubit.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      cubit.onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData.dark(useMaterial3: true),
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0D12),
        appBar: AppBar(
          backgroundColor: const Color(0xFF12151E),
          title: const Text(
            'Bảng giá Vàng & Bạc',
            style: TextStyle(
              color: Color(0xFFFFD54F),
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
          actions: [
            BlocBuilder<GoldSilverCubit, GoldSilverState>(
              buildWhen: (prev, curr) =>
              prev.connectionState != curr.connectionState,
              builder: (context, state) {
                final isConnected =
                    state.connectionState == RealtimeConnectionState.connected;
                return IconButton(
                  tooltip: isConnected ? 'Ngắt kết nối' : 'Kết nối lại',
                  icon: Icon(
                    isConnected ? Icons.cloud_done : Icons.cloud_off,
                    color: isConnected
                        ? const Color(0xFF00E676)
                        : const Color(0xFFFF5252),
                  ),
                  onPressed: () =>
                      context.read<GoldSilverCubit>().toggleConnection(),
                );
              },
            ),
          ],
        ),
        body: BlocBuilder<GoldSilverCubit, GoldSilverState>(
          builder: (context, state) {
            return Column(
              children: [
                _StatusBanner(state: state),
                _TableHeader(),
                Expanded(
                  child: state.quotes.isEmpty
                      ? Center(
                    child: state.connectionState ==
                        RealtimeConnectionState.disconnected
                        ? const Text('WebSocket đang ngắt kết nối.')
                        : const CircularProgressIndicator(
                      color: Color(0xFFFFD54F),
                    ),
                  )
                      : ListView.builder(
                    itemCount: state.quotes.length,
                    itemBuilder: (context, index) {
                      final quote = state.quotes[index];
                      // RepaintBoundary cô lập vùng vẽ lại từng dòng.
                      return RepaintBoundary(
                        key: ValueKey(quote.code),
                        child: _MetalRow(
                          quote: quote,
                          canTrade: state.canTrade,
                          onTap: () => context
                              .read<GoldSilverCubit>()
                              .selectQuote(quote),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.state});

  final GoldSilverState state;

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (state.connectionState) {
      RealtimeConnectionState.connected => (
      'Trực tuyến (PAXG/USDT) • ${state.totalTicks} nhịp',
      const Color(0xFF00E676),
      ),
      RealtimeConnectionState.connecting => (
      'Đang bắt tay WebSocket...',
      const Color(0xFFFFD54F),
      ),
      RealtimeConnectionState.reconnecting => (
      'Mất kết nối — đang tự nối lại (Tạm khóa đặt lệnh)',
      Colors.orangeAccent,
      ),
      RealtimeConnectionState.disconnected => (
      'Đã ngắt kết nối — Tạm khóa đặt lệnh để tránh chốt nhầm giá cũ',
      const Color(0xFFFF5252),
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: const Color(0xFF151923),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: Color(0xFFB0BAC9),
      fontSize: 12,
      fontWeight: FontWeight.w600,
    );
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      color: const Color(0xFF1E222D),
      child: const Row(
        children: [
          Expanded(flex: 36, child: Text('Sản phẩm', style: style)),
          Expanded(
            flex: 22,
            child: Text('Mua vào', textAlign: TextAlign.right, style: style),
          ),
          Expanded(
            flex: 22,
            child: Text('Bán ra', textAlign: TextAlign.right, style: style),
          ),
          Expanded(
            flex: 20,
            child: Text('Chênh / %', textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

class _MetalRow extends StatelessWidget {
  const _MetalRow({
    required this.quote,
    required this.canTrade,
    required this.onTap,
  });

  final MetalQuoteEntity quote;
  final bool canTrade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = quote.changePercent >= 0
        ? const Color(0xFF00E676)
        : const Color(0xFFFF5252);
    final flashColor = switch (quote.direction) {
      MetalPriceDirection.up => const Color(0xFF00E676),
      MetalPriceDirection.down => const Color(0xFFFF5252),
      MetalPriceDirection.unchanged => const Color(0xFFFFD54F),
    };

    return InkWell(
      onTap: canTrade ? onTap : null,
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFF202530))),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 36,
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: quote.isGold
                          ? const Color(0xFFB28704)
                          : const Color(0xFF546E7A),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      quote.code,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          quote.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          quote.unit,
                          style: const TextStyle(
                            color: Color(0xFF8C96A6),
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 22,
              child: _FlashPriceText(
                text: _formatVnd(quote.bid),
                color: color,
                flashColor: flashColor,
              ),
            ),
            Expanded(
              flex: 22,
              child: _FlashPriceText(
                text: _formatVnd(quote.ask),
                color: color,
                flashColor: flashColor,
                bold: true,
              ),
            ),
            Expanded(
              flex: 20,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatVnd(quote.spread),
                    style: const TextStyle(
                      color: Color(0xFFD0D8E5),
                      fontSize: 11,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    '${quote.changePercent >= 0 ? '+' : ''}${quote.changePercent.toStringAsFixed(2)}%',
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Ô giá tự nháy sáng nền trong 420ms mỗi khi chữ số thay đổi.
class _FlashPriceText extends StatefulWidget {
  const _FlashPriceText({
    required this.text,
    required this.color,
    required this.flashColor,
    this.bold = false,
  });

  final String text;
  final Color color;
  final Color flashColor;
  final bool bold;

  @override
  State<_FlashPriceText> createState() => _FlashPriceTextState();
}

class _FlashPriceTextState extends State<_FlashPriceText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didUpdateWidget(covariant _FlashPriceText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final opacity =
        _controller.isAnimating ? (1 - _controller.value) * 0.35 : 0.0;
        return Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: widget.flashColor.withValues(alpha: opacity),
            borderRadius: BorderRadius.circular(4),
          ),
          child: child,
        );
      },
      child: Text(
        widget.text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: widget.color,
          fontSize: 11.5,
          fontWeight: widget.bold ? FontWeight.w700 : FontWeight.w500,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

// Định dạng tiền VNĐ có dấu chấm phân cách hàng nghìn (vd: 11265000 -> 11.265.000).
String _formatVnd(double value) {
  final rounded = value.round();
  final negative = rounded < 0;
  final digits = rounded.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final posFromRight = digits.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return negative ? '-$buffer' : buffer.toString();
}