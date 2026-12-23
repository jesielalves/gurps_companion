
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/character.dart';

class CharacterPdfService {
  static Future<Uint8List> generate(Character character) async {
    // Cria um novo documento PDF.
    final pdf = pw.Document();

    // Obtém a data atual.
    final now = DateTime.now();
    final date =
        '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}';

    // Adiciona o conteúdo ao documento.
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),

        // Rodapé exibido em todas as páginas.
        footer: (context) {
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 16),
            child: pw.Text(
              'GURPS Companion - Página '
              '${context.pageNumber} de ${context.pagesCount}',
              style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey600,
              ),
            ),
          );
        },

        build: (context) {
          return [
            // Cabeçalho.
            pw.Text(
              'GURPS COMPANION',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blueGrey800,
              ),
            ),

            pw.SizedBox(height: 4),

            pw.Text(
              'Ficha de personagem',
              style: const pw.TextStyle(
                fontSize: 11,
                color: PdfColors.grey700,
              ),
            ),

            pw.SizedBox(height: 20),

            // Nome do personagem.
            _sectionTitle('IDENTIFICAÇÃO'),

            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(
                  color: PdfColors.grey400,
                ),
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Text(
                character.name,
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),

            pw.SizedBox(height: 20),

            // Atributos básicos.
            _sectionTitle('ATRIBUTOS BÁSICOS'),

            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColors.grey400,
              ),
              children: [
                _attributeRow(
                  'Força - ST',
                  character.strength,
                  'Destreza - DX',
                  character.dexterity,
                ),
                _attributeRow(
                  'Inteligência - IQ',
                  character.intelligence,
                  'Vitalidade - HT',
                  character.health,
                ),
              ],
            ),

            pw.SizedBox(height: 20),

            // Pontuação.
            _sectionTitle('PONTUAÇÃO'),

            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColors.grey400,
              ),
              children: [
                _pointsRow(
                  'Pontos totais',
                  character.totalPoints,
                  'Pontos gastos',
                  character.attributePointsSpent,
                ),
                _pointsRow(
                  'Pontos disponíveis',
                  character.availablePoints,
                  '',
                  null,
                ),
              ],
            ),

            pw.SizedBox(height: 20),

            // Características derivadas.
            _sectionTitle('CARACTERÍSTICAS DERIVADAS'),

            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColors.grey400,
              ),
              children: [
                _derivedRow(
                  'Pontos de vida',
                  character.hitPoints.toString(),
                  'Pontos de fadiga',
                  character.fatiguePoints.toString(),
                ),
                _derivedRow(
                  'Velocidade básica',
                  character.basicSpeed.toStringAsFixed(2),
                  'Deslocamento básico',
                  character.basicMove.toString(),
                ),
              ],
            ),

            pw.SizedBox(height: 20),

            // Aparência.
            _sectionTitle('APARÊNCIA'),

            _descriptionBox(character.appearance),

            pw.SizedBox(height: 20),

            // História.
            _sectionTitle('HISTÓRIA'),

            _descriptionBox(character.history),

            pw.SizedBox(height: 24),

            // Data de geração.
            pw.Text(
              'Documento gerado em $date',
              style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey600,
              ),
            ),
          ];
        },
      ),
    );

    // Converte o documento em bytes.
    return pdf.save();
  }

  // Cria os títulos das seções.
  static pw.Widget _sectionTitle(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.blueGrey800,
        ),
      ),
    );
  }

  // Cria uma linha com dois atributos.
  static pw.TableRow _attributeRow(
    String label1,
    int value1,
    String label2,
    int value2,
  ) {
    return pw.TableRow(
      children: [
        _tableCell(label1),
        _tableCell(value1.toString(), bold: true),
        _tableCell(label2),
        _tableCell(value2.toString(), bold: true),
      ],
    );
  }

  // Cria uma linha de pontuação.
  static pw.TableRow _pointsRow(
    String label1,
    int value1,
    String label2,
    int? value2,
  ) {
    return pw.TableRow(
      children: [
        _tableCell(label1),
        _tableCell(value1.toString(), bold: true),
        _tableCell(label2),
        _tableCell(value2?.toString() ?? ''),
      ],
    );
  }

  // Cria uma linha de características derivadas.
  static pw.TableRow _derivedRow(
    String label1,
    String value1,
    String label2,
    String value2,
  ) {
    return pw.TableRow(
      children: [
        _tableCell(label1),
        _tableCell(value1, bold: true),
        _tableCell(label2),
        _tableCell(value2, bold: true),
      ],
    );
  }

  // Cria uma célula de tabela.
  static pw.Widget _tableCell(
    String text, {
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight:
              bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  // Cria uma área para textos descritivos.
  static pw.Widget _descriptionBox(String text) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
          color: PdfColors.grey400,
        ),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Text(
        text.isEmpty ? 'Não informada.' : text,
        style: const pw.TextStyle(
          fontSize: 10,
          lineSpacing: 3,
        ),
      ),
    );
  }
}
