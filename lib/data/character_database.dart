
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/character.dart';
import '../utils/id_generator.dart';
import 'gurps_catalog_database.dart';

class CharacterDatabase {
  static final CharacterDatabase instance = CharacterDatabase._init();

  static Database? _database;

  CharacterDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'gurps_companion.db');

    return openDatabase(
      path,
      version: 6,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  static const List<String> selectionTables = [
    'character_advantages',
    'character_disadvantages',
    'character_skills',
    'character_spells',
    'character_equipment',
  ];

  String _validateSelectionTable(String table) {
    if (!selectionTables.contains(table)) {
      throw ArgumentError('Tabela de seleção inválida: $table');
    }
    return table;
  }

  Future<void> _createCampaignSecurityTable(Database db) async {
    await db.execute('''
      CREATE TABLE campaign_security (
        campaignId TEXT PRIMARY KEY,
        keyBundle TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createCharacterSelectionTables(Database db) async {
    await db.execute('''
      CREATE TABLE character_advantages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        characterId TEXT NOT NULL,
        catalogId INTEGER NOT NULL,
        name TEXT NOT NULL,
        level INTEGER NOT NULL DEFAULT 1,
        pointsSpent INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE character_disadvantages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        characterId TEXT NOT NULL,
        catalogId INTEGER NOT NULL,
        name TEXT NOT NULL,
        level INTEGER NOT NULL DEFAULT 1,
        pointsEarned INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE character_skills (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        characterId TEXT NOT NULL,
        catalogId INTEGER NOT NULL,
        name TEXT NOT NULL,
        attributeType TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        level INTEGER NOT NULL,
        pointsSpent INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE character_spells (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        characterId TEXT NOT NULL,
        catalogId INTEGER NOT NULL,
        name TEXT NOT NULL,
        level INTEGER NOT NULL,
        pointsSpent INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE character_equipment (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        characterId TEXT NOT NULL,
        catalogTable TEXT NOT NULL,
        catalogId INTEGER NOT NULL,
        name TEXT NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        unitCost INTEGER NOT NULL DEFAULT 0,
        totalCost INTEGER NOT NULL DEFAULT 0,
        weight REAL NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE INDEX index_character_advantages_character
      ON character_advantages (characterId)
    ''');

    await db.execute('''
      CREATE INDEX index_character_disadvantages_character
      ON character_disadvantages (characterId)
    ''');

    await db.execute('''
      CREATE INDEX index_character_skills_character
      ON character_skills (characterId)
    ''');

    await db.execute('''
      CREATE INDEX index_character_spells_character
      ON character_spells (characterId)
    ''');

    await db.execute('''
      CREATE INDEX index_character_equipment_character
      ON character_equipment (characterId)
    ''');
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE campaigns (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE campaign_memberships (
        campaignId TEXT PRIMARY KEY,
        role TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE characters (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        characterId TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        appearance TEXT NOT NULL,
        history TEXT NOT NULL,
        strength INTEGER NOT NULL,
        dexterity INTEGER NOT NULL,
        intelligence INTEGER NOT NULL,
        health INTEGER NOT NULL,
        totalPoints INTEGER NOT NULL,
        campaignId TEXT,
        startingMoney INTEGER NOT NULL DEFAULT 1000,
        currentMoney INTEGER NOT NULL DEFAULT 1000
      )
    ''');

    await db.execute('''
      CREATE INDEX index_characters_campaign
      ON characters (campaignId)
    ''');

    await _createCampaignSecurityTable(db);
    await GurpsCatalogDatabase.createAndPopulate(db);
    await _createCharacterSelectionTables(db);
  }

  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE campaigns (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          createdAt TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE campaign_memberships (
          campaignId TEXT PRIMARY KEY,
          role TEXT NOT NULL
        )
      ''');

      await db.execute('''
        ALTER TABLE characters ADD COLUMN campaignId TEXT
      ''');

      final campaignId = generateUuid();

      await db.insert('campaigns', {
        'id': campaignId,
        'name': 'Campanha pessoal',
        'createdAt': DateTime.now().toIso8601String(),
      });

      await db.insert('campaign_memberships', {
        'campaignId': campaignId,
        'role': 'master',
      });

      await db.update('characters', {'campaignId': campaignId});

      await db.execute('''
        CREATE INDEX index_characters_campaign
        ON characters (campaignId)
      ''');
    }

    if (oldVersion < 3) {
      await db.execute('''
        ALTER TABLE characters ADD COLUMN characterId TEXT
      ''');

      final characters = await db.query(
        'characters',
        columns: ['id'],
      );

      for (final character in characters) {
        final localId = character['id'] as int;

        await db.update(
          'characters',
          {'characterId': generateUuid()},
          where: 'id = ?',
          whereArgs: [localId],
        );
      }

      await db.execute('''
        CREATE UNIQUE INDEX index_characters_character_id
        ON characters (characterId)
      ''');
    }

    if (oldVersion < 4) {
      await _createCampaignSecurityTable(db);
    }

    if (oldVersion < 5) {
      await GurpsCatalogDatabase.createAndPopulate(db);
    }

    if (oldVersion < 6) {
      await db.execute('''
        ALTER TABLE characters
        ADD COLUMN startingMoney INTEGER NOT NULL DEFAULT 1000
      ''');

      await db.execute('''
        ALTER TABLE characters
        ADD COLUMN currentMoney INTEGER NOT NULL DEFAULT 1000
      ''');

      await _createCharacterSelectionTables(db);
    }
  }

  Future<int> insertCharacter(Character character) async {
    final db = await database;
    final data = character.toMap();
    data.remove('id');

    return db.insert('characters', data);
  }

  Future<List<Character>> getCharacters() async {
    final db = await database;

    final result = await db.query(
      'characters',
      orderBy: 'name COLLATE NOCASE',
    );

    return result.map((map) => Character.fromMap(map)).toList();
  }

  Future<List<Character>> getCharactersByCampaign(
    String campaignId,
  ) async {
    final db = await database;

    final result = await db.query(
      'characters',
      where: 'campaignId = ?',
      whereArgs: [campaignId],
      orderBy: 'name COLLATE NOCASE',
    );

    return result.map((map) => Character.fromMap(map)).toList();
  }

  Future<int> deleteCharacter(int id) async {
    final db = await database;

    final characters = await db.query(
      'characters',
      columns: ['characterId'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (characters.isEmpty) return 0;

    final characterId = characters.first['characterId'] as String;

    return db.transaction((txn) async {
      for (final table in selectionTables) {
        await txn.delete(
          table,
          where: 'characterId = ?',
          whereArgs: [characterId],
        );
      }

      return txn.delete(
        'characters',
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<int> updateCharacter(Character character) async {
    final db = await database;

    if (character.id == null) {
      throw ArgumentError(
        'O personagem precisa ter um ID para ser atualizado.',
      );
    }

    final data = character.toMap();
    data.remove('id');

    return db.update(
      'characters',
      data,
      where: 'id = ?',
      whereArgs: [character.id],
    );
  }

  // Consulta as escolhas de uma categoria para um personagem.
  Future<List<Map<String, Object?>>> getCharacterSelections({
    required String characterId,
    required String table,
  }) async {
    final db = await database;
    final validTable = _validateSelectionTable(table);

    return db.query(
      validTable,
      where: 'characterId = ?',
      whereArgs: [characterId],
      orderBy: 'id ASC',
    );
  }

  // Substitui todas as escolhas de uma categoria.
  Future<void> replaceCharacterSelections({
    required String characterId,
    required String table,
    required List<Map<String, Object?>> selections,
  }) async {
    final db = await database;
    final validTable = _validateSelectionTable(table);

    await db.transaction((txn) async {
      await txn.delete(
        validTable,
        where: 'characterId = ?',
        whereArgs: [characterId],
      );

      for (final selection in selections) {
        final data = Map<String, Object?>.from(selection);
        data.remove('id');
        data['characterId'] = characterId;

        await txn.insert(validTable, data);
      }
    });
  }

  // Salva as cinco categorias de uma vez.
  // Se uma delas falhar, nenhuma alteração será confirmada.
  Future<void> saveAllCharacterSelections({
    required String characterId,
    required List<Map<String, Object?>> advantages,
    required List<Map<String, Object?>> disadvantages,
    required List<Map<String, Object?>> skills,
    required List<Map<String, Object?>> spells,
    required List<Map<String, Object?>> equipment,
  }) async {
    final db = await database;

    final selections = <String, List<Map<String, Object?>>>{
      'character_advantages': advantages,
      'character_disadvantages': disadvantages,
      'character_skills': skills,
      'character_spells': spells,
      'character_equipment': equipment,
    };

    await db.transaction((txn) async {
      for (final entry in selections.entries) {
        final table = _validateSelectionTable(entry.key);

        await txn.delete(
          table,
          where: 'characterId = ?',
          whereArgs: [characterId],
        );

        for (final selection in entry.value) {
          final data = Map<String, Object?>.from(selection);
          data.remove('id');
          data['characterId'] = characterId;

          await txn.insert(table, data);
        }
      }
    });
  }
}
