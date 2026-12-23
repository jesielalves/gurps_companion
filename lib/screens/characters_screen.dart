import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:cross_file/cross_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import 'package:file_picker/file_picker.dart' as file_picker;

import '../services/character_export_service.dart';
import '../services/character_import_service.dart';
import '../services/character_pdf_service.dart';
import '../models/character.dart';
import '../data/character_database.dart';
import 'character_creation_screen.dart';

class CharactersScreen extends StatefulWidget {
  final String campaignId;
  final String campaignName;

  const CharactersScreen({
    super.key,
    required this.campaignId,
    required this.campaignName,
  });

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

  // Carrega somente os personagens da campanha atual.
  void _loadCharacters() {
    _charactersFuture =
        CharacterDatabase.instance.getCharactersByCampaign(
      widget.campaignId,
    );
  }

  // Atualiza a lista.
  void _refreshCharacters() {
    setState(() {
      _loadCharacters();
    });
  }

  // Abre a tela de criação de personagem.
  Future<void> _createCharacter() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CharacterCreationScreen(
          campaignId: widget.campaignId,
        ),
      ),
    );

    if (!mounted) return;

    _refreshCharacters();
  }

  // Seleciona, valida e importa uma ficha JSON.
  Future<void> _importCharacter() async {
    try {
      // Abre o seletor de arquivos do aparelho.
      final file = await file_picker.FilePicker.pickFile(
        type: file_picker.FileType.custom,
        allowedExtensions: ['json'],
      );

      // Se o usuário cancelar, não faz nada.
      if (file == null) return;

      // Lê o conteúdo do arquivo.
      final bytes = await file.readAsBytes();
      final jsonContent = utf8.decode(bytes);

      // Valida o JSON e transforma os dados em Character.
      final importedCharacter =
          CharacterImportService.importFromJson(jsonContent);

      // Cria uma nova ficha vinculada à campanha atual.
      final character = Character(
        campaignId: widget.campaignId,
        name: importedCharacter.name,
        appearance: importedCharacter.appearance,
        history: importedCharacter.history,
        strength: importedCharacter.strength,
        dexterity: importedCharacter.dexterity,
        intelligence: importedCharacter.intelligence,
        health: importedCharacter.health,
        totalPoints: importedCharacter.totalPoints,
      );

      // Salva no banco de dados local.
      await CharacterDatabase.instance.insertCharacter(character);

      if (!mounted) return;

      // Atualiza a lista de personagens.
      _refreshCharacters();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Personagem "${character.name}" importado com sucesso.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível importar o personagem. '
            'Verifique se o arquivo JSON é válido.',
          ),
        ),
      );
    }
  }

  // Exporta e compartilha a ficha em JSON.
  Future<void> _exportCharacterJson(Character character) async {
    try {
      final jsonContent =
          CharacterExportService.exportToJson(character);

      final safeName = character.name
          .trim()
          .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
          .replaceAll(RegExp(r'\s+'), '_');

      final fileName =
          '${safeName.isEmpty ? 'personagem' : safeName}.json';

      final file = XFile.fromData(
        utf8.encode(jsonContent),
        mimeType: 'application/json',
      );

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
      final pdfBytes =
          await CharacterPdfService.generate(character);

      final safeName = character.name
          .trim()
          .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
          .replaceAll(RegExp(r'\s+'), '_');

      final fileName =
          '${safeName.isEmpty ? 'personagem' : safeName}.pdf';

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

  // Exibe os dados de um personagem.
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

                Text(
                  'Aparência: ${character.appearance.isEmpty ? "Não informada" : character.appearance}',
                ),

                const SizedBox(height: 12),

                Text(
                  'História: ${character.history.isEmpty ? "Não informada" : character.history}',
                ),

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
                Navigator.pop(dialogContext);

                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CharacterCreationScreen(
                      character: character,
                      campaignId: widget.campaignId,
                    ),
                  ),
                );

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

  // Confirma e executa a exclusão.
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
        title: Text(widget.campaignName),
        actions: [
          IconButton(
            onPressed: _importCharacter,
            icon: const Icon(Icons.person_add_alt_1),
            tooltip: 'Importar personagem',
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createCharacter,
        icon: const Icon(Icons.person_add),
        label: const Text('Novo personagem'),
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
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Nenhum personagem nesta campanha ainda.\n\n'
                  'Utilize o botão abaixo para criar uma ficha ou '
                  'o botão superior para importar um personagem.',
                  textAlign: TextAlign.center,
                ),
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