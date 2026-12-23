
import 'dart:math';

/// Gera um identificador único no formato UUID versão 4.
String generateUuid() {
  final random = Random.secure();

  String segment(int length) {
    return List.generate(
      length,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }

  return '${segment(8)}-'
      '${segment(4)}-'
      '4${segment(3)}-'
      '${(8 + random.nextInt(4)).toRadixString(16)}${segment(3)}-'
      '${segment(12)}';
}
