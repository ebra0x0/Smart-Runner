import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';

class WatchCardDetails {
  const WatchCardDetails(this._repository);

  final CardsRepository _repository;

  Stream<CardDetails?> call(int cardId) => _repository.watchCardDetails(cardId);
}
