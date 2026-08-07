import 'package:injectable/injectable.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

@lazySingleton
class AppDatabase {
  AppDatabase();

  static const databaseName = 'soccer_app.db';
  static const databaseVersion = 1;
  static const notificationsTable = 'notifications';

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
    );
  }

  Future<void> _createDatabase(Database database, int version) async {
    await database.execute('''
      CREATE TABLE $notificationsTable (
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
      'CREATE INDEX idx_notifications_received_at '
      'ON $notificationsTable(received_at)',
    );
  }
}
