import 'package:material_ui/material_ui.dart';

import '../data/character_database.dart';
import '../models/character.dart';

class CharacterCreationScreen extends StatefulWidget {
  final Character? character;
  final String campaignId;

  const CharacterCreationScreen({
    super.key,
    required this.campaignId,
    this.character,
  });

  @override
  State<CharacterCreationScreen> createState() =>
      _CharacterCreationScreenState();
}

class _CharacterCreationScreenState
    extends State<CharacterCreationScreen> {
  // Controla os campos de texto.
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _appearanceController = TextEditingController();
  final _historyController = TextEditingController();

  bool _isSaving = false;

  // Valores iniciais dos atributos.
  int strength = 10;
  int dexterity = 10;
  int intelligence = 10;
  int health = 10;

  // Orçamento inicial.
  late int totalPoints;

  // Calcula o custo dos atributos.
  int get attributePointsSpent {
    return Character.calculateAttributeCost(strength) +
        Character.calculateAttributeCost(dexterity) +
        Character.calculateAttributeCost(intelligence) +
        Character.calculateAttributeCost(health);
  }

  // Calcula os pontos disponíveis.
  int get availablePoints {
    return totalPoints - attributePointsSpent;
  }

  @override
  void initState() {
    super.initState();

    final character = widget.character;

    // Se estiver editando, recupera os dados existentes.
    if (character != null) {
      _nameController.text = character.name;
      _appearanceController.text = character.appearance;
      _historyController.text = character.history;

      strength = character.strength;
      dexterity = character.dexterity;
      intelligence = character.intelligence;
      health = character.health;

      totalPoints = character.totalPoints;
    } else {
      // Se for uma ficha nova.
      totalPoints = 100;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _appearanceController.dispose();
    _historyController.dispose();
    super.dispose();
  }

  // Cria um controle para cada atributo.
  Widget buildAttributeControl(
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
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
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

  // Cria ou atualiza o personagem.
  Future<void> createCharacter() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final character = Character(
      id: widget.character?.id,
      characterId: widget.character?.characterId,

      // Na edição, mantém a campanha original.
      // Na criação, utiliza a campanha aberta.
      campaignId: widget.character?.campaignId ?? widget.campaignId,

      name: _nameController.text.trim(),
      appearance: _appearanceController.text.trim(),
      history: _historyController.text.trim(),
      strength: strength,
      dexterity: dexterity,
      intelligence: intelligence,
      health: health,
      totalPoints: totalPoints,
    );

    if (character.availablePoints < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'O personagem ultrapassou seu limite de pontos!',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final isEditing = widget.character != null;

      if (isEditing) {
        await CharacterDatabase.instance.updateCharacter(character);
      } else {
        await CharacterDatabase.instance.insertCharacter(character);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Personagem atualizado com sucesso!'
                : 'Personagem salvo com sucesso!',
          ),
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao salvar personagem: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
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
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Identificação.
            Text(
              'Identificação',
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 12),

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

            // Aparência.
            TextFormField(
              controller: _appearanceController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Aparência (opcional)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            // História.
            TextFormField(
              controller: _historyController,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'História (opcional)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 28),

            // Atributos.
            Text(
              'Atributos básicos',
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 8),

            buildAttributeControl(
              'Força - ST',
              strength,
              () {
                if (strength > 1) {
                  setState(() => strength--);
                }
              },
              () {
                setState(() => strength++);
              },
            ),

            buildAttributeControl(
              'Destreza - DX',
              dexterity,
              () {
                if (dexterity > 1) {
                  setState(() => dexterity--);
                }
              },
              () {
                setState(() => dexterity++);
              },
            ),

            buildAttributeControl(
              'Inteligência - IQ',
              intelligence,
              () {
                if (intelligence > 1) {
                  setState(() => intelligence--);
                }
              },
              () {
                setState(() => intelligence++);
              },
            ),

            buildAttributeControl(
              'Vitalidade - HT',
              health,
              () {
                if (health > 1) {
                  setState(() => health--);
                }
              },
              () {
                setState(() => health++);
              },
            ),

            const SizedBox(height: 24),

            // Resumo dos pontos.
            Card(
              color: Theme.of(context)
                  .colorScheme
                  .secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'Orçamento de pontos',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),

                    const SizedBox(height: 12),

                    Text('Total: $totalPoints'),

                    Text(
                      'Gastos em atributos: $attributePointsSpent',
                    ),

                    const Divider(),

                    Text(
                      'Disponíveis: $availablePoints',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Botão de criação ou atualização.
            FilledButton.icon(
              onPressed: _isSaving ? null : createCharacter,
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