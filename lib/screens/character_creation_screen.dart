import 'package:material_ui/material_ui.dart';

import '../data/campaign_database.dart';
import '../data/character_database.dart';
import '../models/character.dart';
import '../services/campaign_authorization_service.dart';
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

  // Controla os campos do formulário.
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _appearanceController = TextEditingController();
  final _historyController = TextEditingController();

  bool _isSaving = false;
  bool _isChangingPoints = false;

  // Valores iniciais dos atributos.
  int strength = 10;
  int dexterity = 10;
  int intelligence = 10;
  int health = 10;

  // Orçamento inicial de pontos.
  late int totalPoints;

  // Calcula os pontos gastos nos atributos.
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

  // Exibe uma mensagem na tela.
  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // Exibe a janela para informar o novo orçamento.
  Future<int?> _showTotalPointsDialog() async {
    final controller = TextEditingController(
      text: totalPoints.toString(),
    );

    try {
      return await showDialog<int>(
        context: context,
        builder: (dialogContext) {
          String? errorMessage;

          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('Alterar total de pontos'),

                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informe o novo orçamento de pontos '
                      'do personagem.',
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: controller,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Total de pontos',
                        border: const OutlineInputBorder(),
                        errorText: errorMessage,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Pontos já gastos: $attributePointsSpent',
                    ),
                  ],
                ),

                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                    },
                    child: const Text('Cancelar'),
                  ),

                  ElevatedButton(
                    onPressed: () {
                      final newTotal = int.tryParse(
                        controller.text.trim(),
                      );

                      if (newTotal == null || newTotal < 0) {
                        setDialogState(() {
                          errorMessage =
                              'Informe um número inteiro válido.';
                        });
                        return;
                      }

                      if (newTotal < attributePointsSpent) {
                        setDialogState(() {
                          errorMessage =
                              'O total não pode ser menor '
                              'que os pontos já gastos.';
                        });
                        return;
                      }

                      Navigator.of(dialogContext).pop(newTotal);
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

  // Solicita a Master Key e altera o orçamento.
  Future<void> _changeTotalPoints() async {
    if (_isChangingPoints || _isSaving) {
      return;
    }

    setState(() {
      _isChangingPoints = true;
    });

    try {
      // Identifica a campanha à qual a ficha pertence.
      final campaignId =
          widget.character?.campaignId ?? widget.campaignId;

      // Verifica se existe vínculo com a campanha neste aparelho.
      final membership =
          await CampaignDatabase.instance.getMembership(campaignId);

      if (!mounted) return;

      if (membership == null) {
        _showMessage(
          'Você não possui acesso a esta campanha.',
        );
        return;
      }

      // Solicita a Master Key, independentemente do papel local.
      final masterKey = await MasterKeyDialog.show(context);

      if (!mounted) return;

      if (masterKey == null || masterKey.isEmpty) {
        return;
      }

      // Valida a Master Key e desbloqueia a chave privada.
      final keyPair =
          await CampaignAuthorizationService.authorizeMaster(
        campaignId: campaignId,
        masterKey: masterKey,
      );

      try {
        if (!mounted) return;

        // Solicita o novo orçamento.
        final newTotal = await _showTotalPointsDialog();

        if (!mounted || newTotal == null) {
          return;
        }

        // Atualiza o orçamento na tela.
        setState(() {
          totalPoints = newTotal;
        });

        _showMessage(
          'Orçamento atualizado. Salve a ficha para confirmar a alteração.',
        );
      } finally {
        // Libera a chave privada após a operação.
        keyPair.destroy();
      }
    } catch (error) {
      if (!mounted) return;

      final message = error is StateError
          ? error.message.toString()
          : error.toString();

      _showMessage(
        'Não foi possível alterar os pontos: $message',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isChangingPoints = false;
        });
      }
    }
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

  // Salva ou atualiza o personagem.
  Future<void> createCharacter() async {
    if (_isSaving || _isChangingPoints) {
      return;
    }

    if (!_formKey.currentState!.validate()) {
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
    );

    // Impede salvar uma ficha que ultrapasse o orçamento.
    if (character.availablePoints < 0) {
      _showMessage(
        'O personagem ultrapassou seu limite de pontos!',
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
          content: Text(
            'Erro ao salvar personagem: $error',
          ),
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

            // Resumo e administração dos pontos.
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
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium,
                    ),

                    const SizedBox(height: 12),

                    Text('Total: $totalPoints'),

                    const SizedBox(height: 8),

                    OutlinedButton.icon(
                      onPressed:
                          _isChangingPoints || _isSaving
                              ? null
                              : _changeTotalPoints,
                      icon: _isChangingPoints
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.lock_open),
                      label: Text(
                        _isChangingPoints
                            ? 'Verificando...'
                            : 'Alterar total de pontos',
                      ),
                    ),

                    Text(
                      'Gastos em atributos: '
                      '$attributePointsSpent',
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
              onPressed:
                  _isSaving || _isChangingPoints
                      ? null
                      : createCharacter,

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