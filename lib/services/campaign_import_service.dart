
import 'dart:convert';

import '../models/campaign.dart';

class ImportedCampaign {
  final Campaign campaign;
  final Map<String, dynamic> keyBundle;

  ImportedCampaign({
    required this.campaign,
    required this.keyBundle,
  });
}

class CampaignImportService {
  // Lê, valida e interpreta o JSON de uma campanha.
  static ImportedCampaign importFromJson(String jsonContent) {
    final decoded = jsonDecode(jsonContent);

    if (decoded is! Map) {
      throw const FormatException(
        'O arquivo não contém um objeto JSON válido.',
      );
    }

    final data = Map<String, dynamic>.from(decoded);

    // 1. Confere o formato do arquivo.
    if (data['format'] != 'gurps_companion_campaign') {
      throw const FormatException(
        'O arquivo não é uma campanha do GURPS Companion.',
      );
    }

    // 2. Confere a versão do formato.
    if (data['schemaVersion'] != 1) {
      throw const FormatException(
        'Versão do arquivo incompatível.',
      );
    }

    // 3. Recupera os dados da campanha.
    final campaignData = data['campaign'];

    if (campaignData is! Map) {
      throw const FormatException(
        'Os dados da campanha estão ausentes ou inválidos.',
      );
    }

    final campaign = Campaign.fromMap(
      Map<String, dynamic>.from(campaignData),
    );

    if (campaign.id.trim().isEmpty ||
        campaign.name.trim().isEmpty) {
      throw const FormatException(
        'O identificador ou nome da campanha é inválido.',
      );
    }

    // 4. Recupera os dados de segurança.
    final securityData = data['security'];

    if (securityData is! Map) {
      throw const FormatException(
        'Os dados de segurança da campanha estão ausentes.',
      );
    }

    final keyBundle = Map<String, dynamic>.from(securityData);

    // 5. Valida os campos criptográficos obrigatórios.
    if (keyBundle['formatVersion'] != 1 ||
        keyBundle['kdf'] != 'Argon2id' ||
        keyBundle['encryption'] != 'AES-256-GCM' ||
        keyBundle['signature'] != 'Ed25519') {
      throw const FormatException(
        'Formato de segurança incompatível.',
      );
    }

    const requiredStringFields = [
      'salt',
      'nonce',
      'publicKey',
      'encryptedPrivateKey',
      'mac',
    ];

    for (final field in requiredStringFields) {
      final value = keyBundle[field];

      if (value is! String || value.isEmpty) {
        throw FormatException(
          'Campo criptográfico inválido: $field',
        );
      }
    }

    const requiredIntegerFields = [
      'memory',
      'iterations',
      'parallelism',
    ];

    for (final field in requiredIntegerFields) {
      if (keyBundle[field] is! int) {
        throw FormatException(
          'Parâmetro criptográfico inválido: $field',
        );
      }
    }

    // 6. Retorna os dados interpretados.
    return ImportedCampaign(
      campaign: campaign,
      keyBundle: keyBundle,
    );
  }
}
