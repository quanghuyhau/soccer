import 'package:flutter/material.dart';

import '../../domain/entities/ticker_entity.dart';
import 'price_board_theme.dart';

// Bảng điện tử realtime kiểu chứng khoán:
// - Cột Mã cố định bên trái (tô màu xanh/đỏ/vàng đậm theo trạng thái).
// - Hàng tiêu đề cột (Mua 3..Bán 3) ghim cố định ở trên cùng.
// - Cuộn ngang đồng bộ giữa hàng tiêu đề và các dòng dữ liệu bên dưới.
// - Hiệu ứng nháy sáng từng ô mỗi khi giá hoặc khối lượng vừa đổi.
class PriceBoardTable extends StatefulWidget {
  const PriceBoardTable({
    super.key,
    required this.tickers,
    required this.onToggleSort,
  });

  final List<TickerEntity> tickers;
  final VoidCallback onToggleSort;

  @override
  State<PriceBoardTable> createState() => _PriceBoardTableState();
}

class _PriceBoardTableState extends State<PriceBoardTable> {
  static const double _symbolColWidth = 66;
  static const double _cellWidth = 76;
  static const double _headerHeight = 32;
  static const double _rowHeight = 44;

  // 2 ScrollController liên kết với nhau để khi kéo ngang bảng dữ liệu,
  // hàng tiêu đề cột ở trên cũng trượt theo khớp từng pixel.
  final ScrollController _headerHController = ScrollController();
  final ScrollController _bodyHController = ScrollController();
  bool _isSyncingScroll = false; // Cờ tránh vòng lặp vô hạn khi 2 controller kéo nhau

  @override
  void initState() {
    super.initState();
    _headerHController.addListener(_syncFromHeader);
    _bodyHController.addListener(_syncFromBody);
  }

  @override
  void dispose() {
    _headerHController
      ..removeListener(_syncFromHeader)
      ..dispose();
    _bodyHController
      ..removeListener(_syncFromBody)
      ..dispose();
    super.dispose();
  }

  void _syncFromHeader() {
    if (_isSyncingScroll || !_bodyHController.hasClients) return;
    _isSyncingScroll = true;
    _bodyHController.jumpTo(_headerHController.offset);
    _isSyncingScroll = false;
  }

