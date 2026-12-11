import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/domain/usecases/update_card_notes.dart';
import 'package:smart_runner/features/cards/domain/usecases/watch_card_details.dart';
import 'package:smart_runner/features/cards/presentation/cubit/card_details_state.dart';

class CardDetailsCubit extends Cubit<CardDetailsState> {
  CardDetailsCubit({
    required int cardId,
    required WatchCardDetails watchDetails,
    required UpdateCardNotes updateNotes,
  }) : _cardId = cardId,
       _watchDetails = watchDetails,
       _updateNotes = updateNotes,
       super(const CardDetailsState());

  factory CardDetailsCubit.fromRepository(
    CardsRepository repository,
    int cardId,
  ) => CardDetailsCubit(
    cardId: cardId,
    watchDetails: WatchCardDetails(repository),
    updateNotes: UpdateCardNotes(repository),
  );

  final int _cardId;
  final WatchCardDetails _watchDetails;
  final UpdateCardNotes _updateNotes;
  StreamSubscription<CardDetails?>? _sub;

  void start() {
    unawaited(_sub?.cancel());
    emit(const CardDetailsState());
    _sub = _watchDetails(_cardId).listen(
      (details) => emit(
        details == null
            ? const CardDetailsState(status: CardDetailsStatus.notFound)
            : CardDetailsState(
                status: CardDetailsStatus.loaded,
                details: details,
              ),
      ),
      onError: (Object _, StackTrace __) =>
          emit(const CardDetailsState(status: CardDetailsStatus.failure)),
    );
  }

  /// Saves the local note. Returns whether it succeeded.
  Future<bool> saveNotes(String text) async {
    try {
      await _updateNotes(_cardId, text);
      return true;
    } catch (_) {
      // The repository already logged it.
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
