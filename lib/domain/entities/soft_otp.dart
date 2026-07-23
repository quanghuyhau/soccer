class SoftOtpActivation {
  const SoftOtpActivation({
    required this.deviceId,
    required this.secret,
    required this.algorithm,
    required this.digits,
    required this.periodSeconds,
  });

  final String deviceId;
  final String secret;
  final String algorithm;
  final int digits;
  final int periodSeconds;
}

class SoftOtpCode {
  const SoftOtpCode({
    required this.deviceId,
    required this.otp,
    required this.purpose,
    required this.transactionId,
  });

  final String deviceId;
  final String otp;
  final String purpose;
  final String transactionId;
}

class SoftOtpVerification {
  const SoftOtpVerification({
    required this.verified,
    required this.purpose,
    required this.verifiedAt,
  });

  final bool verified;
  final String purpose;
  final DateTime verifiedAt;
}
