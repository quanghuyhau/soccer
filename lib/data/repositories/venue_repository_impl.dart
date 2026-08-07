import 'package:injectable/injectable.dart';

import 'package:soccer/data/data_source/local/db/venue_cache_local_data_source.dart';
import 'package:soccer/data/repositories/base_repository.dart';
import 'package:soccer/data/data_source/services/app_data_source.dart';
import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/domain/repositories/venue_repository.dart';

@LazySingleton(as: VenueRepository)
class VenueRepositoryImpl extends BaseRepository implements VenueRepository {
  const VenueRepositoryImpl(this._dataSource, this._localCache);

  static const _allVenuesCacheKey = 'venues:all';

  final VenueDataSource _dataSource;
  final VenueCacheLocalDataSource _localCache;

  @override
  Future<List<Venue>> getVenues() async {
    return _networkFirstListCache(
      cacheKey: _allVenuesCacheKey,
      remoteRequest: _dataSource.getVenues,
    );
  }

  @override
  Future<Venue> getVenue(String venueId) async {
    try {
      final venue = await executeDataSourceRequest(
        () => _dataSource.getVenue(venueId),
      );
      await _localCache.upsertVenueEverywhere(venue);
      return venue;
    } catch (_) {
      final cachedVenue = await _localCache.getVenue(venueId);
      if (cachedVenue != null) {
        return cachedVenue;
      }
      rethrow;
    }
  }

  @override
  Future<List<Venue>> getVenuesByOwner(String ownerId) async {
    return _networkFirstListCache(
      cacheKey: _ownerVenuesCacheKey(ownerId),
      remoteRequest: () => _dataSource.getVenuesByOwner(ownerId),
    );
  }

  @override
  Future<Venue> createVenue(CreateVenueRequest request) async {
    final venue = await executeDataSourceRequest(
      () => _dataSource.createVenue(request),
    );
    await _localCache.upsertVenue(
      cacheKey: _ownerVenuesCacheKey(venue.ownerId),
      venue: venue,
    );
    return venue;
  }

  @override
  Future<Venue> updateVenue({
    required String venueId,
    required CreateVenueRequest request,
  }) async {
    final venue = await executeDataSourceRequest(
      () => _dataSource.updateVenue(venueId: venueId, request: request),
    );
    await _localCache.upsertVenueEverywhere(venue);
    return venue;
  }

  @override
  Future<void> deleteVenue(String venueId) async {
    await executeDataSourceRequest(() => _dataSource.deleteVenue(venueId));
    await _localCache.deleteVenue(venueId);
  }

  Future<List<Venue>> _networkFirstListCache({
    required String cacheKey,
    required Future<List<Venue>> Function() remoteRequest,
  }) async {
    try {
      final venues = await executeDataSourceRequest(remoteRequest);
      await _localCache.replaceVenues(cacheKey: cacheKey, venues: venues);
      return venues;
    } catch (_) {
      final cachedVenues = await _localCache.getVenues(cacheKey);
      if (cachedVenues.isNotEmpty) {
        return cachedVenues;
      }
      rethrow;
    }
  }

  String _ownerVenuesCacheKey(String ownerId) => 'venues:owner:$ownerId';
}
