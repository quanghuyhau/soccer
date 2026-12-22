# Kế hoạch & Kiến trúc tích hợp WebSocket (`soccer`)

Tài liệu mô tả kiến trúc, luồng hoạt động chi tiết và các cơ chế thực chiến (mất kết nối, kết thúc phiên, chống giật lag) của tầng **Core WebSocket** và màn hình **Bảng giá điện tử Realtime (Binance Combined Stream `wss://`)** trong dự án `soccer` (Flutter + Clean Architecture + Cubit + `injectable`).

---

## 1. Kiến trúc tổng thể

```text
┌────────────────────────────────────────────────────────────────────────────┐
│ Presentation  LiveTickerPage (WidgetsBindingObserver + BlocBuilder)        │
│                 ▲ State (gom 250ms/lần)  │ selectBoard / toggleConnection  │
│               LiveTickerCubit (BaseCubit<State, Effect>, @injectable)      │
├──────────────────────────────────────────┼─────────────────────────────────┤
│ Domain        LiveTickerRepository (implements DataResetter)               │
│               TickerEntity, OrderBookLevel, PriceDirection, RealtimeEvent  │
├──────────────────────────────────────────┼─────────────────────────────────┤
│ Data          LiveTickerRepositoryImpl ──► BinanceTickerRemoteDataSource   │
│               (gộp miniTicker + depth5)     │ SUBSCRIBE / UNSUBSCRIBE      │
├─────────────────────────────────────────────┼──────────────────────────────┤
│ Core          RealtimeClient (implements DataResetter) ◄───────────────────┘
│               SocketRealtimeClient (dart:io WebSocket, wss:// only,        │
│                                     Ping/Pong 20s, Exponential Backoff)    │
└────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Cấu trúc file đã triển khai

```text
lib/
├── core/realtime/
│   ├── realtime_connection_state.dart          # Enum: disconnected, connecting, connected, reconnecting
│   └── realtime_client.dart                    # Interface RealtimeClient + SocketRealtimeClient (wss://, ping/pong, backoff, DataResetter)
├── features/live_ticker/
│   ├── domain/
│   │   ├── entities/ticker_entity.dart         # TickerEntity, OrderBookLevel (Mua/Bán 1-3), PriceDirection, RealtimeEventLog
│   │   └── repositories/live_ticker_repository.dart
│   ├── data/
│   │   ├── models/binance_mini_ticker_model.dart # Parse @miniTicker và @depth5@1000ms
│   │   ├── datasources/binance_ticker_remote_datasource.dart
│   │   └── repositories/live_ticker_repository_impl.dart
│   └── presentation/
│       ├── cubit/live_ticker_state.dart        # MarketBoardTab (Top 15 / Layer 1 / DeFi / Meme), TickerSortOrder
│       ├── cubit/live_ticker_cubit.dart        # Batching 250ms, vòng đời app, đổi tab không đóng socket
│       ├── widgets/price_board_theme.dart      # Bảng màu dark mode chứng khoán & format số/khối lượng
│       ├── widgets/market_index_cards.dart     # Hàng thẻ Index tổng quan lướt ngang (▲ ■ ▼)
│       ├── widgets/price_board_table.dart      # Cột Mã cố định + Header cuộn ngang đồng bộ + Flash cell + RepaintBoundary
│       └── pages/live_ticker_page.dart
└── (tích hợp tại core/di/injection.dart, app/router/app_routes.dart, app/router/app_router.dart, match_list_page.dart)

test/
├── core/realtime/socket_realtime_client_test.dart
└── features/live_ticker/live_ticker_cubit_test.dart
```

---

## 3. Luồng chạy WebSocket End-to-End

1. **Mở màn hình (`LiveTickerPage`):**
   - `BlocProvider` tạo `sl<LiveTickerCubit>()..start()`.
   - `LiveTickerCubit` gọi `LiveTickerRepository.connect(MarketBoardTab.top15.symbols)`.
2. **Handshake (`SocketRealtimeClient`):**
   - Kiểm tra URL bắt buộc là `wss://` (`wss://stream.binance.com:9443/stream`).
   - Emit `connecting` → mở `WebSocket.connect` kèm `pingInterval: 20s` → thành công thì emit `connected`.
3. **Đăng ký 2 kênh song song (`SUBSCRIBE`):**
   - `BinanceTickerRemoteDataSourceImpl` nghe thấy `connected` và tự động gửi JSON đăng ký cả giá khớp lẫn sổ lệnh:
     ```json
     {
       "method": "SUBSCRIBE",
       "params": [
         "btcusdt@miniTicker",
         "btcusdt@depth5@1000ms"
       ],
       "id": 1
     }
     ```
   - Đổi tab (`Bảng Top 15` → `Bảng DeFi`): giữ nguyên socket đang mở, chỉ tính phần chênh lệch để gửi `UNSUBSCRIBE` mã cũ và `SUBSCRIBE` mã mới.
