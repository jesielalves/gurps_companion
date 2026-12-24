import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../models/campaign.dart';
import '../models/campaign_membership.dart';
import 'character_database.dart';

class CampaignDatabase {
  static final CampaignDatabase instance = CampaignDatabase._init();

  CampaignDatabase._init();

  Future<Database> get database async {
    return CharacterDatabase.instance.database;
  }

  // Salva uma campanha, seu vínculo e seus dados de segurança.
  Future<void> insertCampaign(
    Campaign campaign, {
    required CampaignRole role,
    required Map<String, dynamic> keyBundle,
  }) async {
    final db = await database;

    await db.transaction((transaction) async {
      // 1. Salva os dados básicos da campanha.
      await transaction.insert(
        'campaigns',
        campaign.toMap(),
      );

      // 2. Registra a função local do usuário.
      await transaction.insert(
        'campaign_memberships',
        CampaignMembership(
          campaignId: campaign.id,
          role: role,
        ).toMap(),
      );

      // 3. Salva os dados criptográficos.
      await transaction.insert(
        'campaign_security',
        {
          'campaignId': campaign.id,
          'keyBundle': jsonEncode(keyBundle),
        },
      );
    });
  }

  // Importa uma campanha e registra o usuário como jogador.
  Future<void> importCampaign({
    required Campaign campaign,
    required Map<String, dynamic> keyBundle,
  }) async {
    final db = await database;

    await db.transaction((transaction) async {
      // 1. Verifica se a campanha já existe neste aparelho.
      final existingCampaign = await transaction.query(
        'campaigns',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [campaign.id],
        limit: 1,
      );

      if (existingCampaign.isNotEmpty) {
        throw StateError(
          'Esta campanha já está cadastrada neste aparelho.',
        );
      }

      // 2. Salva os dados básicos da campanha.
      await transaction.insert(
        'campaigns',
        campaign.toMap(),
      );

      // 3. Registra o usuário como jogador.
      await transaction.insert(
        'campaign_memberships',
        CampaignMembership(
          campaignId: campaign.id,
          role: CampaignRole.player,
        ).toMap(),
      );

      // 4. Salva os dados criptográficos.
      await transaction.insert(
        'campaign_security',
        {
          'campaignId': campaign.id,
          'keyBundle': jsonEncode(keyBundle),
        },
      );
    });
  }

  // Recupera todas as campanhas.
  Future<List<Campaign>> getCampaigns() async {
    final db = await database;

    final result = await db.query(
      'campaigns',
      orderBy: 'name COLLATE NOCASE',
    );

    return result.map((map) => Campaign.fromMap(map)).toList();
  }

  // Recupera uma campanha pelo identificador.
  Future<Campaign?> getCampaignById(String id) async {
    final db = await database;

    final result = await db.query(
      'campaigns',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return Campaign.fromMap(result.first);
  }

  // Recupera o vínculo local do usuário com uma campanha.
  Future<CampaignMembership?> getMembership(
    String campaignId,
  ) async {
    final db = await database;

    final result = await db.query(
      'campaign_memberships',
      where: 'campaignId = ?',
      whereArgs: [campaignId],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return CampaignMembership.fromMap(result.first);
  }

  // Recupera os dados criptográficos de uma campanha.
  //
  // Retorna null quando a campanha ainda não possui
  // uma configuração de segurança.
  Future<Map<String, dynamic>?> getCampaignKeyBundle(
    String campaignId,
  ) async {
    final db = await database;

    final result = await db.query(
      'campaign_security',
      columns: ['keyBundle'],
      where: 'campaignId = ?',
      whereArgs: [campaignId],
      limit: 1,
    );

    if (result.isEmpty) return null;

    final storedData = result.first['keyBundle'];

    if (storedData is! String) {
      throw const FormatException(
        'Os dados de segurança da campanha são inválidos.',
      );
    }

    final decoded = jsonDecode(storedData);

    if (decoded is! Map) {
      throw const FormatException(
        'O conjunto de chaves da campanha é inválido.',
      );
    }

    return Map<String, dynamic>.from(decoded);
  }

  // Atualiza os dados básicos de uma campanha.
  Future<int> updateCampaign(Campaign campaign) async {
    final db = await database;

    return await db.update(
      'campaigns',
      campaign.toMap(),
      where: 'id = ?',
      whereArgs: [campaign.id],
    );
  }

  // Exclui campanha, personagens, vínculo e dados de segurança.
  Future<void> deleteCampaign(String campaignId) async {
    final db = await database;

    await db.transaction((transaction) async {
      await transaction.delete(
        'characters',
        where: 'campaignId = ?',
        whereArgs: [campaignId],
      );

      await transaction.delete(
        'campaign_security',
        where: 'campaignId = ?',
        whereArgs: [campaignId],
      );

      await transaction.delete(
        'campaign_memberships',
        where: 'campaignId = ?',
        whereArgs: [campaignId],
      );

      await transaction.delete(
        'campaigns',
        where: 'id = ?',
        whereArgs: [campaignId],
      );
    });
  }
}