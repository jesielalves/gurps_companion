
import 'package:material_ui/material_ui.dart';
import 'dart:convert';

import 'package:cross_file/cross_file.dart';
import 'package:share_plus/share_plus.dart';

import '../services/character_export_service.dart';
import '../models/character.dart';
import 'character_creation_screen.dart';
import '../data/character_database.dart';
import '../services/character_pdf_service.dart';
import 'package:printing/printing.dart';

class CharactersScreen extends StatefulWidget {
  const CharactersScreen({super.key});

  @override
  State<CharactersScreen> createState() =>
      _CharactersScreenState();
}

class _CharactersScreenState extends State<CharactersScreen> {
  late Future<List<Character>> _charactersFuture;

  @override
  void initState() {
    super.initState();

    _loadCharacters();
  }

  // Carrega os personagens do banco
  void _loadCharacters() {
    _charactersFuture =
        CharacterDatabase.instance.getCharacters();
  }

  // Atualiza a lista
  void _refreshCharacters() {
    setState(() {
      _loadCharacters();
    });
  }


  // Exporta e compartilha a ficha em JSON
  Future<void> _exportCharacterJson(Character character) async {
    try {
      // Converte os dados do personagem em texto JSON.
      final jsonContent =
          CharacterExportService.exportToJson(character);

      // Prepara um nome adequado para o arquivo.
      final safeName = character.name
          .trim()
          .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
          .replaceAll(RegExp(r'\s+'), '_');

      final fileName =
          '${safeName.isEmpty ? 'personagem' : safeName}.json';

      // Transforma o conteúdo JSON em um arquivo compartilhável.
      final file = XFile.fromData(
        utf8.encode(jsonContent),
        mimeType: 'application/json',
      );

      // Abre o menu de compartilhamento do aparelho.
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [fileName],
          title: 'Exportar ficha',
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível exportar o personagem.'),
        ),
      );
    }
  }

  // Gera e compartilha a ficha em PDF.
  Future<void> _exportCharacterPdf(Character character) async {
    try {
      // Gera o documento PDF.
      final pdfBytes =
          await CharacterPdfService.generate(character);

      // Prepara o nome do arquivo.
      final safeName = character.name
          .trim()
          .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
          .replaceAll(RegExp(r'\s+'), '_');

      final fileName =
          '${safeName.isEmpty ? 'personagem' : safeName}.pdf';

      // Abre a interface de compartilhamento do PDF.
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: fileName,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível gerar o PDF.'),
        ),
      );
    }
  }


  // Exibe os dados de um personagem
  void _showCharacterDetails(Character character) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(character.name),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Força - ST: ${character.strength}'),
                Text('Destreza - DX: ${character.dexterity}'),
                Text('Inteligência - IQ: ${character.intelligence}'),
                Text('Vitalidade - HT: ${character.health}'),

                const Divider(),

                Text('Pontos totais: ${character.totalPoints}'),
                Text(
                  'Pontos gastos: ${character.attributePointsSpent}',
                ),
                Text(
                  'Pontos disponíveis: ${character.availablePoints}',
                ),

                const Divider(),

                Text('Aparência: ${character.appearance.isEmpty ? "Não informada" : character.appearance}'),

                const SizedBox(height: 12),

                Text('História: ${character.history.isEmpty ? "Não informada" : character.history}'),

                const Divider(),

                Text('Pontos de vida: ${character.hitPoints}'),
                Text('Pontos de fadiga: ${character.fatiguePoints}'),
                Text('Velocidade básica: ${character.basicSpeed}'),
                Text('Deslocamento básico: ${character.basicMove}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Fechar'),
            ),

            OutlinedButton.icon(
              onPressed: () async {
                await _exportCharacterJson(character);
              },
              icon: const Icon(Icons.share),
              label: const Text('Exportar JSON'),
            ),

            OutlinedButton.icon(
              onPressed: () async {
                await _exportCharacterPdf(character);
              },
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Exportar PDF'),
            ),

            FilledButton.icon(
              onPressed: () async {
                // Fecha a janela de detalhes
                Navigator.pop(dialogContext);

                // Abre a tela de edição
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CharacterCreationScreen(
                      character: character,
                    ),
                  ),
                );

                // Atualiza a lista ao retornar
                if (!mounted) return;

                _refreshCharacters();
              },
              icon: const Icon(Icons.edit),
              label: const Text('Editar'),
            ),
          ],
        );
      },
    );
  }

  // Confirma e executa a exclusão
  Future<void> _deleteCharacter(Character character) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Excluir personagem?'),
          content: Text(
            'Deseja realmente excluir "${character.name}"? '
            'Essa ação não poderá ser desfeita.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirm != true || character.id == null) {
      return;
    }

    await CharacterDatabase.instance.deleteCharacter(character.id!);

    if (!mounted) return;

    _refreshCharacters();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Personagem excluído.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meus personagens'),
      ),

      body: FutureBuilder<List<Character>>(
        future: _charactersFuture,

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Erro ao carregar personagens.'),
            );
          }

          final characters = snapshot.data ?? [];

          if (characters.isEmpty) {
            return const Center(
              child: Text(
                'Nenhum personagem salvo ainda.',
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: characters.length,

            itemBuilder: (context, index) {
              final character = characters[index];

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person),
                  ),

                  title: Text(character.name),

                  subtitle: Text(
                    'ST ${character.strength} | '
                    'DX ${character.dexterity} | '
                    'IQ ${character.intelligence} | '
                    'HT ${character.health}',
                  ),

                  onTap: () {
                    _showCharacterDetails(character);
                  },

                  trailing: IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),

                    tooltip: 'Excluir personagem',

                    onPressed: () {
                      _deleteCharacter(character);
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}