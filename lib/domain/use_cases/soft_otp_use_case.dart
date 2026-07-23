import 'package:injectable/injectable.dart';

import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/domain/repositories/soft_otp_repository.dart';

@lazySingleton
class SoftOtpUseCase {
  const SoftOtpUseCase(this._repository);

  final SoftOtpRepository _repository;

  Future<bool> hasActiveSecret() {
    return _repository.hasActiveSecret();
  }

  Future<SoftOtpActivation> activateDevice() {
    return _repository.activateDevice();
  }

  Future<SoftOtpCode> generateTransactionOtp({
    required String purpose,
    required String transactionId,
  }) {
    return _repository.generateTransactionOtp(
      purpose: purpose,
      transactionId: transactionId,
    );
  }

  Future<SoftOtpVerification> verifyOtp({
    required String deviceId,
    required String transactionId,
    required String otp,
    required String purpose,
  }) {
    return _repository.verifyOtp(
      SoftOtpVerifyRequest(
        deviceId: deviceId,
        transactionId: transactionId,
        otp: otp,
        purpose: purpose,
      ),
    );
  }
}
