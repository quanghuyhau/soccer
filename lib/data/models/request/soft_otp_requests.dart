class SoftOtpActivateRequest {
  const SoftOtpActivateRequest({
    required this.deviceId,
    required this.deviceName,
  });

  final String deviceId;
  final String deviceName;

  Map<String, dynamic> toJson() {
    return {'deviceId': deviceId, 'deviceName': deviceName};
  }
}

class SoftOtpVerifyRequest {
  const SoftOtpVerifyRequest({
    required this.deviceId,
    required this.transactionId,
    required this.otp,
    required this.purpose,
  });

  final String deviceId;
  final String transactionId;
  final String otp;
  final String purpose;

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'transactionId': transactionId,
      'otp': otp,
      'purpose': purpose,
    };
  }
}
