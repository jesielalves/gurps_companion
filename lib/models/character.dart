

import '../utils/id_generator.dart';

class Character {
  // ID numérico utilizado apenas no banco local.
  final int? id;

  // Identificador compartilhado entre aparelhos.
  final String characterId;

  // Identificador da campanha à qual pertence.
  // Temporariamente anulável durante a adaptação das telas.
  final String? campaignId;

  final String name;
  final String appearance;
  final String history;

  final int strength;
  final int dexterity;
  final int intelligence;
  final int health;

  final int totalPoints;

  Character({
    this.id,
    String? characterId,
    this.campaignId,
    required this.name,
    this.appearance = '',
    this.history = '',
    this.strength = 10,
    this.dexterity = 10,
    this.intelligence = 10,
    this.health = 10,
    this.totalPoints = 100,
  }) : characterId = characterId ?? generateUuid();

  // Calcula o custo de um atributo.
  static int calculateAttributeCost(int level) {
    if (level <= 10) {
      return (level - 10) * 10;
    }

    int cost = 0;

    for (int currentLevel = 11;
        currentLevel <= level;
        currentLevel++) {
      if (currentLevel <= 13) {
        cost += 10;
      } else if (currentLevel <= 15) {
        cost += 15;
      } else {
        cost += 20;
      }
    }

    return cost;
  }

  // Total de pontos gastos nos quatro atributos.
  int get attributePointsSpent =>
      calculateAttributeCost(strength) +
      calculateAttributeCost(dexterity) +
      calculateAttributeCost(intelligence) +
      calculateAttributeCost(health);

  // Pontos ainda disponíveis.
  int get availablePoints => totalPoints - attributePointsSpent;

  // Características derivadas.
  int get hitPoints => strength;

  int get fatiguePoints => health;

  double get basicSpeed => (dexterity + health) / 4;

  int get basicMove => basicSpeed.floor();

  // Converte o personagem para Map.
  Map<String, dynamic> toMap() => {
    'id': id,
    'characterId': characterId,
    'campaignId': campaignId,
    'name': name,
    'appearance': appearance,
    'history': history,
    'strength': strength,
    'dexterity': dexterity,
    'intelligence': intelligence,
    'health': health,
    'totalPoints': totalPoints,
  };

  // Reconstrói o personagem a partir de um Map.
  factory Character.fromMap(Map<String, dynamic> map) {
    return Character(
      id: map['id'] as int?,
      characterId: map['characterId'] as String,
      campaignId: map['campaignId'] as String?,
      name: map['name'] as String,
      appearance: map['appearance'] as String,
      history: map['history'] as String,
      strength: map['strength'] as int,
      dexterity: map['dexterity'] as int,
      intelligence: map['intelligence'] as int,
      health: map['health'] as int,
      totalPoints: map['totalPoints'] as int,
    );
  }
}
