
class Character {
  // Identificação
  final String name;

  // Informações descritivas
  final String appearance;
  final String history;

  // Atributos básicos
  final int strength;     // Força - ST
  final int dexterity;    // Destreza - DX
  final int intelligence; // Inteligência - IQ
  final int health;       // Vitalidade - HT

  // Pontuação
  final int totalPoints;

  Character({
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


  // Pontos disponíveis para gastar
  int get availablePoints {
    return totalPoints - attributePointsSpent;
  }

  // Valores derivados automaticamente

  int get hitPoints => strength;

  int get fatiguePoints => health;

  double get basicSpeed => (dexterity + health) / 4;

  int get basicMove => basicSpeed.floor();
}
