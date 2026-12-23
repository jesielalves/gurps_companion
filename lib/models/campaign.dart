
class Campaign {
  // Identificador único da campanha.
  // Será utilizado para relacionar os personagens à campanha.
  final String id;

  // Nome escolhido pelo criador.
  final String name;

  // Data e horário de criação.
  final DateTime createdAt;

  Campaign({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  // Converte a campanha para um Map.
  // Isso permitirá armazená-la no SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  // Reconstrói uma campanha a partir de um Map.
  factory Campaign.fromMap(Map<String, dynamic> map) {
    return Campaign(
      id: map['id'] as String,
      name: map['name'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}
