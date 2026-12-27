import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const schemaVersion = 1;

Future<Database> openAppDatabase({
  DatabaseFactory? factory,
  String? path,
}) async {
  final db = factory ?? databaseFactory;
  return db.openDatabase(
    path ?? p.join(await db.getDatabasesPath(), 'lch.db'),
    options: OpenDatabaseOptions(
      version: schemaVersion,
      onCreate: (db, version) => db.execute('''
        CREATE TABLE cards (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,            -- personal
          format TEXT NOT NULL,
          code TEXT NOT NULL,            -- personal
          code_bytes BLOB,               -- personal
          gs1 INTEGER NOT NULL DEFAULT 0,
          color INTEGER NOT NULL DEFAULT 0,
          note TEXT NOT NULL DEFAULT '', -- personal
          favorite INTEGER NOT NULL DEFAULT 0
        )
      '''),
    ),
  );
}
