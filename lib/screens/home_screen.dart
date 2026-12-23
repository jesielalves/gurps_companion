import 'package:material_ui/material_ui.dart';

import '../widgets/menu_card.dart';
import 'feature_screen.dart';
import 'campaigns_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Abre uma tela informativa para funcionalidades ainda não implementadas.
  void openFeature(
    BuildContext context,
    String title,
    String description,
    IconData icon,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FeatureScreen(
          title: title,
          description: description,
          icon: icon,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GURPS Companion'),
        centerTitle: true,
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 16),

            const Icon(
              Icons.auto_stories,
              size: 64,
            ),

            const SizedBox(height: 12),

            Text(
              'GURPS COMPANION - Versão alfa',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 32),

            MenuCard(
              icon: Icons.people,
              title: 'Minhas campanhas',
              description: 'Consulte suas campanhas e personagens.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CampaignsScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            MenuCard(
              icon: Icons.add_circle,
              title: 'Criar campanha',
              description: 'Crie uma campanha e torne-se o Mestre.',
              onTap: () {
                openFeature(
                  context,
                  'Criar campanha',
                  'A criação de campanhas será disponibilizada '
                      'após a implementação da Master Key e da '
                      'proteção criptográfica.',
                  Icons.add_circle,
                );
              },
            ),

            const SizedBox(height: 12),

            MenuCard(
              icon: Icons.download,
              title: 'Importar campanha',
              description: 'Importe uma campanha compartilhada.',
              onTap: () {
                openFeature(
                  context,
                  'Importar campanha',
                  'A importação de campanhas será disponibilizada '
                      'após a implementação do formato de exportação.',
                  Icons.download,
                );
              },
            ),

            const SizedBox(height: 12),

            MenuCard(
              icon: Icons.settings,
              title: 'Configurações',
              description: 'Personalize o aplicativo.',
              onTap: () {
                openFeature(
                  context,
                  'Configurações',
                  'Aqui ficarão as preferências do aplicativo.',
                  Icons.settings,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}