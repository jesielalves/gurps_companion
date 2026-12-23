
import 'dart:convert';

import '../models/character.dart';

class CharacterImportService {
  static Character importFromJson(String jsonContent) {
    // Converte o texto JSON em uma estrutura de dados Dart.
    final dynamic decodedData = jsonDecode(jsonContent);

    // Verifica se o conteúdo principal é um objeto.
    if (decodedData is! Map<String, dynamic>) {
      throw const FormatException(
        'O arquivo não possui uma estrutura válida.',
      );
    }

    // Verifica se o arquivo pertence ao GURPS Companion.
    if (decodedData['format'] != 'gurps_companion') {
      throw const FormatException(
        'Este arquivo não pertence ao GURPS Companion.',
      );
    }

    // Verifica a versão da estrutura.
    if (decodedData['schemaVersion'] != 1) {
      throw const FormatException(
        'Versão do arquivo não suportada.',
      );
    }

    // Obtém os dados do personagem.
    final characterData = decodedData['character'];

    if (characterData is! Map<String, dynamic>) {
      throw const FormatException(
        'Os dados do personagem estão ausentes ou inválidos.',
      );
    }

    final description = characterData['description'];
    final attributes = characterData['attributes'];
    final points = characterData['points'];

    if (description is! Map<String, dynamic> ||
        attributes is! Map<String, dynamic> ||
        points is! Map<String, dynamic>) {
      throw const FormatException(
        'Existem informações obrigatórias ausentes no arquivo.',
      );
    }

    // Verifica os tipos dos dados.
    final name = characterData['name'];
    final appearance = description['appearance'];
    final history = description['history'];

    final strength = attributes['strength'];
    final dexterity = attributes['dexterity'];
    final intelligence = attributes['intelligence'];
    final health = attributes['health'];
    final totalPoints = points['total'];

    if (name is! String ||
        appearance is! String ||
        history is! String ||
        strength is! int ||
        dexterity is! int ||
        intelligence is! int ||
        health is! int ||
        totalPoints is! int) {
      throw const FormatException(
        'Existem dados com tipos inválidos no arquivo.',
      );
    }

    // Verifica valores básicos.
    if (name.trim().isEmpty ||
        totalPoints < 0 ||
        strength < 1 ||
        dexterity < 1 ||
        intelligence < 1 ||
        health < 1) {
      throw const FormatException(
        'O personagem possui valores inválidos.',
      );
    }

    // Cria o personagem sem reutilizar o ID do banco original.
    final character = Character(
      name: name,
      appearance: appearance,
      history: history,
      strength: strength,
      dexterity: dexterity,
      intelligence: intelligence,
      health: health,
      totalPoints: totalPoints,
    );

    // Impede a importação de uma ficha com saldo negativo.
    if (character.availablePoints < 0) {
      throw const FormatException(
        'O personagem gastou mais pontos do que possui.',
      );
    }

    return character;
  }
}
