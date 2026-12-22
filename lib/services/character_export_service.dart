
import 'dart:convert';

import '../models/character.dart';

class CharacterExportService {
  static String exportToJson(Character character) {
    // Estrutura principal do arquivo JSON.
    final Map<String, dynamic> data = {
      'format': 'gurps_companion',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),

      // Informações do personagem.
      'character': {
        'name': character.name,

        'description': {
          'appearance': character.appearance,
          'history': character.history,
        },

        'attributes': {
          'strength': character.strength,
          'dexterity': character.dexterity,
          'intelligence': character.intelligence,
          'health': character.health,
        },

        'points': {
          'total': character.totalPoints,
          'spent': character.attributePointsSpent,
          'available': character.availablePoints,
        },
      },
    };

    // Converte a estrutura para JSON formatado.
    return const JsonEncoder.withIndent('  ').convert(data);
  }
}
