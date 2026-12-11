import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';

/// Edits the distributor's own note. Blank text clears the note.
class UpdateCardNotes {
  const UpdateCardNotes(this._repository);

  static const int maxLength = 2000;

  final CardsRepository _repository;

  Future<void> call(int cardId, String text) {
    final trimmed = text.trim();
    final String? notes = trimmed.isEmpty
        ? null
        : (trimmed.length > maxLength
              ? trimmed.substring(0, maxLength)
              : trimmed);
    return _repository.updateLocalNotes(cardId, notes);
  }
}
