class InitAppRequest {
  const InitAppRequest({
    required this.deviceId,
    required this.deviceName,
    required this.firebaseToken,
    required this.platform,
    required this.appVersion,
    required this.buildNumber,
    required this.osVersion,
  });

  final String deviceId;
  final String deviceName;
  final String firebaseToken;
  final String platform;
  final String appVersion;
  final String buildNumber;
  final String osVersion;

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'deviceName': deviceName,
      'firebaseToken': firebaseToken,
      'platform': platform,
      'appVersion': appVersion,
      'buildNumber': buildNumber,
      'osVersion': osVersion,
    };
  }
}
