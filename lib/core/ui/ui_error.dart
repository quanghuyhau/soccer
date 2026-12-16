import 'package:flutter/widgets.dart';

import '../common/app_error.dart';

/// UI-layer error type stored in Cubit state instead of pre-translated strings,
/// so changing app locale always renders the updated message.
sealed class UiError {
  const UiError();
}

final class UiNoConnectionError extends UiError {
  const UiNoConnectionError();
}

final class UiTimeoutError extends UiError {
  const UiTimeoutError();
}

final class UiSessionExpiredError extends UiError {
  const UiSessionExpiredError();
}

final class UiServerError extends UiError {
  const UiServerError({this.code});
  final String? code;
}

final class UiUnknownError extends UiError {
  const UiUnknownError();
}

extension AppErrorUiMapping on AppError {
  UiError toUiError() => switch (this) {
        NetworkError() || SecureConnectionError() => const UiNoConnectionError(),
        TimeoutError() => const UiTimeoutError(),
        UnauthorizedError() => const UiSessionExpiredError(),
        HttpError(:final code) => UiServerError(code: code),
        StorageError() || CorruptedError() || UnknownError() =>
          const UiUnknownError(),
      };
}

extension UiErrorLocalization on UiError {
  /// Resolves a localized display message at render time.
  /// Replace with generated l10n (`AppLocalizations.of(context)`) when added.
  String toMessage(BuildContext context) => switch (this) {
        UiNoConnectionError() =>
          'Không có kết nối mạng. Vui lòng kiểm tra lại.',
        UiTimeoutError() => 'Kết nối quá thời gian chờ. Vui lòng thử lại.',
        UiSessionExpiredError() =>
          'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        UiServerError(:final code) => code != null
            ? 'Hệ thống đang gặp sự cố (Mã: $code).'
            : 'Hệ thống đang gặp sự cố. Vui lòng thử lại sau.',
        UiUnknownError() => 'Đã có lỗi xảy ra. Vui lòng thử lại.',
      };
}