  void _syncFromBody() {
    if (_isSyncingScroll || !_headerHController.hasClients) return;
    _isSyncingScroll = true;
    _headerHController.jumpTo(_bodyHController.offset);
    _isSyncingScroll = false;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeaderRow(),
        Expanded(
          // Cuộn dọc chung cho cả cột Mã bên trái và các cột giá bên phải
          // để các dòng luôn thẳng hàng tuyệt đối.
          child: SingleChildScrollView(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cột Mã cố định bên trái (không bị trôi khi vuốt ngang)
                SizedBox(
                  width: _symbolColWidth,
                  child: Column(
                    children: [
                      for (final ticker in widget.tickers)
                        _SymbolBadgeCell(
                          key: ValueKey('sym_${ticker.symbol}'),
                          ticker: ticker,
                          height: _rowHeight,
                        ),
                    ],
                  ),
                ),
                // Phần các cột giá & sổ lệnh vuốt ngang ở bên phải
                Expanded(
                  child: SingleChildScrollView(
                    controller: _bodyHController,
                    scrollDirection: Axis.horizontal,
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      children: [
                        for (final ticker in widget.tickers)
                          // RepaintBoundary cô lập vùng vẽ lại: 1 dòng nháy sáng
                          // sẽ không ép Flutter vẽ lại các dòng lân cận.
                          RepaintBoundary(
                            key: ValueKey('row_${ticker.symbol}'),
                            child: _PriceDataRow(
                              ticker: ticker,
                              cellWidth: _cellWidth,
                              rowHeight: _rowHeight,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderRow() {
    const columns = [
      ('Mua 3', false),
      ('Mua 2', false),
      ('Mua 1', false),
      ('Khớp ⇅', true),
      ('+/-', true),
      ('Bán 1', false),
      ('Bán 2', false),
      ('Bán 3', false),
    ];

    return Container(
      height: _headerHeight,
      decoration: const BoxDecoration(
        color: PriceBoardPalette.headerBg,
        border: Border(
          top: BorderSide(color: PriceBoardPalette.gridBorder),
          bottom: BorderSide(color: PriceBoardPalette.gridBorder),
        ),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: widget.onToggleSort,
            child: Container(
              width: _symbolColWidth,
              height: _headerHeight,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                border: Border(
                  right: BorderSide(color: PriceBoardPalette.gridBorder),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Mã',
                    style: TextStyle(
                      color: PriceBoardPalette.cyanText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.unfold_more,
                    size: 14,
                    color: PriceBoardPalette.cyanText,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: _headerHController,
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              child: Row(
                children: [
                  for (final (label, highlighted) in columns)
                    Container(
                      width: _cellWidth,
                      height: _headerHeight,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: highlighted
                            ? const Color(0xFF2D313C)
                            : PriceBoardPalette.headerBg,
                        border: const Border(
                          right:
                              BorderSide(color: PriceBoardPalette.gridBorder),
                        ),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          color: highlighted
                              ? Colors.white
                              : const Color(0xFFCFD6E0),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SymbolBadgeCell extends StatelessWidget {
  const _SymbolBadgeCell({
    super.key,
    required this.ticker,
    required this.height,
  });

  final TickerEntity ticker;
  final double height;

  @override
  Widget build(BuildContext context) {
    final badgeColor = PriceBoardPalette.badgeColorForChange(
      ticker.changePercent,
    );

    return Container(
      height: height,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: badgeColor,
        border: const Border(
          bottom: BorderSide(color: PriceBoardPalette.background, width: 1),
          right: BorderSide(color: PriceBoardPalette.gridBorder),
        ),
      ),
      child: Text(
        ticker.shortCode,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _PriceDataRow extends StatelessWidget {
  const _PriceDataRow({
    required this.ticker,
    required this.cellWidth,
    required this.rowHeight,
  });

  final TickerEntity ticker;
  final double cellWidth;
  final double rowHeight;

  @override
  Widget build(BuildContext context) {
    // Tách 3 mức giá Mua (bids) và 3 mức giá Bán (asks) từ sổ lệnh depth5.
    final bid3 = ticker.bids.length > 2 ? ticker.bids[2] : null;
    final bid2 = ticker.bids.length > 1 ? ticker.bids[1] : null;
    final bid1 = ticker.bids.isNotEmpty ? ticker.bids[0] : null;
    final ask1 = ticker.asks.isNotEmpty ? ticker.asks[0] : null;
    final ask2 = ticker.asks.length > 1 ? ticker.asks[1] : null;
    final ask3 = ticker.asks.length > 2 ? ticker.asks[2] : null;

    final matchColor = PriceBoardPalette.statusColorForChange(
      ticker.changePercent,
    );
    final flashColor = switch (ticker.priceDirection) {
      PriceDirection.up => PriceBoardPalette.greenText,
      PriceDirection.down => PriceBoardPalette.redText,
      PriceDirection.unchanged => PriceBoardPalette.yellowText,
    };

    final changePctStr =
        '${ticker.changePercent >= 0 ? '+' : ''}${ticker.changePercent.toStringAsFixed(2)}%';

    return SizedBox(
      height: rowHeight,
      child: Row(
        children: [
          _OrderBookCell(
            level: bid3,
            openPrice: ticker.openPrice,
            width: cellWidth,
            height: rowHeight,
          ),
          _OrderBookCell(
            level: bid2,
            openPrice: ticker.openPrice,
            width: cellWidth,
            height: rowHeight,
          ),
          _OrderBookCell(
            level: bid1,
            openPrice: ticker.openPrice,
            width: cellWidth,
            height: rowHeight,
          ),
          // Cột Khớp: dòng trên là Giá khớp, dòng dưới là Tổng khối lượng 24h
          _FlashingTwoLineCell(
            topText: PriceBoardPalette.formatPrice(ticker.price),
            bottomText: PriceBoardPalette.formatVolume(ticker.volume),
            textColor: matchColor,
            flashColor: flashColor,
            baseBg: PriceBoardPalette.matchColumnBg,
            width: cellWidth,
            height: rowHeight,
            boldTop: true,
          ),
          // Cột +/-: dòng trên là biến động tuyệt đối, dòng dưới là %
          _FlashingTwoLineCell(
            topText: PriceBoardPalette.formatSignedChange(ticker.changeAmount),
            bottomText: changePctStr,
            textColor: const Color(0xFFD5DCE6),
            flashColor: flashColor,
            baseBg: PriceBoardPalette.matchColumnBg,
            width: cellWidth,
            height: rowHeight,
          ),
          _OrderBookCell(
            level: ask1,
            openPrice: ticker.openPrice,
            width: cellWidth,
            height: rowHeight,
          ),
          _OrderBookCell(
            level: ask2,
            openPrice: ticker.openPrice,
            width: cellWidth,
            height: rowHeight,
          ),
          _OrderBookCell(
            level: ask3,
            openPrice: ticker.openPrice,
            width: cellWidth,
            height: rowHeight,
          ),
        ],
      ),
    );
  }
}

class _OrderBookCell extends StatelessWidget {
  const _OrderBookCell({
    required this.level,
    required this.openPrice,
    required this.width,
    required this.height,
  });

  final OrderBookLevel? level;
  final double openPrice;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (level == null) {
      return _FlashingTwoLineCell(
        topText: '-',
        bottomText: '-',
        textColor: PriceBoardPalette.mutedText,
        flashColor: PriceBoardPalette.yellowText,
        baseBg: PriceBoardPalette.background,
        width: width,
        height: height,
      );
    }

    final color = PriceBoardPalette.priceColorAgainstOpen(
      level!.price,
      openPrice,
    );

    return _FlashingTwoLineCell(
      topText: PriceBoardPalette.formatPrice(level!.price),
      bottomText: PriceBoardPalette.formatVolume(level!.quantity),
      textColor: color,
      flashColor: color,
      baseBg: PriceBoardPalette.background,
      width: width,
      height: height,
    );
  }
}

// Ô 2 dòng (Giá trên / Khối lượng dưới) có hiệu ứng lóe sáng nền trong 420ms
// MỖI KHI giá trị chữ bên trong thay đổi (tạo cảm giác bảng điện tử chạy chạy).
class _FlashingTwoLineCell extends StatefulWidget {
  const _FlashingTwoLineCell({
    required this.topText,
    required this.bottomText,
    required this.textColor,
    required this.flashColor,
    required this.baseBg,
    required this.width,
    required this.height,
    this.boldTop = false,
  });

  final String topText;
  final String bottomText;
  final Color textColor;
  final Color flashColor;
  final Color baseBg;
  final double width;
  final double height;
  final bool boldTop;

  @override
  State<_FlashingTwoLineCell> createState() => _FlashingTwoLineCellState();
}

class _FlashingTwoLineCellState extends State<_FlashingTwoLineCell>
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
  void didUpdateWidget(covariant _FlashingTwoLineCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Chỉ kích hoạt hiệu ứng nháy nền ở đúng ô vừa có số mới từ WebSocket.
    if (oldWidget.topText != widget.topText ||
        oldWidget.bottomText != widget.bottomText) {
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
        // Độ sáng giảm dần từ 38% về 0% theo tiến trình animation.
        final flashOpacity =
            _controller.isAnimating ? (1 - _controller.value) * 0.38 : 0.0;
        final bg = Color.alphaBlend(
          widget.flashColor.withValues(alpha: flashOpacity),
          widget.baseBg,
        );

        return Container(
          width: widget.width,
          height: widget.height,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            border: const Border(
              bottom: BorderSide(color: PriceBoardPalette.gridBorder, width: 0.7),
              right: BorderSide(color: PriceBoardPalette.gridBorder, width: 0.7),
            ),
          ),
          child: child,
        );
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            widget.topText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: widget.textColor,
              fontSize: 12,
              fontWeight: widget.boldTop ? FontWeight.w700 : FontWeight.w500,
              height: 1.15,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.bottomText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: widget.textColor.withValues(alpha: 0.85),
              fontSize: 11,
              fontWeight: FontWeight.w400,
              height: 1.15,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
