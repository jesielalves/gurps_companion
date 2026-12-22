import 'package:material_ui/material_ui.dart';

import 'character_creation_screen.dart';
import 'characters_screen.dart';
import '../widgets/menu_card.dart';
import 'feature_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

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
              icon: Icons.person_add,
              title: 'Novo personagem',
              description: 'Comece a criar uma nova ficha.',

              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const CharacterCreationScreen(),
                ),
               );
              },
            ),

            const SizedBox(height: 12),

            MenuCard(
              icon: Icons.people,
              title: 'Meus personagens',
              description: 'Consulte suas fichas salvas.',

              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CharactersScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            MenuCard(
              icon: Icons.download,
              title: 'Importar personagem',
              description: 'Importe uma ficha compartilhada.',

              onTap: () {
                openFeature(
                  context,
                  'Importar personagem',
                  'Aqui poderemos importar fichas de outros jogadores.',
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