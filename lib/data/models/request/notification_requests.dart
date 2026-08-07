import 'package:soccer/data/models/request/base_request.dart';

class InitAppRequest extends BaseRequest {
  InitAppRequest({
    super.deviceId,
    super.requestId,
    required this.deviceName,
    required this.firebaseToken,
    required this.version,
    required this.channelApp,
    required this.model,
    required this.platform,
    // required this.publicKey,
  });

  final String deviceName;
  final String firebaseToken;
  final String version;
  final String channelApp;
  final String model;
  final String platform;
  // final String publicKey;

  Map<String, dynamic> toJson() {
    return {
      ...toBaseJson(),
      'deviceId': deviceId,
      'requestId': requestId,
      'deviceName': deviceName,
      'model': model,
      'firebaseToken': firebaseToken,
      // 'publicKey': publicKey,
      'channelApp': channelApp,
      'version': version,
      'platform': platform,
    };
  }
}
