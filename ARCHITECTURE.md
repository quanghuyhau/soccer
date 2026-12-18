# Kiến trúc ứng dụng Soccer (Manchester United) — Flutter + Cubit

Tài liệu tổng hợp cấu trúc mã nguồn, nguyên tắc thiết kế, luồng chạy thực tế và hướng dẫn mở rộng của project `soccer` (Flutter, Dart 3, Clean Architecture + Cubit + `injectable`).

---

## 1. Tổng quan & Công nghệ

App tuân theo **Clean Architecture (3 tầng: Presentation – Domain – Data)** kết hợp **Feature-first**, tầng Presentation dùng **Cubit + One-shot Effect** (lấy cảm hứng từ MVI).

```text
┌────────────────────────────────────────────────────────────────────────────┐
│ Presentation   Widget (BlocBuilder / EffectListener)                       │
│                  ▲ State / Effect      │ gọi method                        │
│                BaseCubit<State, Effect> (safeEmit, sendEffect)             │
├────────────────────────────────────────┼───────────────────────────────────┤
│ Domain         UseCase ── gọi ──► Repository (abstract interface)          │
│                (Thuần Dart: không import Flutter UI, Dio, JSON)            │
├────────────────────────────────────────────────────────────────────────────┤
│ Data           RepositoryImpl ──► RemoteDataSource ──► ApiClient (Dio)     │
│                               ──► SecurePreferenceStore (SecureStorage)    │
└────────────────────────────────────────────────────────────────────────────┘
```

| Mảng | Công nghệ / Giải pháp |
|---|---|
| State Management | `flutter_bloc` (`BaseCubit<State, Effect>` + `EffectListener` + `BasePage`) |
| Điều hướng (Router) | `go_router` (`AppRoutes` + `AppRouter` + `AppNavigator` + `rootNavigatorKey`) |
| Dependency Injection | `get_it` + `injectable` + `build_runner` (compile-time code gen) |
| Networking | `dio` bọc trong `ApiClient` + `ApiEndpoints` (relative path, single-flight 401, Retry → Signing) |
| Bảo mật lưu trữ | `flutter_secure_storage` bọc qua `SecurePreferenceStore` + `SecureKey<T>` |
| Logging & HTTP Debug | `AppLog` (lazy lambda) + `ConsoleLogSink` (`logger: ^2.8.0`) + `TrafficMasking` + `CurlBuilder` |
| Error Handling | Dart 3 `sealed class`: `AppResult<T>`, `AppError`, `UiError` |
| Design System | `ThemeExtension<AppColors>` (Light/Dark), `AppSpacing`, `AppRadius`, `AppTouch` |
| API thực tế | `football-data.org` v4 (lịch & kết quả MU) + FPL Official API (thống kê cầu thủ MU) |

### Nguyên tắc xuyên suốt
1. **Một cửa cho mọi tác vụ quan trọng:** Gọi HTTP chỉ qua `ApiClient`; lưu dữ liệu nhạy cảm chỉ qua `SecurePreferenceStore`; ghi log chỉ qua `AppLog`.
2. **Lỗi là giá trị, không dùng `try/catch` rải rác:** `ApiClient` và `SecurePreferenceStore` chặn mọi ngoại lệ tại biên và trả `AppResult<T>` (`Success` / `Failure(AppError)`).
3. **Không lộ dữ liệu nhạy cảm ra log:** `TrafficMasking` tự che `Authorization`, `X-Auth-Token`, `Cookie`, `password`, `token`, `pin`, `otp`... trước khi sinh cURL/log; bản production cài `AppLog.install([])` nên không chạy lambda log nào.
4. **Không xóa dữ liệu vì lỗi tạm:** Phân biệt rõ `StorageError` (lỗi tạm, giữ nguyên dữ liệu) với `CorruptedError` (không giải mã được mới được xóa/tạo lại).

---

## 2. Cấu trúc thư mục (`lib/` & `test/`)

