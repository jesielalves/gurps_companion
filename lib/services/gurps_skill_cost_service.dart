class GurpsSkillCostService {
  GurpsSkillCostService._();

  // Custos em meios-pontos: 1 representa 0,5 ponto.
  static const Map<String, _SkillCostTable> _physicalTables = {
    'easy': _SkillCostTable(-1, [1, 2, 4, 8, 16, 32, 48], 16),
    'average': _SkillCostTable(-2, [1, 2, 4, 8, 16, 32, 48, 64], 16),
    'hard': _SkillCostTable(-3, [1, 2, 4, 8, 16, 32, 48, 64, 80], 16),
  };

  static const Map<String, _SkillCostTable> _mentalTables = {
    'easy': _SkillCostTable(-1, [1, 2, 4, 8, 12, 16, 20], 4),
    'average': _SkillCostTable(-2, [1, 2, 4, 8, 12, 16, 20, 24], 4),
    'hard': _SkillCostTable(-3, [1, 2, 4, 8, 12, 16, 20, 24, 28], 4),
    'very hard': _SkillCostTable(
      -4,
      [1, 2, 4, 8, 16, 24, 32, 40, 48, 56],
      8,
    ),
  };

  static String _normalize(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('â', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('ú', 'u');
  }

  static String normalizeDifficulty(String value) {
    final normalized = _normalize(value);

    if (normalized.contains('very hard') ||
        normalized.contains('muito dificil')) {
      return 'very hard';
    }
    if (normalized.contains('hard') || normalized.contains('dificil')) {
      return 'hard';
    }
    if (normalized.contains('average') ||
        normalized.contains('medio') ||
        normalized.contains('media')) {
      return 'average';
    }
    if (normalized.contains('easy') || normalized.contains('facil')) {
      return 'easy';
    }

    throw ArgumentError('Dificuldade não reconhecida: $value');
  }

  static String normalizeAttributeType(String value) {
    final normalized = _normalize(value);

    if (RegExp(r'(^|[^a-z])st([^a-z]|$)').hasMatch(normalized) ||
        normalized.contains('forca') ||
        normalized.contains('strength')) {
      return 'ST';
    }
    if (RegExp(r'(^|[^a-z])dx([^a-z]|$)').hasMatch(normalized) ||
        normalized.contains('destreza') ||
        normalized.contains('dexterity')) {
      return 'DX';
    }
    if (RegExp(r'(^|[^a-z])iq([^a-z]|$)').hasMatch(normalized) ||
        normalized.contains('inteligencia') ||
        normalized.contains('intelligence')) {
      return 'IQ';
    }
    if (RegExp(r'(^|[^a-z])ht([^a-z]|$)').hasMatch(normalized) ||
        normalized.contains('vitalidade') ||
        normalized.contains('health')) {
      return 'HT';
    }
    if (normalized.contains('physical') || normalized.contains('fisic')) {
      return 'DX';
    }
    if (normalized.contains('mental')) {
      return 'IQ';
    }

    throw ArgumentError('Atributo controlador não reconhecido: $value');
  }

  static double calculateCost({
    required String attributeType,
    required String difficulty,
    required int attributeLevel,
    required int targetLevel,
  }) {
    final attribute = normalizeAttributeType(attributeType);
    final normalizedDifficulty = normalizeDifficulty(difficulty);
    final isPhysical =
        attribute == 'ST' || attribute == 'DX' || attribute == 'HT';

    final table = (isPhysical ? _physicalTables : _mentalTables)
        [normalizedDifficulty];

    if (table == null) {
      throw ArgumentError(
        'A combinação de atributo e dificuldade não é válida.',
      );
    }

    final relativeLevel = targetLevel - attributeLevel;
    final halfPoints = _costInHalfPoints(table, relativeLevel);

    if (halfPoints == null) {
      throw ArgumentError(
        'O nível escolhido não está disponível para essa perícia.',
      );
    }

    return halfPoints / 2.0;
  }

  static double calculateSpellCost({
    required String difficulty,
    required int intelligence,
    required int magery,
    required int targetLevel,
  }) {
    final normalizedDifficulty = normalizeDifficulty(difficulty);

    if (normalizedDifficulty != 'hard' &&
        normalizedDifficulty != 'very hard') {
      throw ArgumentError(
        'Magias devem ser classificadas como Hard ou Very Hard.',
      );
    }

    final effectiveIQ = intelligence + magery;
    final cost = calculateCost(
      attributeType: 'IQ',
      difficulty: normalizedDifficulty,
      attributeLevel: effectiveIQ,
      targetLevel: targetLevel,
    );

    final minimumCost =
        normalizedDifficulty == 'very hard' ? 2.0 : 1.0;

    if (cost < minimumCost) {
      throw ArgumentError(
        'Essa magia exige pelo menos '
        '${formatPoints(minimumCost)} pontos.',
      );
    }

    return cost;
  }

  static int? _costInHalfPoints(
    _SkillCostTable table,
    int relativeLevel,
  ) {
    final index = relativeLevel - table.firstRelativeLevel;
    if (index < 0) return null;

    if (index < table.costs.length) {
      return table.costs[index];
    }

    final extraLevels = index - table.costs.length + 1;
    return table.costs.last + extraLevels * table.extraPerLevel;
  }

  static int? calculateLevel({
    required String attributeType,
    required String difficulty,
    required int attributeLevel,
    required double points,
  }) {
    if (points <= 0) return null;

    int? highestAffordable;

    for (var relativeLevel = -4; relativeLevel <= 100; relativeLevel++) {
      final targetLevel = attributeLevel + relativeLevel;

      try {
        final cost = calculateCost(
          attributeType: attributeType,
          difficulty: difficulty,
          attributeLevel: attributeLevel,
          targetLevel: targetLevel,
        );

        if (cost <= points) {
          highestAffordable = targetLevel;
        } else if (highestAffordable != null) {
          break;
        }
      } on ArgumentError {
        // Níveis abaixo do primeiro nível comprável são ignorados.
      }
    }

    return highestAffordable;
  }

  static String describeLevel({
    required int targetLevel,
    required int attributeLevel,
    required String attributeName,
  }) {
    final difference = targetLevel - attributeLevel;
    if (difference == 0) return '$attributeName ($targetLevel)';

    final sign = difference > 0 ? '+' : '';
    return '$attributeName$sign$difference ($targetLevel)';
  }

  static String formatPoints(num points) {
    final value = points.toDouble();
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1).replaceAll('.', ',');
  }
}

class _SkillCostTable {
  final int firstRelativeLevel;
  final List<int> costs;
  final int extraPerLevel;

  const _SkillCostTable(
    this.firstRelativeLevel,
    this.costs,
    this.extraPerLevel,
  );
}
