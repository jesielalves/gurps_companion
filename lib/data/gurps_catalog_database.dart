
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

class GurpsCatalogDatabase {
  static const String _assetPath =
      'assets/data/gurps_3e_catalog.json';

  // Cria as tabelas e carrega os dados iniciais.
  static Future<void> createAndPopulate(Database db) async {
    await _createTables(db);
    await _populateTables(db);
  }

  // ============================================================
  // CRIAÇÃO DAS TABELAS
  // ============================================================

  static Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE gurps_advantages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        point_cost TEXT NOT NULL,
        type TEXT NOT NULL,
        description TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE gurps_disadvantages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        point_cost TEXT NOT NULL,
        type TEXT NOT NULL,
        description TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE gurps_skills (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        attribute_type TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        default_value TEXT NOT NULL,
        description TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE gurps_spells (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        spell_class TEXT NOT NULL,
        college TEXT NOT NULL,
        casting_time TEXT NOT NULL,
        duration TEXT NOT NULL,
        energy_cost TEXT NOT NULL,
        prerequisites TEXT NOT NULL,
        description TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE gurps_weapons (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        damage_type TEXT NOT NULL,
        basic_damage TEXT NOT NULL,
        range TEXT NOT NULL,
        cost TEXT NOT NULL,
        weight TEXT NOT NULL,
        min_strength TEXT NOT NULL,
        notes TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE gurps_armor_shields (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        tech_level TEXT NOT NULL,
        defense_bonus TEXT NOT NULL,
        damage_resistance TEXT NOT NULL,
        cost TEXT NOT NULL,
        weight TEXT NOT NULL,
        notes TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE gurps_general_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        tech_level TEXT NOT NULL,
        cost TEXT NOT NULL,
        weight TEXT NOT NULL,
        description TEXT NOT NULL
      )
    ''');

    // Índices para agilizar pesquisas por nome.
    await db.execute('''
      CREATE INDEX index_gurps_advantages_name
      ON gurps_advantages (name)
    ''');

    await db.execute('''
      CREATE INDEX index_gurps_disadvantages_name
      ON gurps_disadvantages (name)
    ''');

    await db.execute('''
      CREATE INDEX index_gurps_skills_name
      ON gurps_skills (name)
    ''');

    await db.execute('''
      CREATE INDEX index_gurps_spells_name
      ON gurps_spells (name)
    ''');

    await db.execute('''
      CREATE INDEX index_gurps_weapons_name
      ON gurps_weapons (name)
    ''');

    await db.execute('''
      CREATE INDEX index_gurps_armor_shields_name
      ON gurps_armor_shields (name)
    ''');

    await db.execute('''
      CREATE INDEX index_gurps_general_items_name
      ON gurps_general_items (name)
    ''');
  }

  // ============================================================
  // IMPORTAÇÃO DO JSON
  // ============================================================

  static Future<void> _populateTables(Database db) async {
    final jsonString = await rootBundle.loadString(_assetPath);

    final Map<String, dynamic> catalog =
        jsonDecode(jsonString) as Map<String, dynamic>;

    final batch = db.batch();

    _addRecords(
      batch,
      catalog['advantages'],
      'gurps_advantages',
      (item) => {
        'name': item['Vantagem'],
        'point_cost': item['Custo (Pontos)'],
        'type': item['Tipo'],
        'description': item['Descrição / Efeitos'],
      },
    );

    _addRecords(
      batch,
      catalog['disadvantages'],
      'gurps_disadvantages',
      (item) => {
        'name': item['Desvantagem'],
        'point_cost': item['Custo (Pontos)'],
        'type': item['Tipo'],
        'description': item['Descrição / Efeitos'],
      },
    );

    _addRecords(
      batch,
      catalog['skills'],
      'gurps_skills',
      (item) => {
        'name': item['Perícia'],
        'attribute_type': item['Tipo / Atributo'],
        'difficulty': item['Dificuldade'],
        'default_value': item['Pré-definido (Default)'],
        'description': item['Descrição / Uso'],
      },
    );

    _addRecords(
      batch,
      catalog['spells'],
      'gurps_spells',
      (item) => {
        'name': item['Nome da Mágica'],
        'spell_class': item['Classe'],
        'college': item['Escola / Colégio'],
        'casting_time': item['Tempo de Operação'],
        'duration': item['Duração'],
        'energy_cost': item['Custo de Energia'],
        'prerequisites': item['Pré-requisitos'],
        'description': item['Descrição / Efeitos'],
      },
    );

    _addRecords(
      batch,
      catalog['weapons'],
      'gurps_weapons',
      (item) => {
        'name': item['Arma'],
        'category': item['Categoria'],
        'damage_type': item['Tipo Dano'],
        'basic_damage': item['Dano Básico'],
        'range': item['Alcance'],
        'cost': item['Custo (\$)'],
        'weight': item['Peso (kg)'],
        'min_strength': item['ST Mín'],
        'notes': item['Observações'],
      },
    );

    _addRecords(
      batch,
      catalog['armor_shields'],
      'gurps_armor_shields',
      (item) => {
        'name': item['Item'],
        'category': item['Categoria'],
        'tech_level': item['NT'],
        'defense_bonus': item['DP'],
        'damage_resistance': item['RD'],
        'cost': item['Custo (\$)'],
        'weight': item['Peso (kg)'],
        'notes': item['Observações'],
      },
    );

    _addRecords(
      batch,
      catalog['general_items'],
      'gurps_general_items',
      (item) => {
        'name': item['Item'],
        'category': item['Categoria'],
        'tech_level': item['NT'],
        'cost': item['Custo (\$)'],
        'weight': item['Peso (kg)'],
        'description': item['Descrição / Uso'],
      },
    );

    await batch.commit(noResult: true);
  }

  static void _addRecords(
    Batch batch,
    dynamic records,
    String table,
    Map<String, Object?> Function(Map<String, dynamic>) mapper,
  ) {
    if (records is! List) {
      throw FormatException(
        'A categoria "$table" não foi encontrada no catálogo.',
      );
    }

    for (final record in records) {
      if (record is! Map) {
        throw FormatException(
          'Registro inválido encontrado em "$table".',
        );
      }

      final item = Map<String, dynamic>.from(record);

      batch.insert(
        table,
        mapper(item),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    }
  }

  // ============================================================
  // MÉTODO INTERNO DE CONSULTA
  // ============================================================

  static Future<List<Map<String, Object?>>> _getRecords(
    Database db,
    String table, {
    String? search,
    required List<String> searchColumns,
  }) async {
    final normalizedSearch = search?.trim();

    String? where;
    List<Object?>? whereArgs;

    if (normalizedSearch != null &&
        normalizedSearch.isNotEmpty) {
      where = searchColumns
          .map((column) => '$column LIKE ?')
          .join(' OR ');

      whereArgs = searchColumns
          .map((column) => '%$normalizedSearch%')
          .toList();
    }

    return await db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: 'name COLLATE NOCASE',
    );
  }

  // ============================================================
  // CONSULTAS PÚBLICAS
  // ============================================================

  // Vantagens.
  static Future<List<Map<String, Object?>>> getAdvantages(
    Database db, {
    String? search,
  }) {
    return _getRecords(
      db,
      'gurps_advantages',
      search: search,
      searchColumns: [
        'name',
        'type',
        'description',
        'point_cost',
      ],
    );
  }

  // Desvantagens.
  static Future<List<Map<String, Object?>>> getDisadvantages(
    Database db, {
    String? search,
  }) {
    return _getRecords(
      db,
      'gurps_disadvantages',
      search: search,
      searchColumns: [
        'name',
        'type',
        'description',
        'point_cost',
      ],
    );
  }

  // Perícias.
  static Future<List<Map<String, Object?>>> getSkills(
    Database db, {
    String? search,
  }) {
    return _getRecords(
      db,
      'gurps_skills',
      search: search,
      searchColumns: [
        'name',
        'attribute_type',
        'difficulty',
        'default_value',
        'description',
      ],
    );
  }

  // Magias.
  static Future<List<Map<String, Object?>>> getSpells(
    Database db, {
    String? search,
  }) {
    return _getRecords(
      db,
      'gurps_spells',
      search: search,
      searchColumns: [
        'name',
        'spell_class',
        'college',
        'casting_time',
        'duration',
        'energy_cost',
        'prerequisites',
        'description',
      ],
    );
  }

  // Armas.
  static Future<List<Map<String, Object?>>> getWeapons(
    Database db, {
    String? search,
  }) {
    return _getRecords(
      db,
      'gurps_weapons',
      search: search,
      searchColumns: [
        'name',
        'category',
        'damage_type',
        'basic_damage',
        'range',
        'cost',
        'weight',
        'min_strength',
        'notes',
      ],
    );
  }

  // Armaduras e escudos.
  static Future<List<Map<String, Object?>>> getArmorShields(
    Database db, {
    String? search,
  }) {
    return _getRecords(
      db,
      'gurps_armor_shields',
      search: search,
      searchColumns: [
        'name',
        'category',
        'tech_level',
        'defense_bonus',
        'damage_resistance',
        'cost',
        'weight',
        'notes',
      ],
    );
  }

  // Itens gerais.
  static Future<List<Map<String, Object?>>> getGeneralItems(
    Database db, {
    String? search,
  }) {
    return _getRecords(
      db,
      'gurps_general_items',
      search: search,
      searchColumns: [
        'name',
        'category',
        'tech_level',
        'cost',
        'weight',
        'description',
      ],
    );
  }
}
