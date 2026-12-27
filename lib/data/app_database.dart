import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const schemaVersion = 3;

Future<Database> openAppDatabase({
  DatabaseFactory? factory,
  String? path,
}) async {
  final db = factory ?? databaseFactory;
  return db.openDatabase(
    path ?? p.join(await db.getDatabasesPath(), 'lch.db'),
    options: OpenDatabaseOptions(
      version: schemaVersion,
      onCreate: (db, version) => _migrate(db, from: 0),
      onUpgrade: (db, from, to) => _migrate(db, from: from),
    ),
  );
}

/// Applica i passaggi mancanti, in ordine. Quelli già pubblicati non si
/// modificano: per cambiare lo schema se ne aggiunge uno nuovo.
Future<void> _migrate(Database db, {required int from}) async {
  if (from < 1) await _createCards(db);
  if (from < 2) await _createShopping(db);
  if (from < 3) await _addListNote(db);
}

Future<void> _createCards(Database db) => db.execute('''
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
''');

Future<void> _createShopping(Database db) async {
  await db.execute('''
    CREATE TABLE lists (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,              -- personal
      current INTEGER NOT NULL DEFAULT 0
    )
  ''');
  await db.execute('''
    CREATE TABLE items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      list_id INTEGER NOT NULL,
      name TEXT NOT NULL,              -- personal
      quantity TEXT NOT NULL DEFAULT '', -- personal
      category TEXT NOT NULL,
      checked INTEGER NOT NULL DEFAULT 0
    )
  ''');
  await db.execute('CREATE INDEX items_list ON items (list_id)');
  // Prodotti aggiunti dall'utente, o spostati in un'altra categoria.
  await db.execute('''
    CREATE TABLE products (
      search_key TEXT PRIMARY KEY,     -- personal
      name TEXT NOT NULL,              -- personal
      category TEXT NOT NULL
    )
  ''');
  await db.insert('lists', {'name': 'Spesa', 'current': 1});
}

Future<void> _addListNote(Database db) => db.execute(
  // personal
  "ALTER TABLE lists ADD COLUMN note TEXT NOT NULL DEFAULT ''",
);
