import 'package:soccer/domain/entities/soft_otp.dart';
import 'package:soccer/data/models/response/json_value.dart';

class SoftOtpActivationResponse extends SoftOtpActivation {
  const SoftOtpActivationResponse({
    required super.deviceId,
    required super.secret,
    required super.algorithm,
    required super.digits,
    required super.periodSeconds,
  });

  factory SoftOtpActivationResponse.fromJson(Map<String, dynamic> json) {
    return SoftOtpActivationResponse(
      deviceId: jsonString(json['deviceId']),
      secret: jsonString(json['secret']),
      algorithm: jsonString(json['algorithm']),
      digits: _jsonInt(json['digits']),
      periodSeconds: _jsonInt(json['periodSeconds']),
    );
  }
}

class SoftOtpVerificationResponse extends SoftOtpVerification {
  const SoftOtpVerificationResponse({
    required super.verified,
    required super.purpose,
    required super.verifiedAt,
  });

  factory SoftOtpVerificationResponse.fromJson(Map<String, dynamic> json) {
    return SoftOtpVerificationResponse(
      verified: json['verified'] == true,
      purpose: jsonString(json['purpose']),
      verifiedAt:
          DateTime.tryParse(jsonString(json['verifiedAt'])) ?? DateTime.now(),
    );
  }
}

int _jsonInt(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value) ?? 0;
  }

  return 0;
}
