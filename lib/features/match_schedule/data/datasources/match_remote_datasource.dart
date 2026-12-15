import 'package:injectable/injectable.dart';

import '../../../../core/network/dio_client.dart';
import '../models/match_model.dart';

abstract interface class MatchRemoteDataSource {
  Future<List<MatchModel>> getMatches();
}

@LazySingleton(as: MatchRemoteDataSource)
class MatchRemoteDataSourceImpl implements MatchRemoteDataSource {
  const MatchRemoteDataSourceImpl(this._client);

  final DioClient _client;

  @override
  Future<List<MatchModel>> getMatches() async {
    final response = await _client.get<List<dynamic>>('/matches');
    final items = response.data ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(MatchModel.fromJson)
        .toList();
  }
}