```text
lib/
├── main.dart                                   # Entry point: DI, validate AppConfig, cài AppLog
├── app/
│   ├── app.dart                                # SoccerApp (MaterialApp.router + AppTheme + GlobalErrorBus listener)
│   ├── router/
│   │   ├── app_routes.dart                     # Khai báo tập trung tên & path mọi route
│   │   └── app_router.dart                     # GoRouter + rootNavigatorKey + AppNavigator helper
│   └── config/
│       ├── app_environment.dart                # Enum sit | uat | pilot | production
│       └── app_config.dart                     # Đọc --dart-define & validate https/wss ngay khi mở app
├── core/
│   ├── common/
│   │   ├── app_error.dart                      # Sealed AppError (Network, Timeout, Http, Unauthorized, Storage, Corrupted, Unknown)
│   │   ├── app_result.dart                     # Sealed AppResult<T> (Success, Failure, map, flatMap, fold)
│   │   └── global_error_bus.dart               # Bắt tập trung lỗi toàn cục (401, 503 bảo trì, 426 force update)
│   ├── logging/
│   │   ├── app_log.dart                        # AppLog + Logger (lazy lambda)
│   │   └── log_sink.dart                       # LogSink interface + ConsoleLogSink (package:logger ^2.8.0)
│   ├── domain/
│   │   └── data_resetter.dart                  # DataResetter + AppDataResetCoordinator (logout xóa sạch mọi kho)
│   ├── security/
│   │   ├── secure_key.dart                     # Khóa có kiểu (string, int, bool, double) kèm typeTag
│   │   └── secure_preference_store.dart        # Interface + FlutterSecurePreferenceStore (cài DataResetter)
│   ├── network/
│   │   ├── api_endpoints.dart                  # Tập trung toàn bộ relative path endpoint của app
│   │   ├── api_client.dart                     # Cửa duy nhất gọi HTTP: relative path, 401 single-flight, map AppError
│   │   ├── bearer_token_source.dart            # BearerToken (ẩn khi toString) + SingleFlightTokenRefresher
│   │   ├── request_signer.dart                 # Interface RequestSigner + RequestSigning (none/full/fields)
│   │   ├── interceptors/
│   │   │   ├── auth_interceptor.dart           # Vòng 1: gắn Bearer token + single-flight 401 refresh (retry 1 lần)
│   │   │   ├── retry_interceptor.dart          # Vòng 2: retry 429 & 5xx/mạng (GET/PUT/DELETE hoặc có Idempotency-Key)
│   │   │   ├── signing_interceptor.dart        # Vòng 3: ký timestamp + nonce mới ở mỗi lần gửi thật
│   │   │   └── logging_interceptor.dart        # Vòng 4: đo thời gian, mask dữ liệu, dựng cURL & đẩy HttpTrafficRecorder
│   │   └── recorder/
│   │       ├── traffic_masking.dart            # Che header/URL/JSON nhạy cảm trước khi cắt độ dài
│   │       ├── curl_builder.dart               # Sinh cURL 1 dòng chuẩn Postman
│   │       └── http_traffic_recorder.dart      # DebugLogTrafficRecorder: cURL (log.w vàng), Request & Response (log.i xanh)
│   ├── di/
│   │   ├── injection.dart                      # @InjectableInit + RegisterModule (AppConfig, Dio, ApiClient, fplApiClient...)
│   │   └── injection.config.dart               # File gen tự động bởi build_runner (không sửa tay)
│   ├── usecase/
│   │   └── usecase.dart                        # Base UseCase<T, Params> & NoParamsUseCase<T> (hàm execute)
│   ├── designsystem/
│   │   ├── app_theme.dart                      # AppColors (ThemeExtension Light/Dark) + AppTheme
│   │   └── app_dimens.dart                     # AppSpacing, AppRadius, AppTouch (48dp)
│   └── ui/
│       ├── base_cubit.dart                     # BaseCubit<State, Effect>: safeEmit + sendEffect
│       ├── base_page.dart                      # BasePage gom BlocProvider + EffectListener
│       ├── effect_listener.dart                # Widget thu one-shot Effect ở màn hình
│       ├── ui_error.dart                       # Sealed UiError + AppError.toUiError() + UiError.toMessage(context)
│       └── widgets/
│           ├── empty_view.dart                 # Màn hình rỗng dùng chung
│           ├── error_view.dart                 # Màn hình lỗi chung có nút Thử lại
│           └── loading_view.dart               # Vòng xoay loading dùng chung
└── features/
    ├── match_schedule/                         # Tab Lịch thi đấu & Kết quả MU (football-data.org v4)
    │   ├── domain/ (entities, repositories, usecases)
    │   ├── data/   (models, datasources, repositories)
    │   └── presentation/ (cubit, pages, widgets)
    └── player_stats/                           # Tab Thống kê cầu thủ MU (FPL Official API)
        ├── domain/ (entities, repositories, usecases)
        ├── data/   (models, datasources, repositories)
        └── presentation/ (cubit, widgets)

test/
├── core/network/
│   ├── traffic_masking_test.dart               # Test che header/URL/JSON & tạo cURL an toàn
│   └── api_client_test.dart                    # Test chặn non-relative path & single-flight 401
└── features/
    ├── match_schedule/match_list_cubit_test.dart
    └── player_stats/player_stats_cubit_test.dart
```

---

## 3. Luật phụ thuộc giữa các tầng

