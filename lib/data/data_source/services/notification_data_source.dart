import 'package:injectable/injectable.dart';

import 'package:soccer/data/data_source/services/api_client.dart';
import 'package:soccer/data/data_source/services/api_envelope_parser.dart';
import 'package:soccer/data/data_source/services/app_endpoints.dart';
import 'package:soccer/domain/entities/app_models.dart';

@lazySingleton
class NotificationDataSource {
  const NotificationDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<bool> initApp(InitAppRequest request) async {
    await _apiClient.post<Object?>(
      AppEndpoints.initApp,
      data: request.toJson(),
      parser: parseApiSuccess,
    );

    return true;
  }
}
