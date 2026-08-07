import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

import 'package:soccer/data/data_source/local/db/app_database.dart';
import 'package:soccer/data/models/local/venue_local_model.dart';
import 'package:soccer/domain/entities/venue.dart';

@lazySingleton
class VenueCacheLocalDataSource {
  const VenueCacheLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<void> replaceVenues({
    required String cacheKey,
    required List<Venue> venues,
  }) async {
    final database = await _appDatabase.database;
    await database.transaction((transaction) async {
      await transaction.delete(
        AppDatabase.cachedVenuesTable,
        where: 'cache_key = ?',
        whereArgs: [cacheKey],
      );

      for (final venue in venues) {
        await transaction.insert(
          AppDatabase.cachedVenuesTable,
          VenueLocalModel.fromEntity(cacheKey: cacheKey, venue: venue).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    debugPrint('SQLite venues cached: ${venues.length} for $cacheKey');
  }

  Future<List<Venue>> getVenues(String cacheKey) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      AppDatabase.cachedVenuesTable,
      where: 'cache_key = ?',
      whereArgs: [cacheKey],
      orderBy: 'name COLLATE NOCASE ASC',
    );

    debugPrint('SQLite venues loaded: ${rows.length} for $cacheKey');
    return rows
        .map(VenueLocalModel.fromMap)
        .map((model) => model.toEntity())
        .toList();
  }

  Future<void> upsertVenue({
    required String cacheKey,
    required Venue venue,
  }) async {
    final database = await _appDatabase.database;
    await database.insert(
      AppDatabase.cachedVenuesTable,
      VenueLocalModel.fromEntity(cacheKey: cacheKey, venue: venue).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertVenueEverywhere(Venue venue) async {
    final database = await _appDatabase.database;
    final existingRows = await database.query(
      AppDatabase.cachedVenuesTable,
      columns: ['cache_key'],
      where: 'venue_id = ?',
      whereArgs: [venue.id],
    );

    for (final row in existingRows) {
      await upsertVenue(cacheKey: row['cache_key'] as String, venue: venue);
    }
  }

  Future<Venue?> getVenue(String venueId) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      AppDatabase.cachedVenuesTable,
      where: 'venue_id = ?',
      whereArgs: [venueId],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }
    return VenueLocalModel.fromMap(rows.first).toEntity();
  }

  Future<void> deleteVenue(String venueId) async {
    final database = await _appDatabase.database;
    await database.delete(
      AppDatabase.cachedVenuesTable,
      where: 'venue_id = ?',
      whereArgs: [venueId],
    );
  }
}
