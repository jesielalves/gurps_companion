class GurpsAdvantage {
  final int id;
  final String name;
  final String pointCost;
  final String type;
  final String description;

  const GurpsAdvantage({
    required this.id,
    required this.name,
    required this.pointCost,
    required this.type,
    required this.description,
  });

  factory GurpsAdvantage.fromMap(Map<String, Object?> map) {
    return GurpsAdvantage(
      id: map['id'] as int,
      name: map['name'] as String,
      pointCost: map['point_cost'] as String,
      type: map['type'] as String,
      description: map['description'] as String,
    );
  }
}

class GurpsDisadvantage {
  final int id;
  final String name;
  final String pointCost;
  final String type;
  final String description;

  const GurpsDisadvantage({
    required this.id,
    required this.name,
    required this.pointCost,
    required this.type,
    required this.description,
  });

  factory GurpsDisadvantage.fromMap(Map<String, Object?> map) {
    return GurpsDisadvantage(
      id: map['id'] as int,
      name: map['name'] as String,
      pointCost: map['point_cost'] as String,
      type: map['type'] as String,
      description: map['description'] as String,
    );
  }
}

class GurpsSkill {
  final int id;
  final String name;
  final String attributeType;
  final String difficulty;
  final String defaultValue;
  final String description;

  const GurpsSkill({
    required this.id,
    required this.name,
    required this.attributeType,
    required this.difficulty,
    required this.defaultValue,
    required this.description,
  });

  factory GurpsSkill.fromMap(Map<String, Object?> map) {
    return GurpsSkill(
      id: map['id'] as int,
      name: map['name'] as String,
      attributeType: map['attribute_type'] as String,
      difficulty: map['difficulty'] as String,
      defaultValue: map['default_value'] as String,
      description: map['description'] as String,
    );
  }
}

class GurpsSpell {
  final int id;
  final String name;
  final String spellClass;
  final String college;
  final String castingTime;
  final String duration;
  final String energyCost;
  final String prerequisites;
  final String description;

  const GurpsSpell({
    required this.id,
    required this.name,
    required this.spellClass,
    required this.college,
    required this.castingTime,
    required this.duration,
    required this.energyCost,
    required this.prerequisites,
    required this.description,
  });

  factory GurpsSpell.fromMap(Map<String, Object?> map) {
    return GurpsSpell(
      id: map['id'] as int,
      name: map['name'] as String,
      spellClass: map['spell_class'] as String,
      college: map['college'] as String,
      castingTime: map['casting_time'] as String,
      duration: map['duration'] as String,
      energyCost: map['energy_cost'] as String,
      prerequisites: map['prerequisites'] as String,
      description: map['description'] as String,
    );
  }
}

class GurpsWeapon {
  final int id;
  final String name;
  final String category;
  final String damageType;
  final String basicDamage;
  final String range;
  final String cost;
  final String weight;
  final String minStrength;
  final String notes;

  const GurpsWeapon({
    required this.id,
    required this.name,
    required this.category,
    required this.damageType,
    required this.basicDamage,
    required this.range,
    required this.cost,
    required this.weight,
    required this.minStrength,
    required this.notes,
  });

  factory GurpsWeapon.fromMap(Map<String, Object?> map) {
    return GurpsWeapon(
      id: map['id'] as int,
      name: map['name'] as String,
      category: map['category'] as String,
      damageType: map['damage_type'] as String,
      basicDamage: map['basic_damage'] as String,
      range: map['range'] as String,
      cost: map['cost'] as String,
      weight: map['weight'] as String,
      minStrength: map['min_strength'] as String,
      notes: map['notes'] as String,
    );
  }
}

class GurpsArmorShield {
  final int id;
  final String name;
  final String category;
  final String techLevel;
  final String defenseBonus;
  final String damageResistance;
  final String cost;
  final String weight;
  final String notes;

  const GurpsArmorShield({
    required this.id,
    required this.name,
    required this.category,
    required this.techLevel,
    required this.defenseBonus,
    required this.damageResistance,
    required this.cost,
    required this.weight,
    required this.notes,
  });

  factory GurpsArmorShield.fromMap(Map<String, Object?> map) {
    return GurpsArmorShield(
      id: map['id'] as int,
      name: map['name'] as String,
      category: map['category'] as String,
      techLevel: map['tech_level'] as String,
      defenseBonus: map['defense_bonus'] as String,
      damageResistance: map['damage_resistance'] as String,
      cost: map['cost'] as String,
      weight: map['weight'] as String,
      notes: map['notes'] as String,
    );
  }
}

class GurpsGeneralItem {
  final int id;
  final String name;
  final String category;
  final String techLevel;
  final String cost;
  final String weight;
  final String description;

  const GurpsGeneralItem({
    required this.id,
    required this.name,
    required this.category,
    required this.techLevel,
    required this.cost,
    required this.weight,
    required this.description,
  });

  factory GurpsGeneralItem.fromMap(Map<String, Object?> map) {
    return GurpsGeneralItem(
      id: map['id'] as int,
      name: map['name'] as String,
      category: map['category'] as String,
      techLevel: map['tech_level'] as String,
      cost: map['cost'] as String,
      weight: map['weight'] as String,
      description: map['description'] as String,
    );
  }
}