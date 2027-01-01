
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import 'package:file_picker/file_picker.dart' as file_picker;

import '../services/character_export_service.dart';
import '../services/character_import_service.dart';
import '../services/character_pdf_service.dart';
import '../models/character.dart';
import '../data/character_database.dart';
import 'character_creation_screen.dart';
import 'character_view_screen.dart';

class CharactersScreen extends StatefulWidget {
  final String campaignId;
  final String campaignName;

  const CharactersScreen({
    super.key,
    required this.campaignId,
    required this.campaignName,
  });

  @override
  State<CharactersScreen> createState() => _CharactersScreenState();
}

class _CharactersScreenState extends State<CharactersScreen> {
  late Future<List<Character>> _charactersFuture;

  @override
  void initState() {
    super.initState();
    _loadCharacters();
  }

  void _loadCharacters() {
    _charactersFuture =
        CharacterDatabase.instance.getCharactersByCampaign(
      widget.campaignId,
    );
  }

  void _refreshCharacters() {
    setState(() {
      _loadCharacters();
    });
  }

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

  Future<void> _importCharacter() async {
    try {
      final file = await file_picker.FilePicker.pickFile(
        type: file_picker.FileType.custom,
        allowedExtensions: ['json'],
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();
      final jsonContent = utf8.decode(bytes);

      final importedCharacter =
          CharacterImportService.importFromJson(jsonContent);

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

      await CharacterDatabase.instance.insertCharacter(character);

      if (!mounted) return;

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

  Future<void> _showCharacterDetails(Character character) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CharacterViewScreen(
          character: character,
          onExportJson: () => _exportCharacterJson(character),
          onExportPdf: () => _exportCharacterPdf(character),
          onEdit: () async {
            Navigator.pop(context);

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
        ),
      ),
    );

    if (!mounted) return;

    _refreshCharacters();
  }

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
