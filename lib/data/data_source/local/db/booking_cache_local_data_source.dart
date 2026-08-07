import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

import 'package:soccer/data/data_source/local/db/app_database.dart';
import 'package:soccer/data/models/local/booking_local_model.dart';
import 'package:soccer/domain/entities/booking.dart';

@lazySingleton
class BookingCacheLocalDataSource {
  const BookingCacheLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<void> replaceBookings({
    required String cacheKey,
    required List<Booking> bookings,
  }) async {
    final database = await _appDatabase.database;
    await database.transaction((transaction) async {
      await transaction.delete(
        AppDatabase.cachedBookingsTable,
        where: 'cache_key = ?',
        whereArgs: [cacheKey],
      );

      for (final booking in bookings) {
        await transaction.insert(
          AppDatabase.cachedBookingsTable,
          BookingLocalModel.fromEntity(
            cacheKey: cacheKey,
            booking: booking,
          ).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    debugPrint('SQLite bookings cached: ${bookings.length} for $cacheKey');
  }

  Future<List<Booking>> getBookings(String cacheKey) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      AppDatabase.cachedBookingsTable,
      where: 'cache_key = ?',
      whereArgs: [cacheKey],
      orderBy: 'start_time DESC',
    );

    debugPrint('SQLite bookings loaded: ${rows.length} for $cacheKey');
    return rows
        .map(BookingLocalModel.fromMap)
        .map((model) => model.toEntity())
        .toList();
  }

  Future<void> upsertBookingEverywhere(Booking booking) async {
    final database = await _appDatabase.database;
    final existingRows = await database.query(
      AppDatabase.cachedBookingsTable,
      columns: ['cache_key'],
      where: 'booking_id = ?',
      whereArgs: [booking.id],
    );

    for (final row in existingRows) {
      final cacheKey = row['cache_key'] as String;
      await database.insert(
        AppDatabase.cachedBookingsTable,
        BookingLocalModel.fromEntity(
          cacheKey: cacheKey,
          booking: booking,
        ).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }
}
