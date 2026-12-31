import '../utils/id_generator.dart';

class Character {
  final int? id;
  final String characterId;
  final String? campaignId;

  final String name;
  final String appearance;
  final String history;

  final int strength;
  final int dexterity;
  final int intelligence;
  final int health;

  final int totalPoints;

  // Controle financeiro.
  final int startingMoney;
  final int currentMoney;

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
    this.startingMoney = 1000,
    this.currentMoney = 1000,
  }) : characterId = characterId ?? generateUuid();

  static int calculateAttributeCost(int level) {
    if (level <= 10) {
      return (level - 10) * 10;
    }

    var cost = 0;

    for (var currentLevel = 11;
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

  int get attributePointsSpent =>
      calculateAttributeCost(strength) +
      calculateAttributeCost(dexterity) +
      calculateAttributeCost(intelligence) +
      calculateAttributeCost(health);

  int get availablePoints =>
      totalPoints - attributePointsSpent;

  int get hitPoints => strength;

  int get fatiguePoints => health;

  double get basicSpeed => (dexterity + health) / 4;

  int get basicMove => basicSpeed.floor();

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
        'startingMoney': startingMoney,
        'currentMoney': currentMoney,
      };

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
      startingMoney: map['startingMoney'] as int? ?? 1000,
      currentMoney: map['currentMoney'] as int? ?? 1000,
    );
  }
}