import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('guett_guii_track.db');
    debugPrint('Version SQLite : ${await _database!.getVersion()}');
    debugPrint('Tables SQLite : ${await _database!.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'"
    )}');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    // Initialisation spécifique aux ordinateurs
    if (defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      ffi.sqfliteFfiInit();
      databaseFactory = ffi.databaseFactoryFfi;
    }

    // Sur Android, sqflite utilise automatiquement son moteur natif.
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    debugPrint('Chemin de la base : $path');

    return await openDatabase(
      path,
      version: 8,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE animals (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            animal_id TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            species TEXT NOT NULL,
            sex TEXT NOT NULL,
            age INTEGER NOT NULL,
            birth_date TEXT,
            photo_path TEXT,
            health_status TEXT DEFAULT 'Bon',
            latitude REAL,
            longitude REAL
          )
        ''');

        await db.execute('''
          CREATE TABLE alerts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            animal_id TEXT NOT NULL,
            animal_name TEXT NOT NULL,
            type TEXT NOT NULL,
            date TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE voice_alerts (
            alert_type TEXT PRIMARY KEY,
            file_path TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE vaccinations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            animal_id TEXT NOT NULL,
            vaccine_name TEXT NOT NULL,
            vaccination_date TEXT NOT NULL,
            period_months INTEGER NOT NULL,
            next_vaccination_date TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT NOT NULL COLLATE NOCASE UNIQUE,
            display_name TEXT NOT NULL,
            password_hash TEXT NOT NULL,
            password_salt TEXT NOT NULL,
            role TEXT NOT NULL CHECK (
              role IN ('admin', 'agent', 'eleveur')
            ),
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE animals ADD COLUMN latitude REAL');
          await db.execute('ALTER TABLE animals ADD COLUMN longitude REAL');
        }

        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE alerts (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              animal_id TEXT NOT NULL,
              animal_name TEXT NOT NULL,
              type TEXT NOT NULL,
              date TEXT NOT NULL,
              latitude REAL NOT NULL,
              longitude REAL NOT NULL
            )
          ''');
        }

        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE voice_alerts (
              alert_type TEXT PRIMARY KEY,
              file_path TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
        }

        if (oldVersion < 5) {
          await db.execute('''
            CREATE TABLE vaccinations (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              animal_id TEXT NOT NULL,
              vaccine_name TEXT NOT NULL,
              vaccination_date TEXT NOT NULL,
              period_months INTEGER NOT NULL,
              next_vaccination_date TEXT NOT NULL
            )
          ''');
        }

        if (oldVersion < 6) {
          await db.execute('ALTER TABLE animals ADD COLUMN birth_date TEXT');

          await db.execute('ALTER TABLE animals ADD COLUMN photo_path TEXT');

          await db.execute(
            "ALTER TABLE animals ADD COLUMN health_status TEXT DEFAULT 'Bon'",
          );
        }

        if (oldVersion < 8) {
          await db.execute('''
            CREATE TABLE users (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              username TEXT NOT NULL COLLATE NOCASE UNIQUE,
              display_name TEXT NOT NULL,
              password_hash TEXT NOT NULL,
              password_salt TEXT NOT NULL,
              role TEXT NOT NULL CHECK (
                role IN ('admin', 'agent', 'eleveur')
              ),
              is_active INTEGER NOT NULL DEFAULT 1,
              created_at TEXT NOT NULL
            )
          ''');
        }
      },
    );
  }

  // ENREGISTRER UNE VACCINATION
  Future<int> insertVaccination(Map<String, dynamic> vaccination) async {
    final db = await database;

    return await db.insert('vaccinations', vaccination);
  }

  // RECUPERER LES VACCINATIONS D'UN ANIMAL
  Future<List<Map<String, dynamic>>> getVaccinations(String animalId) async {
    final db = await database;

    return await db.query(
      'vaccinations',
      where: 'animal_id = ?',
      whereArgs: [animalId],
      orderBy: 'vaccination_date DESC',
    );
  }

  DateTime calculateNextVaccinationDate(
    DateTime vaccinationDate,
    int periodMonths,
  ) {
    return DateTime(
      vaccinationDate.year,
      vaccinationDate.month + periodMonths,
      vaccinationDate.day,
    );
  }

  Future<int> addVaccination({
    required String animalId,
    required String vaccineName,
    required DateTime vaccinationDate,
    required int periodMonths,
  }) async {
    final nextDate = calculateNextVaccinationDate(
      vaccinationDate,
      periodMonths,
    );

    return await insertVaccination({
      'animal_id': animalId,
      'vaccine_name': vaccineName,
      'vaccination_date': vaccinationDate.toIso8601String(),
      'period_months': periodMonths,
      'next_vaccination_date': nextDate.toIso8601String(),
    });
  }

  Future<int> updateVaccination(
    int id,
    Map<String, dynamic> vaccination,
  ) async {
    final db = await database;

    return await db.update(
      'vaccinations',
      vaccination,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteVaccination(int id) async {
    final db = await database;

    return await db.delete('vaccinations', where: 'id = ?', whereArgs: [id]);
  }

  // AJOUTER UN ANIMAL
  Future<int> insertAnimal(Map<String, dynamic> animal) async {
    final db = await database;
    return await db.insert('animals', animal);
  }

  // RECUPERER TOUS LES ANIMAUX
  Future<List<Map<String, dynamic>>> getAnimals() async {
    final db = await database;
    return await db.query('animals', orderBy: 'id DESC');
  }

  // MODIFIER UN ANIMAL
  Future<int> updateAnimal(String animalId, Map<String, dynamic> animal) async {
    final db = await database;

    return await db.update(
      'animals',
      animal,
      where: 'animal_id = ?',
      whereArgs: [animalId],
    );
  }

  Future<int> updateAnimalPosition(
    String animalId,
    double latitude,
    double longitude,
  ) async {
    final db = await database;

    return await db.update(
      'animals',
      {'latitude': latitude, 'longitude': longitude},
      where: 'animal_id = ?',
      whereArgs: [animalId],
    );
  }

  // SUPPRIMER UN ANIMAL
  Future<int> deleteAnimal(String animalId) async {
    final db = await database;

    return await db.delete(
      'animals',
      where: 'animal_id = ?',
      whereArgs: [animalId],
    );
  }

  // Enregistrer une alerte
  Future<int> insertAlert(Map<String, dynamic> alert) async {
    final db = await database;
    return await db.insert('alerts', alert);
  }

  // Récupérer toutes les alertes
  Future<List<Map<String, dynamic>>> getAlerts() async {
    final db = await database;

    return await db.query('alerts', orderBy: 'date DESC');
  }

  // Supprimer une alerte
  Future<int> deleteAlert(int id) async {
    final db = await database;

    return await db.delete('alerts', where: 'id = ?', whereArgs: [id]);
  }

  // ENREGISTRER LE CHEMIN D'UN MESSAGE VOCAL
  Future<void> saveVoiceAlert({
    required String alertType,
    required String filePath,
  }) async {
    final db = await database;

    await db.insert('voice_alerts', {
      'alert_type': alertType,
      'file_path': filePath,
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // RECUPERER TOUS LES MESSAGES VOCAUX
  Future<List<Map<String, dynamic>>> getVoiceAlerts() async {
    final db = await database;

    return await db.query('voice_alerts');
  }

  // SUPPRIMER UN MESSAGE VOCAL DE LA BASE
  Future<int> deleteVoiceAlert(String alertType) async {
    final db = await database;

    return await db.delete(
      'voice_alerts',
      where: 'alert_type = ?',
      whereArgs: [alertType],
    );
  }
}
