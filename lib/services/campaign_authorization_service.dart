
import 'package:cryptography/cryptography.dart';

import '../data/campaign_database.dart';
import 'campaign_security_service.dart';

class CampaignAuthorizationService {
  /// Autoriza o acesso a uma operação exclusiva do Mestre.
  ///
  /// Verifica o papel do usuário e a Master Key.
  ///
  /// Retorna a chave privada desbloqueada para ser utilizada
  /// na operação administrativa.
  ///
  /// Quem chamar este método deverá destruir a chave privada
  /// com keyPair.destroy() assim que terminar de utilizá-la.
  static Future<SimpleKeyPair> authorizeMaster({
    required String campaignId,
    required String masterKey,
  }) async {
    // 1. Recupera o vínculo do usuário com a campanha.
    final membership =
        await CampaignDatabase.instance.getMembership(
      campaignId,
    );

    if (membership == null) {
      throw StateError(
        'Você não possui acesso a esta campanha.',
      );
    }

    // 2. Confere se o usuário é Mestre.
    if (!membership.isMaster) {
      throw StateError(
        'Esta operação é exclusiva do Mestre da campanha.',
      );
    }

    // 3. Recupera os dados criptográficos.
    final keyBundle =
        await CampaignDatabase.instance.getCampaignKeyBundle(
      campaignId,
    );

    if (keyBundle == null) {
      throw StateError(
        'Esta campanha não possui dados de segurança.',
      );
    }

    // 4. Tenta desbloquear a chave privada.
    // Se a Master Key estiver incorreta, o serviço criptográfico
    // lançará uma FormatException.
    return CampaignSecurityService.unlockCampaignPrivateKey(
      campaignId: campaignId,
      masterKey: masterKey,
      bundle: keyBundle,
    );
  }
}
