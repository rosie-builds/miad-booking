import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'seed.dart';

const String dbFileName = 'miad.db';
const int schemaVersion = 1;

const List<String> schemaStatements = [
  '''
  CREATE TABLE categories (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    icon_key TEXT NOT NULL,
    sort INTEGER NOT NULL
  )
  ''',
  '''
  CREATE TABLE providers (
    id TEXT PRIMARY KEY,
    category_id TEXT NOT NULL REFERENCES categories(id),
    name TEXT NOT NULL,
    tagline TEXT NOT NULL,
    about TEXT NOT NULL,
    address TEXT NOT NULL,
    city TEXT NOT NULL,
    phone TEXT NOT NULL,
    rating REAL NOT NULL,
    reviews INTEGER NOT NULL,
    photo TEXT,
    accent INTEGER NOT NULL,
    slot_step INTEGER NOT NULL DEFAULT 30,
    lead_minutes INTEGER NOT NULL DEFAULT 60,
    max_days_ahead INTEGER NOT NULL DEFAULT 30
  )
  ''',
  '''
  CREATE TABLE provider_hours (
    provider_id TEXT NOT NULL REFERENCES providers(id),
    weekday INTEGER NOT NULL,
    open_min INTEGER NOT NULL,
    close_min INTEGER NOT NULL,
    break_start INTEGER,
    break_end INTEGER,
    PRIMARY KEY (provider_id, weekday)
  )
  ''',
  '''
  CREATE TABLE services (
    id TEXT PRIMARY KEY,
    provider_id TEXT NOT NULL REFERENCES providers(id),
    name TEXT NOT NULL,
    duration_min INTEGER NOT NULL,
    price INTEGER NOT NULL,
    description TEXT NOT NULL,
    sort INTEGER NOT NULL
  )
  ''',
  '''
  CREATE TABLE appointments (
    id TEXT PRIMARY KEY,
    provider_id TEXT NOT NULL REFERENCES providers(id),
    service_id TEXT NOT NULL REFERENCES services(id),
    day TEXT NOT NULL,
    start_min INTEGER NOT NULL,
    end_min INTEGER NOT NULL,
    customer_name TEXT NOT NULL,
    customer_phone TEXT NOT NULL,
    note TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL,
    reminder INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )
  ''',
  // Two bookings can never start at the same minute for one provider, even if
  // two writes race past the application-level overlap check.
  '''
  CREATE UNIQUE INDEX ux_appointments_slot
  ON appointments(provider_id, day, start_min)
  WHERE status = 'confirmed'
  ''',
  '''
  CREATE INDEX ix_appointments_lookup
  ON appointments(provider_id, day, status)
  ''',
  '''
  CREATE TABLE favorites (
    provider_id TEXT PRIMARY KEY REFERENCES providers(id),
    created_at TEXT NOT NULL
  )
  ''',
  '''
  CREATE TABLE profile (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    name TEXT NOT NULL,
    phone TEXT NOT NULL,
    email TEXT NOT NULL,
    notify INTEGER NOT NULL DEFAULT 1
  )
  ''',
];

Future<void> createSchema(Database db) async {
  for (final statement in schemaStatements) {
    await db.execute(statement);
  }
}

/// Opens the app database. Pass [factory] and [path] from tests to run the
/// exact same schema and seed on a throwaway file.
Future<Database> openMiadDb({DatabaseFactory? factory, String? path}) async {
  final dbFactory = factory ?? databaseFactory;
  final dbPath = path ?? p.join(await dbFactory.getDatabasesPath(), dbFileName);
  return dbFactory.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await createSchema(db);
        await seedDatabase(db);
      },
    ),
  );
}
