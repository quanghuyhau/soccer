import 'package:injectable/injectable.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

@lazySingleton
class AppDatabase {
  AppDatabase();

  static const databaseName = 'soccer_app.db';
  static const databaseVersion = 2;
  static const notificationsTable = 'notifications';
  static const cachedVenuesTable = 'cached_venues';
  static const cachedBookingsTable = 'cached_bookings';

  Database? _database;

  Future<Database> get database async {
    final openedDatabase = _database;
    if (openedDatabase != null) {
      return openedDatabase;
    }

    final database = await _openDatabase();
    _database = database;
    return database;
  }

  Future<void> close() async {
    final openedDatabase = _database;
    if (openedDatabase == null) {
      return;
    }

    await openedDatabase.close();
    _database = null;
  }

  Future<Database> _openDatabase() async {
    final databasesPath = await getDatabasesPath();
    final databasePath = p.join(databasesPath, databaseName);

    return openDatabase(
      databasePath,
      version: databaseVersion,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createDatabase(Database database, int version) async {
    await _createNotificationsTable(database);
    await _createCachedVenuesTable(database);
    await _createCachedBookingsTable(database);
  }

  Future<void> _upgradeDatabase(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createCachedVenuesTable(database);
      await _createCachedBookingsTable(database);
    }
  }

  Future<void> _createNotificationsTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $notificationsTable (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        type TEXT NOT NULL,
        booking_id TEXT,
        payload_json TEXT NOT NULL,
        received_at TEXT NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_notifications_received_at '
      'ON $notificationsTable(received_at)',
    );
  }

  Future<void> _createCachedVenuesTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $cachedVenuesTable (
        cache_key TEXT NOT NULL,
        venue_id TEXT NOT NULL,
        owner_id TEXT NOT NULL,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        phone TEXT NOT NULL,
        address TEXT NOT NULL,
        open_time TEXT NOT NULL,
        close_time TEXT NOT NULL,
        status TEXT NOT NULL,
        cached_at TEXT NOT NULL,
        PRIMARY KEY(cache_key, venue_id)
      )
    ''');

    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_cached_venues_cache_key '
      'ON $cachedVenuesTable(cache_key)',
    );
  }

  Future<void> _createCachedBookingsTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $cachedBookingsTable (
        cache_key TEXT NOT NULL,
        booking_id TEXT NOT NULL,
        customer_username TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        customer_phone TEXT NOT NULL,
        pitch_id TEXT NOT NULL,
        pitch_name TEXT NOT NULL,
        venue_id TEXT NOT NULL,
        venue_name TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        total_price REAL NOT NULL,
        status TEXT NOT NULL,
        note TEXT NOT NULL,
        cached_at TEXT NOT NULL,
        PRIMARY KEY(cache_key, booking_id)
      )
    ''');

    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_cached_bookings_cache_key '
      'ON $cachedBookingsTable(cache_key)',
    );
  }
}
