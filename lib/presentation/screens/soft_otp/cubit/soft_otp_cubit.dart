import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:soccer/domain/use_cases/app_use_case.dart';
import 'package:soccer/presentation/common/base_state.dart';
import 'package:soccer/presentation/screens/soft_otp/state/soft_otp_state.dart';

@injectable
class SoftOtpCubit extends Cubit<SoftOtpState> {
  SoftOtpCubit(this._useCase)
    : super(const SoftOtpState(purpose: 'TEST', transactionId: 'TEST')) {
    otpController = TextEditingController();
  }

  final AppUseCase _useCase;
  late final TextEditingController otpController;

  Future<void> prepareTransactionOtp({
    required String purpose,
    required String transactionId,
  }) async {
    await activateDevice(purpose: purpose, transactionId: transactionId);
    if (state.failure == null) {
      await generateTransactionOtp(
        purpose: purpose,
        transactionId: transactionId,
      );
    }
  }

  Future<void> activateDevice({
    required String purpose,
    required String transactionId,
  }) async {
    emit(
      state.copyWith(
        purpose: purpose,
        transactionId: transactionId,
        isRequesting: true,
        failure: () => null,
        verification: () => null,
      ),
    );

    try {
      final activation = await _useCase.softOtp.activateDevice();
      emit(
        state.copyWith(
          activation: () => activation,
          isRequesting: false,
          failure: () => null,
        ),
      );
    } catch (error, stackTrace) {
      emit(
        state.copyWith(
          isRequesting: false,
          failure: () => AppFailure<void>.from(error, stackTrace),
        ),
      );
    }
  }

  Future<void> generateTransactionOtp({
    required String purpose,
    required String transactionId,
  }) async {
    emit(state.copyWith(isVerifying: true, failure: () => null));

    try {
      final generatedCode = await _useCase.softOtp.generateTransactionOtp(
        purpose: purpose,
        transactionId: transactionId,
      );
      if (kDebugMode) {
        debugPrint(
          'Soft OTP generated: ${generatedCode.otp} '
          'purpose=${generatedCode.purpose} '
          'transactionId=${generatedCode.transactionId}',
        );
      }
      emit(
        state.copyWith(
          purpose: purpose,
          transactionId: transactionId,
          generatedCode: () => generatedCode,
          isVerifying: false,
          failure: () => null,
        ),
      );
    } catch (error, stackTrace) {
      emit(
        state.copyWith(
          isVerifying: false,
          failure: () => AppFailure<void>.from(error, stackTrace),
        ),
      );
    }
  }

  @override
  Future<void> close() {
    otpController.dispose();
    return super.close();
  }
}
