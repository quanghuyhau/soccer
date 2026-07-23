import 'package:soccer/domain/entities/app_models.dart';

abstract interface class SoftOtpRepository {
  Future<bool> hasActiveSecret();
  Future<SoftOtpActivation> activateDevice();
  Future<SoftOtpCode> generateTransactionOtp({
    required String purpose,
    required String transactionId,
  });
  Future<SoftOtpVerification> verifyOtp(SoftOtpVerifyRequest request);
}
