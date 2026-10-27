import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/profile_model.dart';
import '../models/session_model.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'multivital_monitor.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE profile (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL DEFAULT '',
        gender TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        age INTEGER NOT NULL DEFAULT 0,
        location TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        graph_data TEXT NOT NULL,
        vitals_data TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sessions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          start_time TEXT NOT NULL,
          end_time TEXT NOT NULL,
          duration_seconds INTEGER NOT NULL,
          graph_data TEXT NOT NULL,
          vitals_data TEXT NOT NULL
        )
      ''');
    }
  }

  // ── Profile CRUD ──

  Future<ProfileModel?> getProfile() async {
    final db = await database;
    final result = await db.query('profile', limit: 1);
    if (result.isEmpty) return null;
    return ProfileModel.fromMap(result.first);
  }

  Future<int> insertProfile(ProfileModel profile) async {
    final db = await database;
    return await db.insert(
      'profile',
      profile.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateProfile(ProfileModel profile) async {
    final db = await database;
    if (profile.id == null) {
      return await insertProfile(profile);
    }
    return await db.update(
      'profile',
      profile.toMap(),
      where: 'id = ?',
      whereArgs: [profile.id],
    );
  }

  Future<ProfileModel> getOrCreateProfile() async {
    final existing = await getProfile();
    if (existing != null) return existing;
    final id = await insertProfile(ProfileModel.empty());
    return ProfileModel.empty().copyWith(id: id);
  }

  // ── Sessions CRUD ──

  Future<int> insertSession(RecordedSession session) async {
    final db = await database;
    return await db.insert(
      'sessions',
      session.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<RecordedSession>> getAllSessions() async {
    final db = await database;
    final results = await db.query(
      'sessions',
      orderBy: 'start_time DESC',
    );
    return results.map((m) => RecordedSession.fromMap(m)).toList();
  }

  Future<RecordedSession?> getSessionById(int id) async {
    final db = await database;
    final results = await db.query(
      'sessions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (results.isEmpty) return null;
    return RecordedSession.fromMap(results.first);
  }

  Future<int> deleteSession(int id) async {
    final db = await database;
    return await db.delete(
      'sessions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> clearAllSessions() async {
    final db = await database;
    return await db.delete('sessions');
  }
}
