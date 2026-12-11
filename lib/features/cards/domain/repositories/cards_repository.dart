import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';

/// Read access to the cards in custody plus the one safe local edit of this
/// task (local notes). Nothing here can change company data or any status.
abstract interface class CardsRepository {
  /// Re-emits whenever the underlying data changes (e.g. after an import).
  Stream<List<CardSummary>> watchCards(CardsQuery query);

  Stream<CardsCounts> watchCounts();

  /// Emits `null` when no card has this id.
  Stream<CardDetails?> watchCardDetails(int cardId);

  /// `null` clears the note.
  Future<void> updateLocalNotes(int cardId, String? notes);

  /// Resolves a card marked as absent from the latest file.
  /// Keeping it preserves `notInLatestFile`; removing it changes custody to
  /// `removed` and preserves all card and local data.
  Future<void> resolveMissingCard(int cardId, {required bool keepInApp});
}
