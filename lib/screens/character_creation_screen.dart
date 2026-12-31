
import 'package:material_ui/material_ui.dart';

import '../data/campaign_database.dart';
import '../data/character_database.dart';
import '../models/character.dart';
import '../services/campaign_authorization_service.dart';
import '../services/gurps_skill_cost_service.dart';
import '../widgets/master_key_dialog.dart';

class CharacterCreationScreen extends StatefulWidget {
  final Character? character;
  final String campaignId;

  const CharacterCreationScreen({
    super.key,
    this.character,
    required this.campaignId,
  });

  @override
  State<CharacterCreationScreen> createState() =>
      _CharacterCreationScreenState();
}

class _CharacterCreationScreenState
    extends State<CharacterCreationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _appearanceController = TextEditingController();
  final _historyController = TextEditingController();

  bool _isSaving = false;
  bool _isChangingPoints = false;
  bool _isChangingMoney = false;
  bool _isLoadingSelections = true;

  int strength = 10;
  int dexterity = 10;
  int intelligence = 10;
  int health = 10;

  late int totalPoints;
  late int startingMoney;
  late int currentMoney;

  final List<Map<String, Object?>> _advantages = [];
  final List<Map<String, Object?>> _disadvantages = [];
  final List<Map<String, Object?>> _skills = [];
  final List<Map<String, Object?>> _spells = [];
  final List<Map<String, Object?>> _equipment = [];

  int get attributePointsSpent =>
      Character.calculateAttributeCost(strength) +
      Character.calculateAttributeCost(dexterity) +
      Character.calculateAttributeCost(intelligence) +
      Character.calculateAttributeCost(health);

  int get advantagesPoints =>
      _advantages.fold(0, (sum, item) =>
          sum + (item['pointsSpent'] as int? ?? 0));

  int get disadvantagesPoints =>
      _disadvantages.fold(0, (sum, item) =>
          sum + (item['pointsEarned'] as int? ?? 0));

  double get skillsPoints => _skills.fold(
        0.0,
        (sum, item) =>
            sum + (item['pointsSpent'] as num? ?? 0).toDouble(),
      );

  double get spellsPoints => _spells.fold(
        0.0,
        (sum, item) =>
            sum + (item['pointsSpent'] as num? ?? 0).toDouble(),
      );

  double get totalPointsSpent =>
      attributePointsSpent +
      advantagesPoints +
      skillsPoints +
      spellsPoints -
      disadvantagesPoints;

  double get availablePoints => totalPoints - totalPointsSpent;

  int get mageryLevel {
    for (final item in _advantages) {
      final name = (item['name'] as String? ?? '').toLowerCase();
      if (name.contains('aptidão mágica')) {
        return (item['level'] as num? ?? 1).toInt();
      }
    }
    return 0;
  }

  int get equipmentCost =>
      _equipment.fold(0, (sum, item) =>
          sum + (item['totalCost'] as int? ?? 0));

  double get equipmentWeight =>
      _equipment.fold(0.0, (sum, item) =>
          sum + (item['weight'] as num? ?? 0).toDouble());

  bool get hasMagicalAptitude => _advantages.any((item) {
        final name = (item['name'] as String).toLowerCase();
        return name.contains('aptidão mágica');
      });

  bool get hasWealth =>
      _advantages.any((item) =>
          (item['name'] as String).toLowerCase().contains('riqueza'));

  bool get hasPoverty =>
      _disadvantages.any((item) =>
          (item['name'] as String).toLowerCase().contains('pobreza'));

  static const Map<String, int> _wealthValues = {
    'Riqueza (Confortável)': 2000,
    'Riqueza (Rico)': 5000,
    'Riqueza (Muito Rico)': 20000,
    'Riqueza (Podre de Rico)': 100000,
  };

  static const Map<String, int> _povertyValues = {
    'Pobreza (Miserável)': 0,
    'Pobreza (Pobre)': 200,
    'Pobreza (Estável)': 500,
    'Pobreza (Estável/Struggling)': 500,
  };

  @override
  void initState() {
    super.initState();

    final character = widget.character;

    if (character != null) {
      _nameController.text = character.name;
      _appearanceController.text = character.appearance;
      _historyController.text = character.history;

      strength = character.strength;
      dexterity = character.dexterity;
      intelligence = character.intelligence;
      health = character.health;

      totalPoints = character.totalPoints;
      startingMoney = character.startingMoney;
      currentMoney = character.currentMoney;

      _loadSelections();
    } else {
      totalPoints = 100;
      startingMoney = 1000;
      currentMoney = 1000;
      _isLoadingSelections = false;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _appearanceController.dispose();
    _historyController.dispose();
    super.dispose();
  }

  Future<void> _loadSelections() async {
    final character = widget.character;
    if (character == null) return;

    try {
      final db = CharacterDatabase.instance;

      final results = await Future.wait([
        db.getCharacterSelections(
          characterId: character.characterId,
          table: 'character_advantages',
        ),
        db.getCharacterSelections(
          characterId: character.characterId,
          table: 'character_disadvantages',
        ),
        db.getCharacterSelections(
          characterId: character.characterId,
          table: 'character_skills',
        ),
        db.getCharacterSelections(
          characterId: character.characterId,
          table: 'character_spells',
        ),
        db.getCharacterSelections(
          characterId: character.characterId,
          table: 'character_equipment',
        ),
      ]);

      if (!mounted) return;

      // Recalcula o custo das perícias já salvas usando os atributos
      // atuais. Isso também atualiza fichas criadas antes do cálculo
      // automático, sem descartar os níveis que o jogador escolheu.
      final loadedSkills = results[2].map((record) {
        final skill = Map<String, Object?>.from(record);
        try {
          final attributeType =
              skill['attributeType']?.toString() ?? '';
          final difficulty = skill['difficulty']?.toString() ?? '';
          final attributeLevel = _attributeValue(attributeType);
          final targetLevel = (skill['level'] as num).toInt();

          skill['pointsSpent'] = GurpsSkillCostService.calculateCost(
            attributeType: attributeType,
            difficulty: difficulty,
            attributeLevel: attributeLevel,
            targetLevel: targetLevel,
          );
        } catch (_) {
          // Se um registro antigo tiver dados incompletos ou uma
          // combinação fora da tabela, preserva o custo já armazenado.
        }
        return skill;
      }).toList();

      setState(() {
        _advantages.addAll(results[0]);
        _disadvantages.addAll(results[1]);
        _skills.addAll(loadedSkills);
        _spells.addAll(results[3]);
        _equipment.addAll(results[4]);
        _isLoadingSelections = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingSelections = false);
      _showMessage('Erro ao carregar escolhas: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  int _parseNumber(String value) {
    final normalized = value
        .replaceAll('.', '')
        .replaceAll(',', '.');

    final match = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(normalized);

    if (match == null) return 0;

    return double.tryParse(match.group(0)!)?.round() ?? 0;
  }

  double _parseWeight(String value) {
    final match = RegExp(r'\d+(?:[,.]\d+)?').firstMatch(value);
    if (match == null) return 0;

    return double.tryParse(
          match.group(0)!.replaceAll(',', '.'),
        ) ??
        0;
  }

  Future<int?> _askInteger({
    required String title,
    required String label,
    int initialValue = 1,
    int minimum = 0,
  }) async {
    final controller = TextEditingController(
      text: initialValue.toString(),
    );

    try {
      return await showDialog<int>(
        context: context,
        builder: (dialogContext) {
          String? error;

          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text(title),
                content: TextField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: label,
                    errorText: error,
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () {
                      final value = int.tryParse(
                        controller.text.trim(),
                      );

                      if (value == null || value < minimum) {
                        setDialogState(() {
                          error = 'Informe um número válido.';
                        });
                        return;
                      }

                      Navigator.pop(dialogContext, value);
                    },
                    child: const Text('Confirmar'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  Future<String?> _askText({
    required String title,
    required String label,
    String initialValue = '',
  }) async {
    final controller = TextEditingController(
      text: initialValue,
    );

    try {
      return await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: label),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                controller.text.trim(),
              ),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<Map<String, Object?>?> _selectCatalogItem(
    String table,
  ) async {
    final db = await CharacterDatabase.instance.database;

    final records = await db.query(
      table,
      orderBy: 'name COLLATE NOCASE',
    );

    if (!mounted) return null;

    if (records.isEmpty) {
      _showMessage('Nenhum item encontrado no catálogo.');
      return null;
    }

    return showDialog<Map<String, Object?>>(
      context: context,
      builder: (dialogContext) {
        final searchController = TextEditingController();
        List<Map<String, Object?>> filtered = records;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Selecionar do catálogo'),
              content: SizedBox(
                width: double.maxFinite,
                height: 420,
                child: Column(
                  children: [
                    TextField(
                      controller: searchController,
                      decoration: const InputDecoration(
                        labelText: 'Pesquisar',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) {
                        setDialogState(() {
                          final query = value.toLowerCase();

                          filtered = records.where((item) {
                            return item.values.any(
                              (field) => field
                                  .toString()
                                  .toLowerCase()
                                  .contains(query),
                            );
                          }).toList();
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];

                          return ListTile(
                            title: Text(
                              item['name']?.toString() ?? '',
                            ),
                            subtitle: Text(
                              item['point_cost']?.toString() ??
                                  item['category']?.toString() ??
                                  item['difficulty']?.toString() ??
                                  item['cost']?.toString() ??
                                  '',
                            ),
                            onTap: () {
                              Navigator.pop(
                                dialogContext,
                                item,
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _addAdvantage() async {
    if (hasPoverty) {
      _showMessage(
        'Remova Pobreza antes de selecionar Riqueza.',
      );
      return;
    }

    final item = await _selectCatalogItem('gurps_advantages');
    if (item == null || !mounted) return;

    final name = item['name'] as String;

    if (_advantages.any((entry) => entry['catalogId'] == item['id'])) {
      _showMessage('Essa vantagem já foi adicionada.');
      return;
    }

    final level = await _askInteger(
      title: 'Nível da vantagem',
      label: 'Nível',
      initialValue: 1,
      minimum: 1,
    );

    if (level == null || !mounted) return;

    final costText = item['point_cost']?.toString() ?? '0';
    final baseCost = _parseNumber(costText);
    final variable = costText.toLowerCase().contains('nível');

    final points = variable ? baseCost * level : baseCost;

    setState(() {
      _advantages.add({
        'catalogId': item['id'],
        'name': name,
        'level': level,
        'pointsSpent': points.abs(),
        'notes': '',
      });

      final wealth = _wealthValues[name];
      if (wealth != null) {
        startingMoney = wealth;
        currentMoney = wealth;
      }
    });
  }

  Future<void> _addDisadvantage() async {
    if (hasWealth) {
      _showMessage(
        'Remova Riqueza antes de selecionar Pobreza.',
      );
      return;
    }

    final item = await _selectCatalogItem(
      'gurps_disadvantages',
    );
    if (item == null || !mounted) return;

    if (_disadvantages.any(
      (entry) => entry['catalogId'] == item['id'],
    )) {
      _showMessage('Essa desvantagem já foi adicionada.');
      return;
    }

    final level = await _askInteger(
      title: 'Nível da desvantagem',
      label: 'Nível',
      initialValue: 1,
      minimum: 1,
    );

    if (level == null || !mounted) return;

    final costText = item['point_cost']?.toString() ?? '0';
    final baseCost = _parseNumber(costText);
    final variable = costText.toLowerCase().contains('nível');

    final points = variable ? baseCost.abs() * level : baseCost.abs();

    setState(() {
      _disadvantages.add({
        'catalogId': item['id'],
        'name': item['name'],
        'level': level,
        'pointsEarned': points,
        'notes': '',
      });

      final poverty = _povertyValues[item['name']];
      if (poverty != null) {
        startingMoney = poverty;
        currentMoney = poverty;
      }
    });
  }

  int _attributeValue(String attributeType) {
    final attribute =
        GurpsSkillCostService.normalizeAttributeType(attributeType);

    switch (attribute) {
      case 'ST':
        return strength;
      case 'DX':
        return dexterity;
      case 'HT':
        return health;
      case 'IQ':
        return intelligence;
      default:
        throw ArgumentError('Atributo controlador inválido: $attribute');
    }
  }

  String _attributeAbbreviation(String attributeType) {
    return GurpsSkillCostService.normalizeAttributeType(attributeType);
  }

  Future<String?> _askSpellDifficulty({
    String initialValue = 'hard',
  }) {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dificuldade da magia'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Hard'),
              subtitle: const Text('Mental/Difícil'),
              trailing: initialValue == 'hard'
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.pop(dialogContext, 'hard'),
            ),
            ListTile(
              title: const Text('Very Hard'),
              subtitle: const Text('Mental/Muito difícil'),
              trailing: initialValue == 'very hard'
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.pop(dialogContext, 'very hard'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }

  String _encodeSpellNotes({
    required String difficulty,
    required String prerequisites,
  }) {
    return '[[GURPS_DIFFICULTY:$difficulty]]\n$prerequisites';
  }

  String _spellDifficultyFromNotes(Object? notes) {
    final value = notes?.toString() ?? '';
    final match = RegExp(
      r'^\[\[GURPS_DIFFICULTY:(hard|very hard)\]\]',
      caseSensitive: false,
    ).firstMatch(value);

    // Magias antigas não guardavam a dificuldade. Para elas,
    // mantemos Hard como valor inicial e permitimos editar depois.
    return match?.group(1)?.toLowerCase() ?? 'hard';
  }

  Future<void> _addSkill() async {
    final item = await _selectCatalogItem('gurps_skills');
    if (item == null || !mounted) return;

    if (_skills.any((entry) => entry['catalogId'] == item['id'])) {
      _showMessage('Essa perícia já foi adicionada.');
      return;
    }

    final attributeType = item['attribute_type']?.toString() ?? '';
    final difficulty = item['difficulty']?.toString() ?? '';

    try {
      final attributeLevel = _attributeValue(attributeType);
      final attributeName = _attributeAbbreviation(attributeType);

      final level = await _askInteger(
        title: 'Nível da perícia',
        label: 'Nível final desejado',
        initialValue: attributeLevel,
        minimum: 1,
      );

      if (level == null || !mounted) return;

      final points = GurpsSkillCostService.calculateCost(
        attributeType: attributeType,
        difficulty: difficulty,
        attributeLevel: attributeLevel,
        targetLevel: level,
      );

      if (points > availablePoints) {
        _showMessage(
          'Pontos insuficientes. Essa perícia custa '
          '${GurpsSkillCostService.formatPoints(points)} pontos, '
          'mas você tem ${GurpsSkillCostService.formatPoints(availablePoints)} '
          'disponíveis.',
        );
        return;
      }

      setState(() {
        _skills.add({
          'catalogId': item['id'],
          'name': item['name'],
          'attributeType': attributeType,
          'difficulty': difficulty,
          'level': level,
          'pointsSpent': points,
          'notes': '',
        });
      });

      _showMessage(
        'Perícia adicionada: '
        '${GurpsSkillCostService.describeLevel(
          targetLevel: level,
          attributeLevel: attributeLevel,
          attributeName: attributeName,
        )} por ${GurpsSkillCostService.formatPoints(points)} pontos.',
      );
    } catch (error) {
      _showMessage('Não foi possível calcular essa perícia: $error');
    }
  }

  Future<void> _addSpell() async {
    if (!hasMagicalAptitude) {
      _showMessage(
        'É necessário possuir Aptidão Mágica para adicionar magias.',
      );
      return;
    }

    final item = await _selectCatalogItem('gurps_spells');
    if (item == null || !mounted) return;

    if (_spells.any((entry) => entry['catalogId'] == item['id'])) {
      _showMessage('Essa magia já foi adicionada.');
      return;
    }

    final difficulty = await _askSpellDifficulty();
    if (difficulty == null || !mounted) return;

    final effectiveIQ = intelligence + mageryLevel;
    final level = await _askInteger(
      title: 'Nível da magia',
      label: 'Nível final desejado (IQ + Aptidão Mágica = $effectiveIQ)',
      initialValue: effectiveIQ,
      minimum: 1,
    );

    if (level == null || !mounted) return;

    try {
      final points = GurpsSkillCostService.calculateSpellCost(
        difficulty: difficulty,
        intelligence: intelligence,
        magery: mageryLevel,
        targetLevel: level,
      );

      if (points > availablePoints) {
        _showMessage(
          'Pontos insuficientes. Essa magia custa '
          '${GurpsSkillCostService.formatPoints(points)} pontos, '
          'mas você tem ${GurpsSkillCostService.formatPoints(availablePoints)} '
          'disponíveis.',
        );
        return;
      }

      final prerequisites =
          item['prerequisites']?.toString() ?? '';

      setState(() {
        _spells.add({
          'catalogId': item['id'],
          'name': item['name'],
          'level': level,
          'pointsSpent': points,
          'notes': _encodeSpellNotes(
            difficulty: difficulty,
            prerequisites: prerequisites,
          ),
        });
      });

      _showMessage(
        'Magia adicionada por '
        '${GurpsSkillCostService.formatPoints(points)} pontos.',
      );
    } catch (error) {
      _showMessage('Não foi possível calcular essa magia: $error');
    }
  }

  Future<void> _addEquipment(String table) async {
    final item = await _selectCatalogItem(table);
    if (item == null || !mounted) return;

    final quantity = await _askInteger(
      title: 'Quantidade',
      label: 'Unidades',
      initialValue: 1,
      minimum: 1,
    );

    if (quantity == null || !mounted) return;

    final unitCost = _parseNumber(
      item['cost']?.toString() ?? '0',
    );

    final weight = _parseWeight(
      item['weight']?.toString() ?? '0',
    );

    final notes = await _askText(
      title: 'Observações',
      label: 'Observações (opcional)',
    );

    if (!mounted) return;

    final totalCost = unitCost * quantity;

    if (totalCost > currentMoney) {
      _showMessage('Saldo insuficiente para comprar esse item.');
      return;
    }

    setState(() {
      _equipment.add({
        'catalogTable': table,
        'catalogId': item['id'],
        'name': item['name'],
        'quantity': quantity,
        'unitCost': unitCost,
        'totalCost': totalCost,
        'weight': weight * quantity,
        'notes': notes ?? '',
      });

      currentMoney -= totalCost;
    });
  }

  void _removeItem(
    List<Map<String, Object?>> list,
    int index,
  ) {
    setState(() {
      final item = list.removeAt(index);

      if (list == _equipment) {
        currentMoney += item['totalCost'] as int? ?? 0;
      }

      if (list == _advantages) {
        final name = item['name'] as String;
        final wealth = _wealthValues[name];
        if (wealth != null) {
          startingMoney = 1000;
          currentMoney = 1000;
        }
      }

      if (list == _disadvantages) {
        final name = item['name'] as String;
        final poverty = _povertyValues[name];
        if (poverty != null) {
          startingMoney = 1000;
          currentMoney = 1000;
        }
      }
    });
  }

  Future<int?> _showTotalPointsDialog() async {
    return _askInteger(
      title: 'Alterar orçamento de pontos',
      label: 'Total de pontos',
      initialValue: totalPoints,
      minimum: totalPointsSpent.ceil(),
    );
  }

  Future<int?> _showMoneyDialog() async {
    return _askInteger(
      title: 'Alterar orçamento financeiro',
      label: 'Novo saldo',
      initialValue: currentMoney,
      minimum: 0,
    );
  }

  Future<void> _changeTotalPoints() async {
    if (_isChangingPoints || _isSaving) return;

    setState(() => _isChangingPoints = true);

    try {
      final campaignId =
          widget.character?.campaignId ?? widget.campaignId;

      final membership =
          await CampaignDatabase.instance.getMembership(campaignId);

      if (!mounted) return;

      if (membership == null) {
        _showMessage('Você não possui acesso a esta campanha.');
        return;
      }

      final masterKey = await MasterKeyDialog.show(context);

      if (!mounted || masterKey == null || masterKey.isEmpty) {
        return;
      }

      final keyPair =
          await CampaignAuthorizationService.authorizeMaster(
        campaignId: campaignId,
        masterKey: masterKey,
      );

      try {
        if (!mounted) return;

        final newTotal = await _showTotalPointsDialog();

        if (!mounted || newTotal == null) return;

        setState(() => totalPoints = newTotal);
        _showMessage('Orçamento de pontos atualizado.');
      } finally {
        keyPair.destroy();
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Não foi possível alterar os pontos: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isChangingPoints = false);
      }
    }
  }

  Future<void> _changeMoney() async {
    if (_isChangingMoney || _isSaving) return;

    setState(() => _isChangingMoney = true);

    try {
      final campaignId =
          widget.character?.campaignId ?? widget.campaignId;

      final membership =
          await CampaignDatabase.instance.getMembership(campaignId);

      if (!mounted) return;

      if (membership == null) {
        _showMessage('Você não possui acesso a esta campanha.');
        return;
      }

      final masterKey = await MasterKeyDialog.show(context);

      if (!mounted || masterKey == null || masterKey.isEmpty) {
        return;
      }

      final keyPair =
          await CampaignAuthorizationService.authorizeMaster(
        campaignId: campaignId,
        masterKey: masterKey,
      );

      try {
        if (!mounted) return;

        final newMoney = await _showMoneyDialog();

        if (!mounted || newMoney == null) return;

        setState(() {
          currentMoney = newMoney;
        });

        _showMessage('Saldo financeiro atualizado.');
      } finally {
        keyPair.destroy();
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Não foi possível alterar o saldo: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isChangingMoney = false);
      }
    }
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }

  Widget _selectionSection({
    required String title,
    required List<Map<String, Object?>> items,
    required VoidCallback onAdd,
    required String details,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(title),
        Card(
          child: Column(
            children: [
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Nenhum item selecionado.'),
                ),
              ...List.generate(items.length, (index) {
                final item = items[index];

                return ListTile(
                  title: Text(item['name'].toString()),
                  subtitle: Text(details.replaceAll(
                    '{details}',
                    _itemDetails(item),
                  )),
                  trailing: IconButton(
                    tooltip: 'Remover',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _removeItem(items, index),
                  ),
                );
              }),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.add_circle_outline),
                title: const Text('Adicionar do catálogo'),
                onTap: onAdd,
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _itemDetails(Map<String, Object?> item) {
    if (item.containsKey('pointsSpent')) {
      final points = (item['pointsSpent'] as num? ?? 0).toDouble();
      final formatted = GurpsSkillCostService.formatPoints(points);
      if (item.containsKey('attributeType')) {
        final attribute = _attributeAbbreviation(
          item['attributeType']?.toString() ?? 'DX',
        );
        final base = _attributeValue(attribute);
        final level = (item['level'] as num? ?? 0).toInt();
        final levelText = GurpsSkillCostService.describeLevel(
          targetLevel: level,
          attributeLevel: base,
          attributeName: attribute,
        );
        return 'Nível: $levelText • Pontos: $formatted';
      }
      final notes = item['notes']?.toString() ?? '';
      if (notes.startsWith('[[GURPS_DIFFICULTY:')) {
        final difficulty = _spellDifficultyFromNotes(notes);
        return 'Nível: ${item['level']} • '
            '${difficulty == 'very hard' ? 'Very Hard' : 'Hard'} • '
            'Pontos: $formatted';
      }
      return 'Nível: ${item['level']} • Pontos: $formatted';
    }

    if (item.containsKey('pointsEarned')) {
      return 'Nível: ${item['level']} • Pontos recebidos: ${item['pointsEarned']}';
    }

    return 'Quantidade: ${item['quantity']} • '
        'Custo: \$${item['totalCost']} • '
        'Peso: ${item['weight']} kg';
  }

  Widget _attributeControl(
    String name,
    int value,
    VoidCallback decrease,
    VoidCallback increase,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              onPressed: decrease,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              onPressed: increase,
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveCharacter() async {
    if (_isSaving || _isChangingPoints || _isChangingMoney) return;
    if (!_formKey.currentState!.validate()) return;

    if (_isLoadingSelections) {
      _showMessage('Aguarde o carregamento das escolhas.');
      return;
    }

    if (hasWealth && hasPoverty) {
      _showMessage('Riqueza e Pobreza não podem coexistir.');
      return;
    }

    if (availablePoints < -0.000001) {
      _showMessage(
        'O personagem ultrapassou seu limite de pontos.',
      );
      return;
    }

    if (equipmentCost > currentMoney + equipmentCost) {
      _showMessage('O custo dos equipamentos é inválido.');
      return;
    }

    final character = Character(
      id: widget.character?.id,
      characterId: widget.character?.characterId,
      campaignId:
          widget.character?.campaignId ?? widget.campaignId,
      name: _nameController.text.trim(),
      appearance: _appearanceController.text.trim(),
      history: _historyController.text.trim(),
      strength: strength,
      dexterity: dexterity,
      intelligence: intelligence,
      health: health,
      totalPoints: totalPoints,
      startingMoney: startingMoney,
      currentMoney: currentMoney,
    );

    setState(() => _isSaving = true);

    try {
      final db = CharacterDatabase.instance;
      final isEditing = widget.character != null;

      if (isEditing) {
        await db.updateCharacter(character);
      } else {
        await db.insertCharacter(character);
      }

      await db.saveAllCharacterSelections(
        characterId: character.characterId,
        advantages: _advantages,
        disadvantages: _disadvantages,
        skills: _skills,
        spells: _spells,
        equipment: _equipment,
      );

      if (!mounted) return;

      _showMessage(
        isEditing
            ? 'Personagem atualizado com sucesso!'
            : 'Personagem criado com sucesso!',
      );

      Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        _showMessage('Erro ao salvar personagem: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.character == null
              ? 'Novo personagem'
              : 'Editar personagem',
        ),
      ),
      body: _isLoadingSelections
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _sectionTitle('Identificação'),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nome do personagem *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Informe o nome do personagem.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _appearanceController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Aparência (opcional)',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _historyController,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'História (opcional)',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),

                  _sectionTitle('Atributos básicos'),
                  _attributeControl(
                    'Força - ST',
                    strength,
                    () {
                      if (strength > 1) {
                        setState(() => strength--);
                      }
                    },
                    () => setState(() => strength++),
                  ),
                  _attributeControl(
                    'Destreza - DX',
                    dexterity,
                    () {
                      if (dexterity > 1) {
                        setState(() => dexterity--);
                      }
                    },
                    () => setState(() => dexterity++),
                  ),
                  _attributeControl(
                    'Inteligência - IQ',
                    intelligence,
                    () {
                      if (intelligence > 1) {
                        setState(() => intelligence--);
                      }
                    },
                    () => setState(() => intelligence++),
                  ),
                  _attributeControl(
                    'Vitalidade - HT',
                    health,
                    () {
                      if (health > 1) {
                        setState(() => health--);
                      }
                    },
                    () => setState(() => health++),
                  ),

                  _sectionTitle('Vantagens'),
                  _selectionSection(
                    title: 'Vantagens selecionadas',
                    items: _advantages,
                    onAdd: _addAdvantage,
                    details: '{details}',
                  ),

                  _selectionSection(
                    title: 'Desvantagens selecionadas',
                    items: _disadvantages,
                    onAdd: _addDisadvantage,
                    details: '{details}',
                  ),

                  _selectionSection(
                    title: 'Perícias selecionadas',
                    items: _skills,
                    onAdd: _addSkill,
                    details: '{details}',
                  ),

                  if (hasMagicalAptitude)
                    _selectionSection(
                      title: 'Magias selecionadas',
                      items: _spells,
                      onAdd: _addSpell,
                      details: '{details}',
                    )
                  else
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.auto_awesome),
                        title: const Text('Magias'),
                        subtitle: const Text(
                          'Adicione Aptidão Mágica para habilitar '
                          'a seleção de magias.',
                        ),
                      ),
                    ),

                  _sectionTitle('Equipamentos'),
                  _selectionSection(
                    title: 'Armas',
                    items: _equipment
                        .where((item) =>
                            item['catalogTable'] == 'gurps_weapons')
                        .toList(),
                    onAdd: () => _addEquipment('gurps_weapons'),
                    details: '{details}',
                  ),
                  _selectionSection(
                    title: 'Armaduras e escudos',
                    items: _equipment
                        .where((item) =>
                            item['catalogTable'] ==
                            'gurps_armor_shields')
                        .toList(),
                    onAdd: () =>
                        _addEquipment('gurps_armor_shields'),
                    details: '{details}',
                  ),
                  _selectionSection(
                    title: 'Itens gerais',
                    items: _equipment
                        .where((item) =>
                            item['catalogTable'] ==
                            'gurps_general_items')
                        .toList(),
                    onAdd: () =>
                        _addEquipment('gurps_general_items'),
                    details: '{details}',
                  ),

                  _sectionTitle('Resumo de pontos'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('Orçamento: $totalPoints pontos'),
                          Text('Atributos: $attributePointsSpent'),
                          Text('Vantagens: $advantagesPoints'),
                          Text('Desvantagens: -$disadvantagesPoints'),
                          Text('Perícias: ${GurpsSkillCostService.formatPoints(skillsPoints)}'),
                          Text('Magias: ${GurpsSkillCostService.formatPoints(spellsPoints)}'),
                          const Divider(),
                          Text(
                            'Gastos líquidos: ${GurpsSkillCostService.formatPoints(totalPointsSpent)}',
                          ),
                          Text(
                            'Disponíveis: ${GurpsSkillCostService.formatPoints(availablePoints)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge,
                          ),
                          OutlinedButton.icon(
                            onPressed: _isChangingPoints
                                ? null
                                : _changeTotalPoints,
                            icon: const Icon(Icons.lock_open),
                            label: const Text(
                              'Alterar orçamento com Master Key',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  _sectionTitle('Resumo financeiro'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('Dinheiro inicial: \$${startingMoney}'),
                          Text(
                            'Saldo atual: \$${currentMoney}',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge,
                          ),
                          Text('Equipamentos: \$${equipmentCost}'),
                          Text(
                            'Peso total: ${equipmentWeight.toStringAsFixed(2)} kg',
                          ),
                          OutlinedButton.icon(
                            onPressed: _isChangingMoney
                                ? null
                                : _changeMoney,
                            icon: const Icon(Icons.lock_open),
                            label: const Text(
                              'Alterar saldo com Master Key',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _saveCharacter,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.check),
                    label: Text(
                      _isSaving
                          ? 'Salvando...'
                          : widget.character == null
                              ? 'Criar personagem'
                              : 'Salvar alterações',
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
