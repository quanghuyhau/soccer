import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

import 'package:soccer/data/data_source/local/db/app_database.dart';
import 'package:soccer/data/models/local/notification_local_model.dart';

@lazySingleton
class NotificationLocalDataSource {
  const NotificationLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<void> save(NotificationLocalModel notification) async {
    final database = await _appDatabase.database;
    await database.insert(
      AppDatabase.notificationsTable,
      notification.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    debugPrint('SQLite notification saved: ${notification.id}');
  }

  Future<List<NotificationLocalModel>> getNotifications({
    int limit = 100,
  }) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      AppDatabase.notificationsTable,
      orderBy: 'received_at DESC',
      limit: limit,
    );

    debugPrint('SQLite notifications loaded: ${rows.length}');
    return rows.map(NotificationLocalModel.fromMap).toList();
  }

  Future<void> markAsRead(String id) async {
    final database = await _appDatabase.database;
    await database.update(
      AppDatabase.notificationsTable,
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markAllAsRead() async {
    final database = await _appDatabase.database;
    await database.update(AppDatabase.notificationsTable, {'is_read': 1});
  }

  Future<void> clear() async {
    final database = await _appDatabase.database;
    await database.delete(AppDatabase.notificationsTable);
  }
}
