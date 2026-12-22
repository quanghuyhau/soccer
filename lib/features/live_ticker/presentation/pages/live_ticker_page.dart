import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/realtime/realtime_connection_state.dart';
import '../../../../core/ui/effect_listener.dart';
import '../../domain/entities/ticker_entity.dart';
import '../cubit/live_ticker_cubit.dart';
import '../cubit/live_ticker_state.dart';
import '../widgets/market_index_cards.dart';
import '../widgets/price_board_table.dart';
import '../widgets/price_board_theme.dart';

// Màn hình Bảng giá WebSocket Realtime.
// Dùng BlocProvider tạo mới LiveTickerCubit và gọi start() ngay khi mở màn.
class LiveTickerPage extends StatelessWidget {
  const LiveTickerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LiveTickerCubit>(
      create: (_) => sl<LiveTickerCubit>()..start(),
      child: EffectListener<LiveTickerCubit, LiveTickerEffect>(
        onEffect: (context, effect) {
          switch (effect) {
            case LiveTickerToastEffect(:final message):
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(message)),
              );
          }
        },
        child: const _LiveTickerBoardView(),
      ),
    );
  }
}

class _LiveTickerBoardView extends StatefulWidget {
  const _LiveTickerBoardView();

  @override
  State<_LiveTickerBoardView> createState() => _LiveTickerBoardViewState();
}

