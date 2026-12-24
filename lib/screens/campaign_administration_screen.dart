import 'package:material_ui/material_ui.dart';

import '../services/campaign_authorization_service.dart';
import '../widgets/master_key_dialog.dart';

class CampaignAdministrationScreen extends StatefulWidget {
  final String campaignId;
  final String campaignName;

  const CampaignAdministrationScreen({
    super.key,
    required this.campaignId,
    required this.campaignName,
  });

  @override
  State<CampaignAdministrationScreen> createState() =>
      _CampaignAdministrationScreenState();
}

class _CampaignAdministrationScreenState
    extends State<CampaignAdministrationScreen> {
  bool _isAuthenticating = false;
  bool _isAuthorized = false;

  Future<void> _authenticate() async {
    final masterKey = await MasterKeyDialog.show(context);

    if (masterKey == null || !mounted) return;

    setState(() {
      _isAuthenticating = true;
    });

    try {
      final keyPair =
          await CampaignAuthorizationService.authorizeMaster(
        campaignId: widget.campaignId,
        masterKey: masterKey,
      );

      // Neste primeiro teste, ainda não precisamos assinar
      // nenhuma operação. Por isso, descartamos a chave
      // privada imediatamente após validar a autenticação.
      keyPair.destroy();

      if (!mounted) return;

      setState(() {
        _isAuthorized = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Autenticação realizada com sucesso.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      String message;

      if (error is StateError) {
        message = error.message.toString();
      } else if (error is FormatException) {
        message = error.message;
      } else {
        message = 'Não foi possível autenticar o Mestre.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administração da campanha'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.campaignName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            const Text(
              'As funções administrativas são exclusivas '
              'do Mestre da campanha e exigem autenticação '
              'com a Master Key.',
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed:
                  _isAuthenticating ? null : _authenticate,
              icon: _isAuthenticating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.lock_open),
              label: Text(
                _isAuthenticating
                    ? 'Verificando...'
                    : 'Autenticar como Mestre',
              ),
            ),
            if (_isAuthorized) ...[
              const SizedBox(height: 24),
              const Card(
                child: ListTile(
                  leading: Icon(
                    Icons.verified_user,
                    color: Colors.green,
                  ),
                  title: Text('Autenticação validada'),
                  subtitle: Text(
                    'A Master Key foi validada. '
                    'As funções administrativas serão '
                    'adicionadas nas próximas etapas.',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}