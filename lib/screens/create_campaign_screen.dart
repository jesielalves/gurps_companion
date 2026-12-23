import 'package:material_ui/material_ui.dart';

import '../data/campaign_database.dart';
import '../models/campaign.dart';
import '../models/campaign_membership.dart';
import '../services/campaign_security_service.dart';
import '../utils/id_generator.dart';
import 'campaigns_screen.dart';

class CreateCampaignScreen extends StatefulWidget {
  const CreateCampaignScreen({super.key});

  @override
  State<CreateCampaignScreen> createState() =>
      _CreateCampaignScreenState();
}

class _CreateCampaignScreenState
    extends State<CreateCampaignScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _masterKeyController = TextEditingController();
  final _confirmationController = TextEditingController();

  bool _obscureMasterKey = true;
  bool _obscureConfirmation = true;
  bool _isCreating = false;

  @override
  void dispose() {
    _nameController.dispose();
    _masterKeyController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _createCampaign() async {
    if (_isCreating) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isCreating = true;
    });

    try {
      // 1. Gera um identificador único para a campanha.
      final campaignId = generateUuid();

      // 2. Gera as chaves criptográficas.
      final keyBundle =
          await CampaignSecurityService.createCampaignKeyBundle(
        campaignId: campaignId,
        masterKey: _masterKeyController.text,
      );

      // 3. Cria o objeto da campanha.
      final campaign = Campaign(
        id: campaignId,
        name: _nameController.text.trim(),
        createdAt: DateTime.now(),
      );

      // 4. Salva campanha, vínculo e dados criptográficos.
      await CampaignDatabase.instance.insertCampaign(
        campaign,
        role: CampaignRole.master,
        keyBundle: keyBundle,
      );

      if (!mounted) return;

      // 5. Abre a lista de campanhas.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const CampaignsScreen(),
        ),
      );
    } catch (error, stackTrace) {
      // Mostra o erro real no console para diagnóstico.
      debugPrint('ERRO AO CRIAR CAMPANHA: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao criar campanha: $error',
          ),
          duration: const Duration(seconds: 10),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Criar campanha'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.auto_stories,
                  size: 64,
                ),

                const SizedBox(height: 20),

                Text(
                  'Nova campanha',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),

                const SizedBox(height: 8),

                const Text(
                  'Informe o nome da campanha e defina uma Master Key '
                  'para proteger as funções administrativas.',
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 28),

                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nome da campanha',
                    hintText: 'Ex.: A Jornada do Norte',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.book),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o nome da campanha.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                TextFormField(
                  controller: _masterKeyController,
                  obscureText: _obscureMasterKey,
                  decoration: InputDecoration(
                    labelText: 'Master Key',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureMasterKey
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureMasterKey = !_obscureMasterKey;
                        });
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.length < 12) {
                      return 'A Master Key deve ter pelo menos 12 caracteres.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                TextFormField(
                  controller: _confirmationController,
                  obscureText: _obscureConfirmation,
                  decoration: InputDecoration(
                    labelText: 'Confirme a Master Key',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmation
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureConfirmation =
                              !_obscureConfirmation;
                        });
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value != _masterKeyController.text) {
                      return 'As Master Keys não são iguais.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Guarde sua Master Key em um local seguro. '
                          'Ela não será armazenada no aplicativo nem '
                          'incluída no arquivo compartilhado. '
                          'Se você perdê-la, não será possível '
                          'desbloquear as funções administrativas.',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                FilledButton.icon(
                  onPressed: _isCreating ? null : _createCampaign,
                  icon: _isCreating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.add),
                  label: Text(
                    _isCreating
                        ? 'Criando campanha...'
                        : 'Criar campanha',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}