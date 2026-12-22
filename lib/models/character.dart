
class Character {
  // Identificação
  final int? id;
  final String name;

  // Informações descritivas
  final String appearance;
  final String history;

  // Atributos básicos
  final int strength;
  final int dexterity;
  final int intelligence;
  final int health;

  // Pontuação
  final int totalPoints;

  Character({
    this.id,
    required this.name,
    this.appearance = '',
    this.history = '',
    this.strength = 10,
    this.dexterity = 10,
    this.intelligence = 10,
    this.health = 10,
    this.totalPoints = 100,
  });

  // Calcula o custo de um atributo individual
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

  // Custo total dos quatro atributos
  int get attributePointsSpent {
    return calculateAttributeCost(strength) +
        calculateAttributeCost(dexterity) +
        calculateAttributeCost(intelligence) +
        calculateAttributeCost(health);
  }

  // Pontos disponíveis
  int get availablePoints {
    return totalPoints - attributePointsSpent;
  }

  // Valores derivados
  int get hitPoints => health;

  int get fatiguePoints => strength;

  double get basicSpeed => (dexterity + health) / 4;

  int get basicMove => basicSpeed.floor();

  // Converte o personagem em um mapa de dados
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'appearance': appearance,
      'history': history,
      'strength': strength,
      'dexterity': dexterity,
      'intelligence': intelligence,
      'health': health,
      'totalPoints': totalPoints,
    };
  }

  // Reconstrói um personagem a partir de um mapa
  factory Character.fromMap(Map<String, dynamic> map) {
    return Character(
      id: map['id'] as int?,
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