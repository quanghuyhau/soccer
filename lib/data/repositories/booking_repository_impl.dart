import 'package:injectable/injectable.dart';

import 'package:soccer/data/data_source/local/db/booking_cache_local_data_source.dart';
import 'package:soccer/data/repositories/base_repository.dart';
import 'package:soccer/data/data_source/services/app_data_source.dart';
import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/domain/repositories/booking_repository.dart';

@LazySingleton(as: BookingRepository)
class BookingRepositoryImpl extends BaseRepository
    implements BookingRepository {
  const BookingRepositoryImpl(this._dataSource, this._localCache);

  static const _allBookingsCacheKey = 'bookings:all';
  static const _myBookingsCacheKey = 'bookings:mine';

  final BookingDataSource _dataSource;
  final BookingCacheLocalDataSource _localCache;

  @override
  Future<Booking> createBooking(CreateBookingRequest request) async {
    final booking = await executeDataSourceRequest(
      () => _dataSource.createBooking(request),
    );
    await _localCache.upsertBookingEverywhere(booking);
    return booking;
  }

  @override
  Future<List<Booking>> getBookings() {
    return _networkFirstListCache(
      cacheKey: _allBookingsCacheKey,
      remoteRequest: _dataSource.getBookings,
    );
  }

  @override
  Future<List<Booking>> getMyBookings() {
    return _networkFirstListCache(
      cacheKey: _myBookingsCacheKey,
      remoteRequest: _dataSource.getMyBookings,
    );
  }

  @override
  Future<List<Booking>> getBookingsByPitch(String pitchId) {
    return _networkFirstListCache(
      cacheKey: _pitchBookingsCacheKey(pitchId),
      remoteRequest: () => _dataSource.getBookingsByPitch(pitchId),
    );
  }

  @override
  Future<Booking> updateBookingStatus({
    required String bookingId,
    required UpdateBookingStatusRequest request,
  }) async {
    final booking = await executeDataSourceRequest(
      () => _dataSource.updateBookingStatus(
        bookingId: bookingId,
        request: request,
      ),
    );
    await _localCache.upsertBookingEverywhere(booking);
    return booking;
  }

  Future<List<Booking>> _networkFirstListCache({
    required String cacheKey,
    required Future<List<Booking>> Function() remoteRequest,
  }) async {
    try {
      final bookings = await executeDataSourceRequest(remoteRequest);
      await _localCache.replaceBookings(cacheKey: cacheKey, bookings: bookings);
      return bookings;
    } catch (_) {
      final cachedBookings = await _localCache.getBookings(cacheKey);
      if (cachedBookings.isNotEmpty) {
        return cachedBookings;
      }
      rethrow;
    }
  }

  String _pitchBookingsCacheKey(String pitchId) => 'bookings:pitch:$pitchId';
}
