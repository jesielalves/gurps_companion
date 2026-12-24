
import 'dart:convert';

import '../models/campaign.dart';

class CampaignExportService {
  // Converte os dados da campanha em JSON.
  static String exportToJson({
    required Campaign campaign,
    required Map<String, dynamic> keyBundle,
  }) {
    final exportData = {
      'format': 'gurps_companion_campaign',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),

      // Informações básicas da campanha.
      'campaign': campaign.toMap(),

      // Dados criptográficos, incluindo a chave privada protegida.
      'security': keyBundle,
    };

    return const JsonEncoder.withIndent('  ').convert(exportData);
  }
}
