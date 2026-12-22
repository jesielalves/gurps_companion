
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/character.dart';

class CharacterDatabase {
  // Instância única do banco de dados
  static final CharacterDatabase instance = CharacterDatabase._init();

  static Database? _database;

  CharacterDatabase._init();

  // Abre o banco ou utiliza a conexão existente
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();

    return _database!;
  }

  // Inicializa o arquivo e cria a tabela
  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();

    final path = join(databasePath, 'gurps_companion.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDatabase,
    );
  }

  // Cria a tabela de personagens
  Future<void> _createDatabase(
    Database db,
    int version,
  ) async {
    await db.execute('''
      CREATE TABLE characters (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        appearance TEXT NOT NULL,
        history TEXT NOT NULL,
        strength INTEGER NOT NULL,
        dexterity INTEGER NOT NULL,
        intelligence INTEGER NOT NULL,
        health INTEGER NOT NULL,
        totalPoints INTEGER NOT NULL
      )
    ''');
  }

  // Salva um personagem
  Future<int> insertCharacter(Character character) async {
    final db = await database;

    final data = character.toMap();

    data.remove('id');

    return await db.insert('characters', data);
  }

  // Recupera todos os personagens
  Future<List<Character>> getCharacters() async {
    final db = await database;

    final result = await db.query(
      'characters',
      orderBy: 'name COLLATE NOCASE',
    );

    return result.map((map) => Character.fromMap(map)).toList();
  }

  // Exclui um personagem pelo ID
  Future<int> deleteCharacter(int id) async {
    final db = await database;

    return await db.delete(
      'characters',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Atualiza um personagem existente
  Future<int> updateCharacter(Character character) async {
    final db = await database;

    if (character.id == null) {
      throw ArgumentError(
        'O personagem precisa ter um ID para ser atualizado.',
      );
    }

    final data = character.toMap();

    data.remove('id');

    return await db.update(
      'characters',
      data,
      where: 'id = ?',
      whereArgs: [character.id],
    );
  }
}