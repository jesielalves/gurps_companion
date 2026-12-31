import '../models/gurps_catalog_models.dart';
import 'character_database.dart';
import 'gurps_catalog_database.dart';

class GurpsCatalogRepository {
  GurpsCatalogRepository._();

  static final GurpsCatalogRepository instance =
      GurpsCatalogRepository._();

  // Retorna as vantagens cadastradas.
  Future<List<GurpsAdvantage>> getAdvantages({
    String? search,
  }) async {
    final db = await CharacterDatabase.instance.database;

    final records = await GurpsCatalogDatabase.getAdvantages(
      db,
      search: search,
    );

    return records
        .map((record) => GurpsAdvantage.fromMap(record))
        .toList();
  }

  // Retorna as desvantagens cadastradas.
  Future<List<GurpsDisadvantage>> getDisadvantages({
    String? search,
  }) async {
    final db = await CharacterDatabase.instance.database;

    final records = await GurpsCatalogDatabase.getDisadvantages(
      db,
      search: search,
    );

    return records
        .map((record) => GurpsDisadvantage.fromMap(record))
        .toList();
  }

  // Retorna as perícias cadastradas.
  Future<List<GurpsSkill>> getSkills({
    String? search,
  }) async {
    final db = await CharacterDatabase.instance.database;

    final records = await GurpsCatalogDatabase.getSkills(
      db,
      search: search,
    );

    return records
        .map((record) => GurpsSkill.fromMap(record))
        .toList();
  }

  // Retorna as magias cadastradas.
  Future<List<GurpsSpell>> getSpells({
    String? search,
  }) async {
    final db = await CharacterDatabase.instance.database;

    final records = await GurpsCatalogDatabase.getSpells(
      db,
      search: search,
    );

    return records
        .map((record) => GurpsSpell.fromMap(record))
        .toList();
  }

  // Retorna as armas cadastradas.
  Future<List<GurpsWeapon>> getWeapons({
    String? search,
  }) async {
    final db = await CharacterDatabase.instance.database;

    final records = await GurpsCatalogDatabase.getWeapons(
      db,
      search: search,
    );

    return records
        .map((record) => GurpsWeapon.fromMap(record))
        .toList();
  }

  // Retorna as armaduras e os escudos cadastrados.
  Future<List<GurpsArmorShield>> getArmorShields({
    String? search,
  }) async {
    final db = await CharacterDatabase.instance.database;

    final records = await GurpsCatalogDatabase.getArmorShields(
      db,
      search: search,
    );

    return records
        .map((record) => GurpsArmorShield.fromMap(record))
        .toList();
  }

  // Retorna os itens gerais cadastrados.
  Future<List<GurpsGeneralItem>> getGeneralItems({
    String? search,
  }) async {
    final db = await CharacterDatabase.instance.database;

    final records = await GurpsCatalogDatabase.getGeneralItems(
      db,
      search: search,
    );

    return records
        .map((record) => GurpsGeneralItem.fromMap(record))
        .toList();
  }
}