| Tầng | Được phép phụ thuộc | Không được phụ thuộc |
|---|---|---|
| **Domain** (`features/*/domain`) | `core/common`, `core/usecase`, `injectable` (annotation thuần Dart) | `flutter/material`, `dio`, `DataSource`, `Model`, `Cubit` |
| **Data** (`features/*/data`) | `Domain` của feature, `core/network`, `core/security`, `core/common` | `Presentation`, `Cubit`, Widget UI |
| **Presentation** (`features/*/presentation`) | `Domain` (`Entity`, `UseCase`), `core/ui`, `core/designsystem`, `core/logging` | `Data` (`Model`, `DataSource`, `RepositoryImpl`), `Dio` |
| **App** (`lib/app`, `main.dart`) | Ráp mọi tầng lại, nơi duy nhất đọc `--dart-define` | Nghiệp vụ chi tiết của từng màn |

---

## 4. Luồng chạy cụ thể (Ví dụ: Tab "Thống kê cầu thủ MU")

### 4.1 Luồng khởi tạo khi mở app (`main.dart`)
1. `configureDependencies()` gọi `sl.init()` từ `injection.config.dart`:
   * `@lazySingleton`: chỉ tạo **1 instance** ở lần đầu tiên được dùng (`AppConfig`, `Dio`, `ApiClient`, `fplApiClient`, `DataSource`, `Repository`, `UseCase`).
   * `@injectable` (`factory`): tạo **instance mới mỗi lần gọi** (`MatchListCubit`, `PlayerStatsCubit`) để gắn đúng vòng đời màn hình, `BlocProvider` tự `close()` khi thoát màn.
2. `sl<AppConfig>()` được gọi ngay để kiểm tra URL hợp lệ (`https://`, `wss://`) — sai cấu hình sẽ báo lỗi ngay lúc khởi động.
3. `AppLog.install(...)`: gắn `ConsoleLogSink` (`logger: ^2.8.0`) khi `debugToolsEnabled == true`; bản `production` luôn truyền `[]` (tắt toàn bộ log).

### 4.2 Luồng tải dữ liệu End-to-End (`player_stats`)

```text
MatchListPage mở lên
  └─► BlocProvider tạo sl<PlayerStatsCubit>()..loadStats()
        └─► PlayerStatsCubit.loadStats()
              1. safeEmit(PlayerStatsLoading())  ──► UI hiện loading
              2. await GetManUtdPlayerStatsUseCase.execute()
                    └─► PlayerStatsRepository (interface ở Domain)
                          └─► PlayerStatsRepositoryImpl (Data)
                                └─► PlayerStatsRemoteDataSourceImpl
                                      └─► ApiClient (@Named('fplApiClient'))
                                            GET 'bootstrap-static/'
                                            ├─ Kiểm tra relative path
                                            ├─ RetryInterceptor (vòng ngoài)
                                            ├─ SigningInterceptor (vòng trong, nếu có)
                                            └─ TrafficMasking ─► CurlBuilder ─► DebugLogTrafficRecorder
                                                  ├─ log.w (vàng): cURL 1 dòng copy sang Postman
                                                  └─ log.i (xanh): Request & Response pretty JSON
              3. Kết quả trả ngược lên:
                 • Thành công: DataSource lọc team MUN ─► List<PlayerStatModel>
                               RepositoryImpl gọi result.map(m => m.toEntity())
                               Cubit lưu _rawPlayers, sort theo bàn thắng ─► safeEmit(PlayerStatsLoaded)
                 • Thất bại:   ApiClient trả Failure(AppError)
                               RepositoryImpl giữ nguyên Failure đi qua result.map()
                               Cubit gọi error.toUiError() ─► safeEmit(PlayerStatsError)
        └─► PlayerStatsTab (BlocBuilder + switch(state)):
              • Loading ─► CircularProgressIndicator
              • Error   ─► ErrorView(message: error.toMessage(context), onRetry: loadStats)
              • Loaded  ─► Thanh Sort Chip + ListView.builder danh sách cầu thủ MU
```

### 4.3 Luồng tương tác phụ không gọi lại API
Khi user bấm chip **🎯 Kiến tạo / 🟨 Thẻ vàng / 🟥 Thẻ đỏ**:
* UI gọi `context.read<PlayerStatsCubit>().changeSort(sort)`.
* Cubit sắp xếp lại trên `_rawPlayers` đang giữ trong RAM và `safeEmit(PlayerStatsLoaded(...))` → cập nhật UI tức thì mà không tốn thêm request mạng.

