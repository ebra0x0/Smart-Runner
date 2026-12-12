import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';

/// Read access to cards plus safe local edits to notes and custody decisions.
/// Company data is never changed.
abstract interface class CardsRepository {
  /// Re-emits whenever the underlying data changes (e.g. after an import).
  Stream<List<CardSummary>> watchCards(CardsQuery query);

  Stream<CardsCounts> watchCounts();

  /// Emits `null` when no card has this id.
  Stream<CardDetails?> watchCardDetails(int cardId);

  /// `null` clears the note.
  Future<void> updateLocalNotes(int cardId, String? notes);

  /// Resolves a card marked as absent from the latest file.
  /// Keeping it leaves its custody state unchanged; removing it changes
  /// custody to `removed` and preserves all card and local data.
  Future<void> resolveMissingCard(int cardId, {required bool keepInApp});

  /// Removes eligible reconciliation cards from active custody without
  /// deleting their records or local data. Returns the number changed.
  Future<int> removeMissingCardsFromCustody(List<int> cardIds);
}
