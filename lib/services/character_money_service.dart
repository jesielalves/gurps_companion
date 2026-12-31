
class CharacterMoneyService {
  static const int standardStartingMoney = 1000;

  static int calculateStartingMoney({
    String? wealthAdvantage,
    String? povertyDisadvantage,
  }) {
    if (wealthAdvantage != null && povertyDisadvantage != null) {
      throw ArgumentError(
        'Riqueza e Pobreza não podem ser selecionadas simultaneamente.',
      );
    }

    if (povertyDisadvantage != null) {
      switch (povertyDisadvantage) {
        case 'Pobreza (Miserável)':
          return 0;
        case 'Pobreza (Pobre)':
          return 200;
        case 'Pobreza (Estável)':
          return 500;
        default:
          throw ArgumentError('Nível de Pobreza não reconhecido.');
      }
    }

    if (wealthAdvantage == null) {
      return standardStartingMoney;
    }

    switch (wealthAdvantage) {
      case 'Riqueza (Confortável)':
        return 2000;
      case 'Riqueza (Rico)':
        return 5000;
      case 'Riqueza (Muito Rico)':
        return 20000;
      case 'Riqueza (Podre de Rico)':
        return 100000;
      default:
        throw ArgumentError('Nível de Riqueza não reconhecido.');
    }
  }
}
