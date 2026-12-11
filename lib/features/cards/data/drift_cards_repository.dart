import 'dart:async';

import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';

/// Drift implementation. Search, filtering, ordering and limiting all run in
/// SQL; the only write is the local note, which never touches company columns.
///
/// Log messages are static: no customer data ever reaches the logger.
class DriftCardsRepository implements CardsRepository {
  DriftCardsRepository({
    required AppDatabase database,
    required AppLogger logger,
  }) : _db = database,
       _logger = logger;

  final AppDatabase _db;
  final AppLogger _logger;

  @override
  Stream<List<CardSummary>> watchCards(CardsQuery query) {
    final changes = _db
        .customSelect('SELECT 1', readsFrom: {_db.cards, _db.localAddresses})
        .watch();
    return _logged(
      changes.asyncMap((_) => _loadCards(query)),
      'Cards list query failed',
    );
  }

  Future<List<CardSummary>> _loadCards(CardsQuery query) async {
    final rows =
        await (_db.select(_db.cards)
              ..where((c) => _matches(c, query))
              ..orderBy([(c) => OrderingTerm.asc(c.normalizedZip5)])
              ..limit(query.limit))
            .get();
    final corrected = await _latestCorrectedAddresses([
      for (final row in rows) row.id,
    ]);
    return [for (final row in rows) _toSummary(row, corrected[row.id])];
  }

  Expression<bool> _matches($CardsTable c, CardsQuery query) {
    Expression<bool> expr = c.custodyStatus.isInValues(
      query.custodyStatuses.toList(),
    );
    final destination = query.destination;
    if (destination != null) {
      expr = expr & c.destination.equalsValue(destination);
    }
    final text = query.searchText;
    if (text.isNotEmpty) {
      expr =
          expr &
          (c.normalizedZip5.contains(text) |
              c.customerNameRaw.contains(text) |
              c.issueTextRaw.contains(text) |
              c.issueRaw.contains(text));
    }
    return expr;
  }

  Future<Map<int, String>> _latestCorrectedAddresses(List<int> cardIds) async {
    if (cardIds.isEmpty) return const {};
    final rows =
        await (_db.select(_db.localAddresses)
              ..where(
                (a) =>
                    a.cardId.isIn(cardIds) &
                    a.kind.equalsValue(LocalAddressKind.corrected),
              )
              ..orderBy([
                (a) => OrderingTerm.asc(a.createdAt),
                (a) => OrderingTerm.asc(a.id),
              ]))
            .get();
    // Ascending order: the last row per card is the latest correction.
    return {for (final row in rows) row.cardId: row.address};
  }

  CardSummary _toSummary(Card row, String? localAddress) {
    return CardSummary(
      id: row.id,
      zip5: row.normalizedZip5,
      customerName: row.customerNameRaw,
      issueText: row.issueTextRaw,
      companyAddress: row.companyAddressRaw,
      localAddress: localAddress,
      importedStatus: row.sorResultRaw,
      finalDateRaw: row.finalRaw,
      custodyStatus: row.custodyStatus,
      destination: row.destination,
      origin: row.origin,
      isUrgent: row.isUrgent,
    );
  }

  @override
  Stream<CardsCounts> watchCounts() {
    final cards = _db.cards;
    final inCustody = cards.id.count(
      filter: cards.custodyStatus.equalsValue(CustodyStatus.inCustody),
    );
    final missing = cards.id.count(
      filter: cards.custodyStatus.equalsValue(CustodyStatus.notInLatestFile),
    );
    final query = _db.selectOnly(cards)..addColumns([inCustody, missing]);
    return _logged(
      query.watchSingle().map(
        (row) => CardsCounts(
          inCustody: row.read(inCustody) ?? 0,
          notInLatestFile: row.read(missing) ?? 0,
        ),
      ),
      'Cards counts query failed',
    );
  }

