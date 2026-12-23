
import 'campaign.dart';

// Define os papéis possíveis em uma campanha.
enum CampaignRole {
  master,
  player,
}

class CampaignMembership {
  // Identifica a campanha à qual o usuário pertence.
  final String campaignId;

  // Define se o usuário é Mestre ou jogador.
  final CampaignRole role;

  CampaignMembership({
    required this.campaignId,
    required this.role,
  });

  // Verifica se o usuário é o Mestre.
  bool get isMaster => role == CampaignRole.master;

  // Converte os dados para armazenamento local.
  Map<String, dynamic> toMap() {
    return {
      'campaignId': campaignId,
      'role': role.name,
    };
  }

  // Reconstrói os dados armazenados.
  factory CampaignMembership.fromMap(
    Map<String, dynamic> map,
  ) {
    return CampaignMembership(
      campaignId: map['campaignId'] as String,
      role: CampaignRole.values.byName(
        map['role'] as String,
      ),
    );
  }
}
