import 'dart:async';

import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/domain/follow_up_time.dart';
import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';

CardSummary buildSummary({
  int id = 1,
  String zip5 = 'AB12C',
  String? customerName = 'Ahmed Ali',
  String? issueText = 'Bank A Debit',
  String? companyAddress = 'Company street 1',
  String? localAddress,
  String? importedStatus,
  String? finalDateRaw,
  CustodyStatus custodyStatus = CustodyStatus.inCustody,
  DeliveryDestination destination = DeliveryDestination.customer,
  CardOrigin origin = CardOrigin.imported,
  bool isUrgent = false,
  CardFollowUpSummary? followUp,
}) => CardSummary(
  id: id,
  zip5: zip5,
  customerName: customerName,
  issueText: issueText,
  companyAddress: companyAddress,
  localAddress: localAddress,
  importedStatus: importedStatus,
  finalDateRaw: finalDateRaw,
  custodyStatus: custodyStatus,
  destination: destination,
  origin: origin,
  isUrgent: isUrgent,
  followUp: followUp,
);

CardDetails buildDetails({
  int id = 1,
  String zip5 = 'AB12C',
  String? localNotes,
  List<LocalAddressInfo> localAddresses = const [],
  CustodyStatus custodyStatus = CustodyStatus.inCustody,
}) => CardDetails(
  id: id,
  zip5: zip5,
  customerName: 'Ahmed Ali',
  companyAddress: 'Company street 1',
  custodyStatus: custodyStatus,
  destination: DeliveryDestination.customer,
  origin: CardOrigin.imported,
  isUrgent: false,
  localNotes: localNotes,
  localAddresses: localAddresses,
);

/// In-memory repository for cubit and widget tests.
class FakeCardsRepository implements CardsRepository {
  FakeCardsRepository({List<CardSummary> cards = const []})
    : cards = List.of(cards);

  final List<CardSummary> cards;
  final Map<int, CardDetails> detailsById = {};
  final List<CardsQuery> queries = [];
  final List<({int id, String? notes})> savedNotes = [];
  final List<({int id, bool keepInApp})> resolvedMissingCards = [];
  final List<int> removedMissingCards = [];

  Object? error;
  bool neverEmits = false;
  bool failSavingNotes = false;
  bool failRemovingCards = false;

  @override
  Stream<List<CardSummary>> watchCards(CardsQuery query) {
    queries.add(query);
    if (error != null) return Stream.error(error!);
    if (neverEmits) return StreamController<List<CardSummary>>().stream;
    final text = query.searchText.toLowerCase();
    final result = cards
        .where((c) => query.custodyStatuses.contains(c.custodyStatus))
        .where(
          (c) =>
              query.destination == null || c.destination == query.destination,
        )
        .where(
          (c) =>
              text.isEmpty ||
              c.zip5.toLowerCase().contains(text) ||
              (c.customerName ?? '').toLowerCase().contains(text) ||
              (c.issueText ?? '').toLowerCase().contains(text),
        )
        .where((c) {
          switch (query.followUpFilter) {
            case CardFollowUpFilter.all:
              return true;
            case CardFollowUpFilter.hasPending:
              return c.followUp != null;
            case CardFollowUpFilter.overdue:
              return c.followUp?.category == FollowUpTimeCategory.overdue;
            case CardFollowUpFilter.dueToday:
              return c.followUp?.category == FollowUpTimeCategory.today;
          }
        })
        .take(query.limit)
        .toList();
    return Stream.value(result);
  }

  @override
  Stream<CardsCounts> watchCounts() => Stream.value(
    CardsCounts(
      inCustody: cards
          .where(
            (c) =>
                c.custodyStatus == CustodyStatus.inCustody ||
                c.custodyStatus == CustodyStatus.notInLatestFile,
          )
          .length,
      notInLatestFile: cards
          .where((c) => c.custodyStatus == CustodyStatus.notInLatestFile)
          .length,
    ),
  );

  @override
  Stream<CardDetails?> watchCardDetails(int cardId) =>
      Stream.value(detailsById[cardId]);

  @override
  Future<void> updateLocalNotes(int cardId, String? notes) async {
    if (failSavingNotes) throw StateError('save failed');
    savedNotes.add((id: cardId, notes: notes));
  }

  @override
  Future<void> resolveMissingCard(int cardId, {required bool keepInApp}) async {
    resolvedMissingCards.add((id: cardId, keepInApp: keepInApp));
  }

  @override
  Future<int> removeMissingCardsFromCustody(List<int> cardIds) async {
    if (failRemovingCards) throw StateError('remove failed');
    final selected = cardIds.toSet();
    final eligibleCards = cards
        .where(
          (card) =>
              selected.contains(card.id) &&
              card.custodyStatus == CustodyStatus.notInLatestFile,
        )
        .toList();
    removedMissingCards.addAll(eligibleCards.map((card) => card.id));
    for (var index = 0; index < cards.length; index++) {
      final card = cards[index];
      if (removedMissingCards.contains(card.id)) {
        cards[index] = buildSummary(
          id: card.id,
          zip5: card.zip5,
          customerName: card.customerName,
          issueText: card.issueText,
          companyAddress: card.companyAddress,
          localAddress: card.localAddress,
          importedStatus: card.importedStatus,
          finalDateRaw: card.finalDateRaw,
          custodyStatus: CustodyStatus.removed,
          destination: card.destination,
          origin: card.origin,
          isUrgent: card.isUrgent,
          followUp: card.followUp,
        );
      }
    }
    return eligibleCards.length;
  }
}