  @override
  Stream<CardDetails?> watchCardDetails(int cardId) {
    final changes = _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.cards,
            _db.localAddresses,
            _db.cardPhones,
            _db.appointments,
            _db.contactAttempts,
            _db.deliveryAttempts,
            _db.closingRecords,
          },
        )
        .watch();
    return _logged(
      changes.asyncMap((_) => _loadDetails(cardId)),
      'Card details query failed',
    );
  }

  Future<CardDetails?> _loadDetails(int cardId) async {
    final row = await (_db.select(
      _db.cards,
    )..where((c) => c.id.equals(cardId))).getSingleOrNull();
    if (row == null) return null;

    final addresses =
        await (_db.select(_db.localAddresses)
              ..where((a) => a.cardId.equals(cardId))
              ..orderBy([
                (a) => OrderingTerm.desc(a.createdAt),
                (a) => OrderingTerm.desc(a.id),
              ]))
            .get();
    final phones =
        await (_db.select(_db.cardPhones)
              ..where((p) => p.cardId.equals(cardId))
              ..orderBy([(p) => OrderingTerm.asc(p.id)]))
            .get();
    final appointment =
        await (_db.select(_db.appointments)
              ..where((a) => a.cardId.equals(cardId))
              ..where((a) => a.isActive.equals(true))
              ..orderBy([
                (a) => OrderingTerm.desc(a.updatedAt),
                (a) => OrderingTerm.desc(a.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    final closing =
        await (_db.select(_db.closingRecords)
              ..where((r) => r.cardId.equals(cardId))
              ..orderBy([(r) => OrderingTerm.desc(r.id)])
              ..limit(1))
            .getSingleOrNull();

    final contactCount = _db.contactAttempts.id.count();
    final contactRow =
        await (_db.selectOnly(_db.contactAttempts)
              ..addColumns([contactCount])
              ..where(_db.contactAttempts.cardId.equals(cardId)))
            .getSingle();
    final deliveryCount = _db.deliveryAttempts.id.count();
    final deliveryRow =
        await (_db.selectOnly(_db.deliveryAttempts)
              ..addColumns([deliveryCount])
              ..where(_db.deliveryAttempts.cardId.equals(cardId)))
            .getSingle();

    return CardDetails(
      id: row.id,
      zip5: row.normalizedZip5,
      customerName: row.customerNameRaw,
      issueCode: row.issueRaw,
      issueText: row.issueTextRaw,
      issueType: row.issueTypeRaw,
      runner: row.runnerRaw,
      companyAddress: row.companyAddressRaw,
      sorResult: row.sorResultRaw,
      sorDate: row.sorDateRaw,
      ccResult: row.ccResultRaw,
      ccApp: row.ccAppRaw,
      receiving: row.receivingRaw,
      firstDay: row.firstDayRaw,
      finalDate: row.finalRaw,
      finalGov: row.finalGovRaw,
      custodyStatus: row.custodyStatus,
      destination: row.destination,
      origin: row.origin,
      isUrgent: row.isUrgent,
      localNotes: row.localNotes,
      localAddresses: [
        for (final a in addresses)
          LocalAddressInfo(kind: a.kind, address: a.address, note: a.note),
      ],
      phones: [for (final p in phones) PhoneInfo(phone: p.phone, note: p.note)],
      appointment: appointment == null
          ? null
          : AppointmentInfo(
              date: appointment.appointmentDate,
              source: appointment.source,
              isMandatory: appointment.isMandatory,
              addressLabel: appointment.addressLabel,
              note: appointment.note,
              createdVia: appointment.createdVia,
            ),
      contactAttemptCount: contactRow.read(contactCount) ?? 0,
      deliveryAttemptCount: deliveryRow.read(deliveryCount) ?? 0,
      closing: closing == null
          ? null
          : ClosingInfo(
              outcome: closing.outcome,
              closedInCompanySystem: closing.closedInCompanySystem,
              voucherHandedOver: closing.voucherHandedOver,
              returnReason: closing.returnReason,
            ),
    );
  }

  @override
  Future<void> updateLocalNotes(int cardId, String? notes) async {
    try {
      await (_db.update(_db.cards)..where((c) => c.id.equals(cardId))).write(
        CardsCompanion(
          localNotes: Value(notes),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } catch (error, stackTrace) {
      _logger.error(
        'Saving local note failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<void> resolveMissingCard(int cardId, {required bool keepInApp}) async {
    try {
      await (_db.update(_db.cards)..where((c) => c.id.equals(cardId))).write(
        CardsCompanion(
          custodyStatus: Value(
            keepInApp ? CustodyStatus.notInLatestFile : CustodyStatus.removed,
          ),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } catch (error, stackTrace) {
      _logger.error(
        'Resolving missing card failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Stream<T> _logged<T>(Stream<T> source, String message) {
    return source.transform(
      StreamTransformer<T, T>.fromHandlers(
        handleError: (error, stackTrace, sink) {
          _logger.error(message, error: error, stackTrace: stackTrace);
          sink.addError(error, stackTrace);
        },
      ),
    );
  }
}
