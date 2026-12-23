
import 'package:sqflite/sqflite.dart';

import '../models/campaign.dart';
import '../models/campaign_membership.dart';
import 'character_database.dart';

class CampaignDatabase {
  // Instância única do banco de campanhas.
  static final CampaignDatabase instance = CampaignDatabase._init();

  CampaignDatabase._init();

  // Utiliza a mesma conexão SQLite dos personagens.
  Future<Database> get database async {
    return CharacterDatabase.instance.database;
  }

  // Cadastra uma campanha e o papel do usuário.
  Future<void> insertCampaign(
    Campaign campaign, {
    required CampaignRole role,
  }) async {
    final db = await database;

    await db.transaction((transaction) async {
      // Salva os dados da campanha.
      await transaction.insert(
        'campaigns',
        campaign.toMap(),
      );

      // Registra o papel do usuário neste aparelho.
      await transaction.insert(
        'campaign_memberships',
        CampaignMembership(
          campaignId: campaign.id,
          role: role,
        ).toMap(),
      );
    });
  }

  // Recupera todas as campanhas salvas.
  Future<List<Campaign>> getCampaigns() async {
    final db = await database;

    final result = await db.query(
      'campaigns',
      orderBy: 'name COLLATE NOCASE',
    );

    return result
        .map((map) => Campaign.fromMap(map))
        .toList();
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

    if (result.isEmpty) {
      return null;
    }

    return Campaign.fromMap(result.first);
  }

  // Recupera o papel do usuário em determinada campanha.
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

    if (result.isEmpty) {
      return null;
    }

    return CampaignMembership.fromMap(result.first);
  }

  // Altera o nome de uma campanha.
  Future<int> updateCampaign(Campaign campaign) async {
    final db = await database;

    return await db.update(
      'campaigns',
      campaign.toMap(),
      where: 'id = ?',
      whereArgs: [campaign.id],
    );
  }


  // Exclui uma campanha e todos os seus personagens.
  Future<void> deleteCampaign(String campaignId) async {
    final db = await database;

    await db.transaction((transaction) async {
      // Primeiro, exclui os personagens da campanha.
      await transaction.delete(
        'characters',
        where: 'campaignId = ?',
        whereArgs: [campaignId],
      );

      // Depois, exclui o vínculo local do usuário.
      await transaction.delete(
        'campaign_memberships',
        where: 'campaignId = ?',
        whereArgs: [campaignId],
      );

      // Por último, exclui a campanha.
      await transaction.delete(
        'campaigns',
        where: 'id = ?',
        whereArgs: [campaignId],
      );
    });
  }
}
