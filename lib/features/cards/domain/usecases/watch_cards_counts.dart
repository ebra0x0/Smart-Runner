import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';

class WatchCardsCounts {
  const WatchCardsCounts(this._repository);

  final CardsRepository _repository;

  Stream<CardsCounts> call() => _repository.watchCounts();
}
