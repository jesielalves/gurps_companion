
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../models/character.dart';
import '../data/character_database.dart';

class CharacterViewScreen extends StatefulWidget {
  final Character character;
  final VoidCallback onEdit;
  final Future<void> Function() onExportJson;
  final Future<void> Function() onExportPdf;

  const CharacterViewScreen({
    super.key,
    required this.character,
    required this.onEdit,
    required this.onExportJson,
    required this.onExportPdf,
  });

  @override
  State<CharacterViewScreen> createState() =>
      _CharacterViewScreenState();
}

class _CharacterViewScreenState extends State<CharacterViewScreen> {
  late Future<Map<String, List<Map<String, Object?>>>> _dataFuture;

  static const Map<String, String> _catalogTables = {
    'gurps_advantages': 'Vantagens',
    'gurps_disadvantages': 'Desvantagens',
    'gurps_skills': 'Perícias',
    'gurps_spells': 'Magias',
    'gurps_weapons': 'Armas',
    'gurps_armor_shields': 'Armaduras e escudos',
    'gurps_general_items': 'Itens gerais',
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    _dataFuture = _fetchData();
  }

  Future<Map<String, List<Map<String, Object?>>>> _fetchData() async {
    final db = await CharacterDatabase.instance.database;
    final characterId = widget.character.characterId;

    const selectionTables = [
      'character_advantages',
      'character_disadvantages',
      'character_skills',
      'character_spells',
      'character_equipment',
    ];

    final result = <String, List<Map<String, Object?>>>{};

    for (final table in selectionTables) {
      final selections = await db.query(
        table,
        where: 'characterId = ?',
        whereArgs: [characterId],
      );

      final enriched = <Map<String, Object?>>[];

      for (final selection in selections) {
        final item = Map<String, Object?>.from(selection);

        final catalogId = item['catalogId'];

        if (catalogId != null) {
          String? catalogTable;

          if (table == 'character_advantages') {
            catalogTable = 'gurps_advantages';
          } else if (table == 'character_disadvantages') {
            catalogTable = 'gurps_disadvantages';
          } else if (table == 'character_skills') {
            catalogTable = 'gurps_skills';
          } else if (table == 'character_spells') {
            catalogTable = 'gurps_spells';
          } else if (table == 'character_equipment') {
            catalogTable = _normalizeCatalogTable(
              item['catalogTable']?.toString(),
            );
          }

          if (catalogTable != null &&
              _catalogTables.containsKey(catalogTable)) {
            final catalogRecords = await db.query(
              catalogTable,
              where: 'id = ?',
              whereArgs: [catalogId],
              limit: 1,
            );

            if (catalogRecords.isNotEmpty) {
              item['catalogData'] = catalogRecords.first;
            }
          }
        }

        enriched.add(item);
      }

      result[table] = enriched;
    }

    return result;
  }

  String? _normalizeCatalogTable(String? value) {
    if (value == null) return null;

    final normalized = value.trim().toLowerCase();

    const aliases = {
      'weapons': 'gurps_weapons',
      'weapon': 'gurps_weapons',
      'gurps_weapons': 'gurps_weapons',
      'armor_shields': 'gurps_armor_shields',
      'armors': 'gurps_armor_shields',
      'armor': 'gurps_armor_shields',
      'gurps_armor_shields': 'gurps_armor_shields',
      'general_items': 'gurps_general_items',
      'items': 'gurps_general_items',
      'gurps_general_items': 'gurps_general_items',
    };

    return aliases[normalized];
  }

  String _value(Object? value, {String fallback = 'Não informado'}) {
    if (value == null) return fallback;

    final text = value.toString().trim();

    return text.isEmpty ? fallback : text;
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  Widget _infoLine(String label, Object? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text('$label: ${_value(value)}'),
    );
  }

