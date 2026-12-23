import 'package:material_ui/material_ui.dart';

import '../data/campaign_database.dart';
import '../models/campaign.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Minhas campanhas'),
        centerTitle: true,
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
                    trailing: const Icon(Icons.chevron_right),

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