// Gắn WidgetsBindingObserver để lắng nghe sự kiện app xuống nền / mở lại,
// giúp tự ngắt WebSocket tiết kiệm pin khi user không còn nhìn màn hình.
class _LiveTickerBoardViewState extends State<_LiveTickerBoardView>
    with WidgetsBindingObserver {
  bool _showLogs = false; // Ẩn/hiện khung Nhật ký luồng WebSocket ở đáy màn hình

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
    final cubit = context.read<LiveTickerCubit>();
    if (state == AppLifecycleState.paused) {
      cubit.onAppPaused(); // App vào background -> ngắt kết nối
    } else if (state == AppLifecycleState.resumed) {
      cubit.onAppResumed(); // Quay lại app -> tự nối lại
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: PriceBoardPalette.background,
      ),
      child: Scaffold(
        backgroundColor: PriceBoardPalette.background,
        body: SafeArea(
          child: BlocBuilder<LiveTickerCubit, LiveTickerState>(
            builder: (context, state) {
              final cubit = context.read<LiveTickerCubit>();
              return Column(
                children: [
                  // 1. Thanh tiêu đề: tên bảng, trạng thái kết nối, nút ngắt/nối, nút sắp xếp
                  _BoardTopBar(
                    state: state,
                    showLogs: _showLogs,
                    onSortChanged: cubit.changeSort,
                    onToggleConnection: cubit.toggleConnection,
                    onToggleLogs: () => setState(() => _showLogs = !_showLogs),
                  ),
                  // 2. Dãy tab chuyển nhóm mã (gửi UNSUBSCRIBE cũ + SUBSCRIBE mới)
                  _BoardTabBar(
                    activeBoard: state.activeBoard,
                    onSelectBoard: cubit.selectBoard,
                  ),
                  // 3. Hàng thẻ Index tổng quan thị trường lướt ngang
                  MarketIndexCards(state: state),
                  const SizedBox(height: 2),
                  // 4. Bảng giá điện tử chính (cột Mã cố định + Mua/Khớp/Bán nháy sáng)
                  Expanded(
                    child: state.orderedTickers.isEmpty
                        ? _WaitingView(connectionState: state.connectionState)
                        : PriceBoardTable(
                            tickers: state.orderedTickers,
                            onToggleSort: () {
                              final nextIndex = (state.sortOrder.index + 1) %
                                  TickerSortOrder.values.length;
                              cubit.changeSort(
                                TickerSortOrder.values[nextIndex],
                              );
                            },
                          ),
                  ),
                  // 5. Ngăn kéo Nhật ký luồng WebSocket (bật bằng nút góc phải trên)
                  if (_showLogs)
                    _EventLogDrawer(
                      logs: state.eventLogs,
                      onClear: cubit.clearLogs,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BoardTopBar extends StatelessWidget {
  const _BoardTopBar({
    required this.state,
    required this.showLogs,
    required this.onSortChanged,
    required this.onToggleConnection,
    required this.onToggleLogs,
  });

  final LiveTickerState state;
  final bool showLogs;
  final ValueChanged<TickerSortOrder> onSortChanged;
  final VoidCallback onToggleConnection;
  final VoidCallback onToggleLogs;

  @override
  Widget build(BuildContext context) {
    final (statusText, dotColor) = switch (state.connectionState) {
      RealtimeConnectionState.connected => (
          'Trực tuyến | ${_formatClock(state.lastUpdatedAt)}',
          PriceBoardPalette.greenText,
        ),
      RealtimeConnectionState.connecting => (
          'Đang bắt tay WebSocket...',
          PriceBoardPalette.yellowText,
        ),
      RealtimeConnectionState.reconnecting => (
          'Mất kết nối — đang tự nối lại...',
          Colors.orangeAccent,
        ),
      RealtimeConnectionState.disconnected => (
          'Đã ngắt kết nối',
          PriceBoardPalette.redText,
        ),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
      color: PriceBoardPalette.background,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            color: Colors.white70,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.activeBoard.label,
                  style: const TextStyle(
                    color: PriceBoardPalette.cyanText,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: PriceBoardPalette.mutedText,
                          fontSize: 11,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Nút bật/tắt kết nối nhanh (biểu tượng đám mây)
          IconButton(
            tooltip: state.connectionState == RealtimeConnectionState.disconnected
                ? 'Kết nối WebSocket'
                : 'Ngắt kết nối WebSocket',
            onPressed: onToggleConnection,
            icon: Icon(
              state.connectionState == RealtimeConnectionState.connected
                  ? Icons.cloud_done
                  : Icons.cloud_off,
              color: dotColor,
              size: 20,
            ),
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            padding: EdgeInsets.zero,
          ),
          const SizedBox(width: 4),
          // Menu chọn kiểu sắp xếp (`Mã A-Z ▾`)
          PopupMenuButton<TickerSortOrder>(
            initialValue: state.sortOrder,
            color: PriceBoardPalette.headerBg,
            onSelected: onSortChanged,
            itemBuilder: (context) => [
              for (final order in TickerSortOrder.values)
                PopupMenuItem(
                  value: order,
                  child: Text(
                    order.label,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                border: Border.all(color: PriceBoardPalette.cyanText),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.sortOrder.label,
                    style: const TextStyle(
                      color: PriceBoardPalette.cyanText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 16,
                    color: PriceBoardPalette.cyanText,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: showLogs ? 'Ẩn nhật ký WebSocket' : 'Xem nhật ký WebSocket',
            onPressed: onToggleLogs,
            icon: Icon(
              showLogs ? Icons.terminal : Icons.tune,
              color: PriceBoardPalette.cyanText,
              size: 20,
            ),
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  String _formatClock(DateTime? time) {
    final t = time ?? DateTime.now();
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    final ss = t.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }
}

class _BoardTabBar extends StatelessWidget {
  const _BoardTabBar({
    required this.activeBoard,
    required this.onSelectBoard,
  });

  final MarketBoardTab activeBoard;
  final ValueChanged<MarketBoardTab> onSelectBoard;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        itemCount: MarketBoardTab.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final tab = MarketBoardTab.values[index];
          final selected = tab == activeBoard;
          return GestureDetector(
            onTap: () => onSelectBoard(tab),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: selected
                    ? PriceBoardPalette.activeTabBlue
                    : PriceBoardPalette.inactiveTabBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                tab.label,
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : PriceBoardPalette.inactiveTabText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WaitingView extends StatelessWidget {
  const _WaitingView({required this.connectionState});

  final RealtimeConnectionState connectionState;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (connectionState != RealtimeConnectionState.disconnected) ...[
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: PriceBoardPalette.cyanText,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            connectionState == RealtimeConnectionState.disconnected
                ? 'WebSocket đang ngắt kết nối.\nBấm biểu tượng đám mây ở góc trên để kết nối lại.'
                : 'Đang nhận dữ liệu bảng giá & sổ lệnh từ Binance...',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: PriceBoardPalette.mutedText,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventLogDrawer extends StatelessWidget {
  const _EventLogDrawer({
    required this.logs,
    required this.onClear,
  });

  final List<RealtimeEventLog> logs;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: PriceBoardPalette.surface,
        border: Border(top: BorderSide(color: PriceBoardPalette.gridBorder)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                const Text(
                  'Nhật ký luồng WebSocket (Binance /stream)',
                  style: TextStyle(
                    color: PriceBoardPalette.cyanText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onClear,
                  child: const Text(
                    'Xóa',
                    style: TextStyle(
                      color: PriceBoardPalette.mutedText,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: logs.isEmpty
                ? const Center(
                    child: Text(
                      'Chưa có sự kiện nào.',
                      style: TextStyle(
                        color: PriceBoardPalette.mutedText,
                        fontSize: 11.5,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: logs.length,
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      final hh = log.timestamp.hour.toString().padLeft(2, '0');
                      final mm =
                          log.timestamp.minute.toString().padLeft(2, '0');
                      final ss =
                          log.timestamp.second.toString().padLeft(2, '0');
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '[$hh:$mm:$ss] [${log.tag}] ${log.message}',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: Color(0xFFB5C0CE),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
