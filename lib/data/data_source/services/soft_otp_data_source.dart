import 'package:injectable/injectable.dart';

import 'package:soccer/data/data_source/services/api_client.dart';
import 'package:soccer/data/data_source/services/api_envelope_parser.dart';
import 'package:soccer/data/data_source/services/app_endpoints.dart';
import 'package:soccer/domain/entities/app_models.dart';

@lazySingleton
class SoftOtpDataSource {
  const SoftOtpDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<SoftOtpActivationResponse> activate(
    SoftOtpActivateRequest request,
  ) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      AppEndpoints.softOtpActivate,
      data: request.toJson(),
      parser: parseApiObject,
    );

    return SoftOtpActivationResponse.fromJson(response.data);
  }

  Future<SoftOtpVerificationResponse> verifyOtp(
    SoftOtpVerifyRequest request,
  ) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      AppEndpoints.softOtpVerify,
      data: request.toJson(),
      parser: parseApiObject,
    );

    return SoftOtpVerificationResponse.fromJson(response.data);
  }
}
