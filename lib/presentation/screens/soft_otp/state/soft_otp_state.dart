import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/presentation/common/base_state.dart';

class SoftOtpState extends BaseState {
  const SoftOtpState({
    required this.purpose,
    required this.transactionId,
    this.activation,
    this.generatedCode,
    this.verification,
    this.isRequesting = false,
    this.isVerifying = false,
    this.failure,
  });

  final String purpose;
  final String transactionId;
  final SoftOtpActivation? activation;
  final SoftOtpCode? generatedCode;
  final SoftOtpVerification? verification;
  final bool isRequesting;
  final bool isVerifying;
  final AppFailure<void>? failure;

  bool get isVerified => verification?.verified == true;
  bool get isActivated => activation != null;
  bool get isLoading => isRequesting || isVerifying;

  SoftOtpState copyWith({
    String? purpose,
    String? transactionId,
    SoftOtpActivation? Function()? activation,
    SoftOtpCode? Function()? generatedCode,
    SoftOtpVerification? Function()? verification,
    bool? isRequesting,
    bool? isVerifying,
    AppFailure<void>? Function()? failure,
  }) {
    return SoftOtpState(
      purpose: purpose ?? this.purpose,
      transactionId: transactionId ?? this.transactionId,
      activation: activation != null ? activation() : this.activation,
      generatedCode: generatedCode != null
          ? generatedCode()
          : this.generatedCode,
      verification: verification != null ? verification() : this.verification,
      isRequesting: isRequesting ?? this.isRequesting,
      isVerifying: isVerifying ?? this.isVerifying,
      failure: failure != null ? failure() : this.failure,
    );
  }
}
