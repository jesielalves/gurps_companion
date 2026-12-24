
import 'package:cryptography/cryptography.dart';

import '../data/campaign_database.dart';
import 'campaign_security_service.dart';

class CampaignAuthorizationService {
  static Future<SimpleKeyPair> authorizeMaster({
    required String campaignId,
    required String masterKey,
  }) async {
    final membership =
        await CampaignDatabase.instance.getMembership(campaignId);

    if (membership == null) {
      throw StateError(
        'Você não possui acesso a esta campanha.',
      );
    }

    final keyBundle =
        await CampaignDatabase.instance.getCampaignKeyBundle(campaignId);

    if (keyBundle == null) {
      throw StateError(
        'Esta campanha não possui dados de segurança.',
      );
    }

    return CampaignSecurityService.unlockCampaignPrivateKey(
      campaignId: campaignId,
      masterKey: masterKey,
      bundle: keyBundle,
    );
  }
}