4. **Gộp dữ liệu 2 kênh (`LiveTickerRepositoryImpl`):**
   - Lưu cache `_snapshots[symbol]` trong RAM để ghép gói `@miniTicker` (giá khớp, `+/-`, `%`, KL) với gói `@depth5@1000ms` (Mua 1-3 / Bán 1-3) vào cùng 1 `TickerEntity`.

---

## 4. Ba cơ chế thực chiến ở đầu App

### 4.1 Cơ chế mất kết nối (Disconnect & Auto-Reconnect)
- **Phát hiện đứt kết nối ngầm (Half-open TCP):** `SocketRealtimeClient` bật `pingInterval: Duration(seconds: 20)`. Nếu mạng rớt đột ngột mà OS chưa kịp đóng TCP, gói Ping không nhận được Pong sẽ kích hoạt lỗi để app biết đường dây đã chết.
- **Tự nối lại theo cấp số nhân (Exponential Backoff):** Khi `onError` hoặc `onDone` xảy ra (và cờ `_manualDisconnect == false`), trạng thái chuyển sang `reconnecting`, chờ theo chuỗi `1s → 2s → 4s → 8s → 16s → tối đa 30s` rồi mở lại socket. Tránh spam server khi mạng yếu.
- **Tự động đăng ký lại (`Auto Re-subscribe`):** Khi nối lại thành công (`connected`), `BinanceTickerRemoteDataSourceImpl` tự đọc lại `_activeSymbols` và gửi lại `SUBSCRIBE` để bảng giá chạy tiếp liền mạch.

### 4.2 Cơ chế kết thúc phiên (Cleanup, App Lifecycle & Logout)
- **Thoát màn hình (`pop`):** `LiveTickerCubit` đăng ký `@injectable` (factory). Khi rời màn, `BlocProvider` gọi `close()`:
  - Hủy `_flushTimer` (timer gom gói 250ms).
  - Hủy toàn bộ 3 `StreamSubscription` (`_stateSub`, `_tickerSub`, `_logSub`).
  - Gọi `_repository.disconnect()` → bật cờ `_manualDisconnect = true` (ngăn auto-reconnect) và đóng socket sạch sẽ, chống memory leak.
- **Ẩn app xuống nền / Mở lại (`WidgetsBindingObserver`):**
  - `AppLifecycleState.paused`: gọi `onAppPaused()` xóa bộ đệm và chủ động `disconnect()` để tiết kiệm pin, tránh bị iOS/Android kill socket ngầm.
  - `AppLifecycleState.resumed`: gọi `onAppResumed()` tự động `start()` nối lại nếu trước đó đang kết nối.
- **Kết thúc phiên đăng nhập (Logout / 401):**
  - Cả `RealtimeClient` và `LiveTickerRepository` đều cài `DataResetter` và được đăng ký vào `AppDataResetCoordinator` trong `lib/core/di/injection.dart`.
  - Khi app gọi `sl<AppDataResetCoordinator>().resetAll()` lúc đăng xuất / hết phiên, toàn bộ `_snapshots` trong RAM bị xóa sạch và socket bị ngắt ngay lập tức.

### 4.3 Cơ chế chống giật lag (Anti-Jank & UI Performance)
- **Gom gói theo nhịp 250ms (Batching / Throttling) trong `LiveTickerCubit`:**
  - Khi WebSocket bắn về 30–500 gói tin/giây, `_onTickerUpdate` **không** gọi `safeEmit()` ngay mà chỉ ghi đè bản mới nhất vào `Map _pendingTickers` trong RAM.
  - `Timer.periodic(Duration(milliseconds: 250))` gọi `_flushPendingTickers()` xả toàn bộ thay đổi ra UI **1 lần duy nhất** mỗi 250ms (tối đa 4 lần rebuild/giây) → mắt vẫn thấy bảng nhảy mượt mà CPU giảm mạnh, cuộn không tụt FPS.
- **Cô lập vùng vẽ lại (`RepaintBoundary`):**
  - Mỗi dòng `_PriceDataRow` trong `PriceBoardTable` được bọc trong `RepaintBoundary` để khi 1 dòng lóe sáng sẽ không ép Flutter repaint các dòng xung quanh.
- **Hiệu ứng nháy cục bộ từng ô (`_FlashingTwoLineCell`):**
  - Trong `didUpdateWidget`, chỉ ô nào có `topText` hoặc `bottomText` thực sự thay đổi mới chạy `AnimationController` (420ms) làm lóe nền xanh/đỏ/vàng rồi mờ dần.

---

## 5. Lệnh gen DI & kiểm chứng

```bash
dart run build_runner build
flutter analyze
flutter test
```
