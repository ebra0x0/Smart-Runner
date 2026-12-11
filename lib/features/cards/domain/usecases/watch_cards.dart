import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';

class WatchCards {
  const WatchCards(this._repository);

  static const int maxLimit = 1000;

  final CardsRepository _repository;

  /// Normalises the query (trimmed search, bounded limit) before it reaches
  /// the repository.
  Stream<List<CardSummary>> call(CardsQuery query) {
    final limit = query.limit < 1
        ? 1
        : (query.limit > maxLimit ? maxLimit : query.limit);
    return _repository.watchCards(
      query.copyWith(searchText: query.searchText.trim(), limit: limit),
    );
  }
}
