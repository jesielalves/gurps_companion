import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/character.dart';
import '../utils/id_generator.dart';
import 'gurps_catalog_database.dart';

class CharacterDatabase {
  // Instância única do banco de dados.
  static final CharacterDatabase instance = CharacterDatabase._init();

  static Database? _database;

  CharacterDatabase._init();

  // Abre o banco ou utiliza a conexão existente.
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();

    return _database!;
  }

  // Inicializa o arquivo e verifica a versão do banco.
  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();

    final path = join(databasePath, 'gurps_companion.db');

    return await openDatabase(
      path,
      version: 5,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  // Cria a tabela de segurança das campanhas.
  Future<void> _createCampaignSecurityTable(Database db) async {
    await db.execute('''
      CREATE TABLE campaign_security (
        campaignId TEXT PRIMARY KEY,
        keyBundle TEXT NOT NULL
      )
    ''');
  }

  // Cria as tabelas em uma instalação nova.
  Future<void> _createDatabase(
    Database db,
    int version,
  ) async {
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
        campaignId TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX index_characters_campaign
      ON characters (campaignId)
    ''');

    await _createCampaignSecurityTable(db);

    // Cria e carrega o catálogo padrão GURPS 3ª edição.
    await GurpsCatalogDatabase.createAndPopulate(db);
  }

  // Atualiza bancos de versões anteriores.
  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      // Cria a tabela de campanhas.
      await db.execute('''
        CREATE TABLE campaigns (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          createdAt TEXT NOT NULL
        )
      ''');

      // Cria a tabela de vínculos locais.
      await db.execute('''
        CREATE TABLE campaign_memberships (
          campaignId TEXT PRIMARY KEY,
          role TEXT NOT NULL
        )
      ''');

      // Adiciona o vínculo à tabela de personagens.
      await db.execute('''
        ALTER TABLE characters
        ADD COLUMN campaignId TEXT
      ''');

      // Gera um identificador para a campanha pessoal.
      final campaignId = generateUuid();

      // Registra a campanha pessoal.
      await db.insert('campaigns', {
        'id': campaignId,
        'name': 'Campanha pessoal',
        'createdAt': DateTime.now().toIso8601String(),
      });

      // Define o usuário local como Mestre.
      await db.insert('campaign_memberships', {
        'campaignId': campaignId,
        'role': 'master',
      });

      // Vincula todas as fichas antigas à campanha pessoal.
      await db.update(
        'characters',
        {'campaignId': campaignId},
      );

      // Facilita futuras consultas por campanha.
      await db.execute('''
        CREATE INDEX index_characters_campaign
        ON characters (campaignId)
      ''');
    }

    if (oldVersion < 3) {
      // Adiciona a nova coluna aos personagens existentes.
      await db.execute('''
        ALTER TABLE characters
        ADD COLUMN characterId TEXT
      ''');

      // Recupera os personagens que já estavam salvos.
      final characters = await db.query(
        'characters',
        columns: ['id'],
      );

      // Cria um identificador único para cada personagem antigo.
      for (final character in characters) {
        final localId = character['id'] as int;

        await db.update(
          'characters',
          {'characterId': generateUuid()},
          where: 'id = ?',
          whereArgs: [localId],
        );
      }

      // Impede que dois personagens tenham o mesmo identificador.
      await db.execute('''
        CREATE UNIQUE INDEX index_characters_character_id
        ON characters (characterId)
      ''');
    }

    if (oldVersion < 4) {
      // Cria a tabela que armazenará os dados criptográficos.
      await _createCampaignSecurityTable(db);
    }

    if (oldVersion < 5) {
      // Cria e carrega o catálogo padrão.
      await GurpsCatalogDatabase.createAndPopulate(db);
    }
  }

  // Salva um personagem.
  Future<int> insertCharacter(Character character) async {
    final db = await database;

    final data = character.toMap();

    data.remove('id');

    return await db.insert('characters', data);
  }

  // Recupera todos os personagens.
  Future<List<Character>> getCharacters() async {
    final db = await database;

    final result = await db.query(
      'characters',
      orderBy: 'name COLLATE NOCASE',
    );

    return result.map((map) => Character.fromMap(map)).toList();
  }

  // Recupera os personagens de uma campanha específica.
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

  // Exclui um personagem pelo ID.
  Future<int> deleteCharacter(int id) async {
    final db = await database;

    return await db.delete(
      'characters',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Atualiza um personagem existente.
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