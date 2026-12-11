import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';

class ResolveMissingCard {
  const ResolveMissingCard(this._repository);

  final CardsRepository _repository;

  Future<void> call(int cardId, {required bool keepInApp}) {
    return _repository.resolveMissingCard(cardId, keepInApp: keepInApp);
  }
}
