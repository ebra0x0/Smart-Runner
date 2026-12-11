import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/domain/follow_up_time.dart';

class CardFollowUpSummary {
  const CardFollowUpSummary({
    required this.dueAt,
    required this.category,
    this.title,
  });

  final DateTime dueAt;
  final FollowUpTimeCategory category;
  final String? title;
}

/// Read model for one row of the Cards list.
///
/// Company (imported) values and local values are kept in separate fields:
/// [companyAddress] is the original company address, [localAddress] is the
/// latest locally corrected one. Neither replaces the other.
class CardSummary {
  const CardSummary({
    required this.id,
    required this.zip5,
    required this.custodyStatus,
    required this.destination,
    required this.origin,
    required this.isUrgent,
    this.customerName,
    this.issueText,
    this.companyAddress,
    this.localAddress,
    this.importedStatus,
    this.finalDateRaw,
    this.followUp,
  });

  final int id;

  /// Card identity (normalized `ZIP5`).
  final String zip5;
  final String? customerName;

  /// `ISSUETXT` as imported: bank name and card type in one value (OQ-061).
  final String? issueText;
  final String? companyAddress;
  final String? localAddress;

  /// `SorResult` exactly as imported. Its meaning is disputed (C-02), so it
  /// is shown as a raw imported value only.
  final String? importedStatus;
  final String? finalDateRaw;
  final CustodyStatus custodyStatus;
  final DeliveryDestination destination;
  final CardOrigin origin;
  final bool isUrgent;
  final CardFollowUpSummary? followUp;
}