### 4.4 Luồng xử lý mã lỗi 3 điểm
1. **Bóc mã lỗi (`ApiClient._extractBusinessCode`):** Đọc `code` / `error_code` từ JSON lỗi vào `HttpError(statusCode, code, retryAfterSeconds)`.
2. **Dịch mã lỗi nghiệp vụ riêng (`RepositoryImpl`):** Dùng `error.businessCode` để map mã lỗi đặc thù của feature (vd `AUTH_WRONG_OTP`) sang kiểu kết quả riêng của Domain.
3. **Hiển thị theo ngôn ngữ (`Cubit` + `UiError`):** Cubit chỉ lưu `UiError` trong State; Widget gọi `error.toMessage(context)` lúc vẽ UI để đổi ngôn ngữ không bị giữ chuỗi cũ.
*(Nếu có lỗi toàn cục như Bảo trì `503` / Force Update `426` / Force Logout `401`, bắn event từ `ApiClient` qua `GlobalErrorEventBus` về nghe ở 1 điểm duy nhất tại `SoccerApp`.)*

---

## 5. Cách thêm một tính năng mới vào base

1. **Tạo tầng Domain** (`lib/features/<ten>/domain/`):
   * `entities/<ten>_entity.dart`
   * `repositories/<ten>_repository.dart` (`abstract interface class`)
   * `usecases/<hanh_dong>_usecase.dart` (gắn `@lazySingleton`)
2. **Tạo tầng Data** (`lib/features/<ten>/data/`):
   * `models/<ten>_model.dart` (có `fromJson` và `toEntity()`)
   * `datasources/<ten>_remote_datasource.dart` (gắn `@LazySingleton(as: ...)`, gọi `ApiClient` bằng **relative path**)
   * `repositories/<ten>_repository_impl.dart` (gắn `@LazySingleton(as: ...)`)
3. **Cập nhật DI tự động:**
   ```bash
   dart run build_runner build
   ```
4. **Tạo tầng Presentation** (`lib/features/<ten>/presentation/`):
   * `cubit/<ten>_state.dart` (`sealed class` cho State và Effect)
   * `cubit/<ten>_cubit.dart` (gắn `@injectable`, kế thừa `BaseCubit<State, Effect>`)
   * `pages/` & `widgets/` (`BlocProvider`, `EffectListener`, `BlocBuilder` xử lý đủ 4 trạng thái Loading / Error / Empty / Loaded)
5. **Viết Unit Test & Kiểm chứng:**
   ```bash
   flutter analyze && flutter test
   ```

---

## 6. Lệnh chạy & kiểm chứng nhanh

```bash
# Chạy app kèm token football-data.org (khuyên dùng qua --dart-define)
flutter run --dart-define=FOOTBALL_DATA_TOKEN=your_token_here

# Build production (tự động tắt toàn bộ AppLog và DebugLogTrafficRecorder)
flutter build apk --release --dart-define=APP_ENV=production --dart-define=FOOTBALL_DATA_TOKEN=your_token_here

# Gen lại DI sau khi thêm @injectable / @lazySingleton
dart run build_runner build

# Kiểm tra lint và unit test
flutter analyze
flutter test
```

---

## 7. Gợi ý điểm nhấn khi trả lời phỏng vấn Middle Flutter từ base này

* **Tại sao Cubit dùng `@injectable` (factory) còn Repository dùng `@lazySingleton`?**
  Vì Cubit gắn với vòng đời màn hình (`BlocProvider` tự `close()` khi pop). Dùng singleton sẽ dính state cũ hoặc crash `Cannot emit after close`.
* **Tại sao `RetryInterceptor` phải đứng trước `SigningInterceptor`?**
  Interceptor cài trước là vòng ngoài, cài sau là vòng trong → mỗi lần retry sẽ chạy lại `SigningInterceptor` để tạo `timestamp` và `nonce` mới (không bị server từ chối vì replay nonce).
* **Xử lý nhiều request cùng bị `401` thế nào?**
  Dùng `SingleFlightTokenRefresher` với `Completer<BearerToken?>` làm lock: request đầu tiên gọi `refresh()`, các request 401 đồng thời chờ chung `Completer.future`, nhận token mới rồi retry tối đa 1 lần.
* **Tại sao tách `Model` và `Entity`, tách `AppError` và `UiError`?**
  `Model` chịu trách nhiệm hứng format JSON thực tế (vd tỷ số dạng String, field lồng nhau), giữ `Entity` sạch cho nghiệp vụ. `UiError` không chứa chuỗi đã dịch nên khi đổi ngôn ngữ trong app, UI render lại sẽ hiển thị đúng ngôn ngữ mới.
* **Tại sao tách `fplApiClient` (`@Named`) thay vì truyền full URL vào `ApiClient`?**
  Để giữ nguyên luật chặn URL tuyệt đối (relative path only), đảm bảo `Bearer`/`X-Auth-Token` của backend này không bao giờ bị gửi nhầm sang host khác.
