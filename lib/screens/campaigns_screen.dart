import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart' as file_picker;

import 'campaign_administration_screen.dart';
import '../data/campaign_database.dart';
import '../models/campaign.dart';
import '../services/campaign_export_service.dart';
import '../services/campaign_import_service.dart';
import 'characters_screen.dart';

class CampaignsScreen extends StatefulWidget {
  const CampaignsScreen({super.key});

  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> {
  late Future<List<Campaign>> _campaignsFuture;

  @override
  void initState() {
    super.initState();
    _loadCampaigns();
  }

  // Carrega as campanhas salvas.
  void _loadCampaigns() {
    _campaignsFuture = CampaignDatabase.instance.getCampaigns();
  }

  // Atualiza a lista de campanhas.
  Future<void> _refreshCampaigns() async {
    setState(() {
      _loadCampaigns();
    });

    await _campaignsFuture;
  }

  // Importa uma campanha a partir de um arquivo JSON.
  Future<void> _importCampaign() async {
    try {
      // 1. Abre o seletor de arquivos.
      final file = await file_picker.FilePicker.pickFile(
        type: file_picker.FileType.custom,
        allowedExtensions: ['json'],
      );

      // Se o usuário cancelar, não faz nada.
      if (file == null) return;

      // 2. Lê o conteúdo do arquivo.
      final bytes = await file.readAsBytes();
      final jsonContent = utf8.decode(bytes);

      // 3. Valida o JSON e recupera os dados.
      final importedCampaign =
          CampaignImportService.importFromJson(jsonContent);

      // 4. Salva a campanha como jogador neste aparelho.
      await CampaignDatabase.instance.importCampaign(
        campaign: importedCampaign.campaign,
        keyBundle: importedCampaign.keyBundle,
      );

      if (!mounted) return;

      // 5. Atualiza a lista.
      setState(() {
        _loadCampaigns();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Campanha "${importedCampaign.campaign.name}" '
            'importada com sucesso.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      final message = error is StateError
          ? error.message.toString()
          : 'Não foi possível importar a campanha. '
              'Verifique se o arquivo é válido.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
    }
  }

  // Exporta e compartilha uma campanha em JSON.
  Future<void> _exportCampaign(Campaign campaign) async {
    try {
      // 1. Recupera os dados criptográficos da campanha.
      final keyBundle =
          await CampaignDatabase.instance.getCampaignKeyBundle(
        campaign.id,
      );

      if (keyBundle == null) {
        throw const FormatException(
          'Esta campanha não possui dados de segurança '
          'para exportação.',
        );
      }

      // 2. Monta o JSON da campanha.
      final jsonContent = CampaignExportService.exportToJson(
        campaign: campaign,
        keyBundle: keyBundle,
      );

      // 3. Prepara um nome seguro para o arquivo.
      final safeName = campaign.name
          .trim()
          .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
          .replaceAll(RegExp(r'\s+'), '_');

      final fileName =
          '${safeName.isEmpty ? 'campanha' : safeName}.json';

      // 4. Converte o JSON em um arquivo compartilhável.
      final file = XFile.fromData(
        utf8.encode(jsonContent),
        mimeType: 'application/json',
      );

      // 5. Abre o menu de compartilhamento do aparelho.
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [fileName],
          title: 'Exportar campanha',
        ),
      );
    } catch (error) {
      if (!mounted) return;

      final message = error is FormatException
          ? error.message
          : 'Não foi possível exportar a campanha.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Minhas campanhas'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _importCampaign,
            icon: const Icon(Icons.file_download),
            tooltip: 'Importar campanha',
          ),
        ],
      ),

      body: FutureBuilder<List<Campaign>>(
        future: _campaignsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Não foi possível carregar as campanhas.',
              ),
            );
          }

          final campaigns = snapshot.data ?? [];

          if (campaigns.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Você ainda não possui campanhas.\n\n'
                  'Crie uma campanha ou importe uma campanha compartilhada '
                  'para começar.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshCampaigns,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: campaigns.length,
              itemBuilder: (context, index) {
                final campaign = campaigns[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const Icon(Icons.auto_stories),

                    title: Text(campaign.name),

                    subtitle: Text(
                      'Criada em '
                      '${campaign.createdAt.day}/'
                      '${campaign.createdAt.month}/'
                      '${campaign.createdAt.year}',
                    ),

                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.admin_panel_settings),
                          tooltip: 'Administração da campanha',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CampaignAdministrationScreen(
                                  campaignId: campaign.id,
                                  campaignName: campaign.name,
                                ),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.share),
                          tooltip: 'Exportar campanha',
                          onPressed: () {
                            _exportCampaign(campaign);
                          },
                        ),
                      ],
                    ),

                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CharactersScreen(
                            campaignId: campaign.id,
                            campaignName: campaign.name,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}