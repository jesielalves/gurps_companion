
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart' as file_picker;

import 'character_creation_screen.dart';
import 'characters_screen.dart';
import '../widgets/menu_card.dart';
import 'feature_screen.dart';
import '../data/character_database.dart';
import '../services/character_import_service.dart';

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

  
  // Seleciona, valida e importa um personagem.
  Future<void> importCharacter(BuildContext context) async {
    try {
      // Abre o seletor para escolher um único arquivo JSON.
      final file = await file_picker.FilePicker.pickFile(
        type: file_picker.FileType.custom,
        allowedExtensions: ['json'],
      );

      // Se o jogador cancelar, encerra a operação.
      if (file == null) return;

      // Lê o conteúdo do arquivo.
      final bytes = await file.readAsBytes();

      // Converte os bytes em texto.
      final jsonContent = utf8.decode(bytes);

      // Valida e cria o objeto Character.
      final character =
          CharacterImportService.importFromJson(jsonContent);

      // Salva o personagem no banco de dados local.
      await CharacterDatabase.instance.insertCharacter(character);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Personagem "${character.name}" importado com sucesso!',
          ),
        ),
      );
    } on FormatException catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Arquivo inválido: ${error.message}'),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível importar o personagem.',
          ),
        ),
      );
    }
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
                    builder: (context) =>
                        const CharacterCreationScreen(),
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
                importCharacter(context);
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
