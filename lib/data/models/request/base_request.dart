import 'package:soccer/utilities/utils/app_utils.dart';

class BaseRequest {
  BaseRequest({String? deviceId, String? requestId})
    : deviceId = deviceId ?? Utils.deviceId,
      requestId = requestId ?? Utils.generateRequestId();

  final String deviceId;
  final String requestId;

  Map<String, dynamic> toBaseJson() {
    return {'deviceId': deviceId, 'requestId': requestId};
  }
}
