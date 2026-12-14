import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('guett_guii_track.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    if (defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE animals (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            animal_id TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            species TEXT NOT NULL,
            sex TEXT NOT NULL,
            age INTEGER NOT NULL,
            latitude REAL,
            longitude REAL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE animals ADD COLUMN latitude REAL');

          await db.execute('ALTER TABLE animals ADD COLUMN longitude REAL');
        }
      },
    );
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

  // SUPPRIMER UN ANIMAL
  Future<int> deleteAnimal(String animalId) async {
    final db = await database;

    return await db.delete(
      'animals',
      where: 'animal_id = ?',
      whereArgs: [animalId],
    );
  }
}
