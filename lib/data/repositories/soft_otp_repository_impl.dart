import 'package:injectable/injectable.dart';

import 'package:soccer/data/data_source/services/app_data_source.dart';
import 'package:soccer/data/data_source/services/soft_otp_secret_storage.dart';
import 'package:soccer/data/repositories/base_repository.dart';
import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/domain/repositories/soft_otp_repository.dart';
import 'package:soccer/utilities/utils/app_exception.dart';
import 'package:soccer/utilities/utils/soft_otp_generator.dart';

@LazySingleton(as: SoftOtpRepository)
class SoftOtpRepositoryImpl extends BaseRepository
    implements SoftOtpRepository {
  const SoftOtpRepositoryImpl(this._dataSource, this._secretStorage);

  final SoftOtpDataSource _dataSource;
  final SoftOtpSecretStorage _secretStorage;

  @override
  Future<bool> hasActiveSecret() async {
    return _secretStorage.readSecret().then((value) => value != null);
  }

  @override
  Future<SoftOtpActivation> activateDevice() {
    return executeDataSourceRequest(() async {
      final deviceId = await _secretStorage.getOrCreateDeviceId();
      final activation = await _dataSource.activate(
        SoftOtpActivateRequest(deviceId: deviceId, deviceName: 'Flutter app'),
      );

      await _secretStorage.saveSecret(
        deviceId: activation.deviceId,
        secret: activation.secret,
        digits: activation.digits,
        periodSeconds: activation.periodSeconds,
      );

      return activation;
    });
  }

  @override
  Future<SoftOtpCode> generateTransactionOtp({
    required String purpose,
    required String transactionId,
  }) {
    return executeDataSourceRequest(() async {
      var secretData = await _secretStorage.readSecret();
      if (secretData == null) {
        await activateDevice();
        secretData = await _secretStorage.readSecret();
      }

      if (secretData == null) {
        throw const AppException('Không thể kích hoạt Soft OTP.');
      }

      final normalizedPurpose = purpose.trim().toUpperCase();
      final otp = SoftOtpGenerator.generate(
        secret: secretData.secret,
        purpose: normalizedPurpose,
        transactionId: transactionId,
        digits: secretData.digits,
        periodSeconds: secretData.periodSeconds,
      );

      return SoftOtpCode(
        deviceId: secretData.deviceId,
        otp: otp,
        purpose: normalizedPurpose,
        transactionId: transactionId,
      );
    });
  }

  @override
  Future<SoftOtpVerification> verifyOtp(SoftOtpVerifyRequest request) {
    return executeDataSourceRequest(() => _dataSource.verifyOtp(request));
  }
}