  Widget _emptyMessage(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        message,
        style: const TextStyle(color: Colors.grey),
      ),
    );
  }

  Widget _selectionCard({
    required String title,
    required List<Widget> details,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            ...details,
          ],
        ),
      ),
    );
  }

  Widget _buildAdvantages(List<Map<String, Object?>> items) {
    if (items.isEmpty) {
      return _emptyMessage('Nenhuma vantagem selecionada.');
    }

    return Column(
      children: items.map((item) {
        final level = item['level'];
        final points = item['pointsSpent'];
        final notes = item['notes'];

        return _selectionCard(
          title: _value(item['name']),
          details: [
            if (level != null) _infoLine('Nível', level),
            _infoLine('Pontos gastos', points),
            if (_value(notes, fallback: '').isNotEmpty)
              _infoLine('Observações', notes),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildDisadvantages(List<Map<String, Object?>> items) {
    if (items.isEmpty) {
      return _emptyMessage('Nenhuma desvantagem selecionada.');
    }

    return Column(
      children: items.map((item) {
        final level = item['level'];
        final points = item['pointsEarned'];
        final notes = item['notes'];

        return _selectionCard(
          title: _value(item['name']),
          details: [
            if (level != null) _infoLine('Nível', level),
            _infoLine('Pontos recebidos', points),
            if (_value(notes, fallback: '').isNotEmpty)
              _infoLine('Observações', notes),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildSkills(List<Map<String, Object?>> items) {
    if (items.isEmpty) {
      return _emptyMessage('Nenhuma perícia selecionada.');
    }

    return Column(
      children: items.map((item) {
        final attribute = _value(item['attributeType']);
        final difficulty = _value(item['difficulty']);
        final level = item['level'];
        final points = item['pointsSpent'];
        final notes = item['notes'];

        return _selectionCard(
          title: _value(item['name']),
          details: [
            _infoLine('NH', level),
            _infoLine('Atributo-base', attribute),
            _infoLine('Dificuldade', difficulty),
            _infoLine('Pontos gastos', points),
            if (_value(notes, fallback: '').isNotEmpty)
              _infoLine('Observações', notes),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildSpells(List<Map<String, Object?>> items) {
    if (items.isEmpty) {
      return _emptyMessage('Nenhuma magia selecionada.');
    }

    return Column(
      children: items.map((item) {
        final catalog = item['catalogData'] as Map<String, Object?>?;
        final notes = _value(item['notes'], fallback: '');

        return _selectionCard(
          title: _value(item['name']),
          details: [
            _infoLine('NH', item['level']),
            _infoLine('Pontos gastos', item['pointsSpent']),
            if (catalog != null) ...[
              _infoLine('Classe', catalog['spell_class']),
              _infoLine('Colégio', catalog['college']),
              _infoLine('Tempo de operação', catalog['casting_time']),
              _infoLine('Duração', catalog['duration']),
              _infoLine('Custo de energia', catalog['energy_cost']),
              _infoLine('Pré-requisitos', catalog['prerequisites']),
              _infoLine('Descrição', catalog['description']),
            ],
            if (notes.isNotEmpty)
              _infoLine('Observações', notes),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildEquipment(List<Map<String, Object?>> items) {
    if (items.isEmpty) {
      return _emptyMessage('Nenhum equipamento selecionado.');
    }

    return Column(
      children: items.map((item) {
        final catalogTable = _normalizeCatalogTable(
          item['catalogTable']?.toString(),
        );

        final catalog = item['catalogData'] as Map<String, Object?>?;

        final name = _value(item['name']);
        final quantity = item['quantity'];
        final unitCost = item['unitCost'];
        final totalCost = item['totalCost'];
        final weight = item['weight'];
        final notes = _value(item['notes'], fallback: '');

        final details = <Widget>[
          _infoLine('Quantidade', quantity),
        ];

        if (catalogTable == 'gurps_weapons') {
          if (catalog != null) {
            details.addAll([
              _infoLine('Categoria', catalog['category']),
              _infoLine(
                'Dano',
                '${_value(catalog['basic_damage'])} '
                '${_value(catalog['damage_type'])}',
              ),
              _infoLine('Alcance', catalog['range']),
              _infoLine('ST mínima', catalog['min_strength']),
              _infoLine('Observações do catálogo', catalog['notes']),
            ]);
          } else {
            details.add(
              _infoLine('Dano', 'Dados do catálogo indisponíveis'),
            );
          }
        } else if (catalogTable == 'gurps_armor_shields') {
          if (catalog != null) {
            details.addAll([
              _infoLine('Categoria', catalog['category']),
              _infoLine('Bônus de defesa (DP)', catalog['defense_bonus']),
              _infoLine('Resistência a dano (RD)', catalog['damage_resistance']),
              _infoLine('Nível tecnológico', catalog['tech_level']),
              _infoLine('Observações do catálogo', catalog['notes']),
            ]);
          }
        } else if (catalogTable == 'gurps_general_items') {
          if (catalog != null) {
            details.addAll([
              _infoLine('Categoria', catalog['category']),
              _infoLine('Nível tecnológico', catalog['tech_level']),
              _infoLine('Descrição', catalog['description']),
            ]);
          }
        }

        details.addAll([
          _infoLine('Custo unitário', '\$$unitCost'),
          _infoLine('Custo total', '\$$totalCost'),
          _infoLine('Peso unitário', '$weight kg'),
        ]);

        if (notes.isNotEmpty) {
          details.add(_infoLine('Observações', notes));
        }

        return _selectionCard(
          title: name,
          details: details,
        );
      }).toList(),
    );
  }

  Widget _buildCharacter(Map<String, List<Map<String, Object?>>> data) {
    final character = widget.character;

    final advantages = data['character_advantages'] ?? [];
    final disadvantages = data['character_disadvantages'] ?? [];
    final skills = data['character_skills'] ?? [];
    final spells = data['character_spells'] ?? [];
    final equipment = data['character_equipment'] ?? [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        _sectionTitle('Características', Icons.person),
        _infoCard([
          _infoLine('Força (ST)', character.strength),
          _infoLine('Destreza (DX)', character.dexterity),
          _infoLine('Inteligência (IQ)', character.intelligence),
          _infoLine('Vitalidade (HT)', character.health),
          const Divider(),
          _infoLine('Pontos de vida (PV)', character.hitPoints),
          _infoLine('Pontos de fadiga (PF)', character.fatiguePoints),
          _infoLine('Velocidade básica', character.basicSpeed),
          _infoLine('Deslocamento básico', character.basicMove),
        ]),

        _sectionTitle('Pontuação', Icons.stars),
        _infoCard([
          _infoLine('Orçamento total', character.totalPoints),
          _infoLine('Pontos gastos em atributos', character.attributePointsSpent),
          _infoLine('Pontos disponíveis', character.availablePoints),
        ]),

        _sectionTitle('Descrição', Icons.description),
        _infoCard([
          const Text(
            'Aparência',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            character.appearance.isEmpty
                ? 'Não informada'
                : character.appearance,
          ),
          const Divider(),
          const Text(
            'História',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            character.history.isEmpty
                ? 'Não informada'
                : character.history,
          ),
        ]),

        _sectionTitle('Vantagens', Icons.add_circle_outline),
        _buildAdvantages(advantages),

        _sectionTitle('Desvantagens', Icons.remove_circle_outline),
        _buildDisadvantages(disadvantages),

        _sectionTitle('Perícias', Icons.school),
        _buildSkills(skills),

        _sectionTitle('Magias', Icons.auto_awesome),
        _buildSpells(spells),

        _sectionTitle('Equipamentos', Icons.backpack),
        _buildEquipment(equipment),

        _sectionTitle('Dinheiro', Icons.monetization_on_outlined),
        _infoCard([
          _infoLine('Dinheiro inicial', '\$${character.startingMoney}'),
          _infoLine('Saldo atual', '\$${character.currentMoney}'),
        ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.character.name),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'json') {
                await widget.onExportJson();
              } else if (value == 'pdf') {
                await widget.onExportPdf();
              } else if (value == 'edit') {
                widget.onEdit();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'json',
                child: ListTile(
                  leading: Icon(Icons.share),
                  title: Text('Exportar JSON'),
                ),
              ),
              PopupMenuItem(
                value: 'pdf',
                child: ListTile(
                  leading: Icon(Icons.picture_as_pdf),
                  title: Text('Exportar PDF'),
                ),
              ),
              PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  leading: Icon(Icons.edit),
                  title: Text('Editar ficha'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: FutureBuilder<Map<String, List<Map<String, Object?>>>>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Não foi possível carregar os dados completos '
                  'da ficha.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return _buildCharacter(snapshot.data ?? {});
        },
      ),
    );
  }
}
