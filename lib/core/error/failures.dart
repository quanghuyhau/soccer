/// Domain-level failures exposed to UseCases and Presentation layer.
sealed class Failure {
  const Failure(this.message, {this.statusCode});

  final String message;
  final int? statusCode;
}

final class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.statusCode});
}

final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Không có kết nối mạng. Vui lòng kiểm tra lại.',
  ]);
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'Phiên đăng nhập đã hết hạn.',
  ]) : super(statusCode: 401);
}

final class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Lỗi đọc/ghi dữ liệu cục bộ.']);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Đã có lỗi xảy ra.']);
}
