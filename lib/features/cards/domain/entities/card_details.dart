import 'package:smart_runner/core/database/enums/database_enums.dart';

class LocalAddressInfo {
  const LocalAddressInfo({
    required this.kind,
    required this.address,
    this.note,
  });

  final LocalAddressKind kind;
  final String address;
  final String? note;
}

class PhoneInfo {
  const PhoneInfo({required this.phone, this.note});

  final String phone;
  final String? note;
}

class AppointmentInfo {
  const AppointmentInfo({
    required this.date,
    required this.source,
    required this.isMandatory,
    this.addressLabel,
    this.note,
    this.createdVia,
  });

  final DateTime date;
  final AppointmentSource source;
  final bool isMandatory;
  final String? addressLabel;
  final String? note;
  final AppointmentCreatedVia? createdVia;
}

/// Closing / voucher dimension (E). Display only; this task never writes it.
class ClosingInfo {
  const ClosingInfo({
    required this.outcome,
    required this.closedInCompanySystem,
    required this.voucherHandedOver,
    this.returnReason,
  });

  final ClosingOutcome outcome;
  final bool closedInCompanySystem;
  final bool voucherHandedOver;
  final String? returnReason;
}

/// Everything the details screen shows. Company values are raw strings exactly
/// as imported; local values live in their own fields.
class CardDetails {
  const CardDetails({
    required this.id,
    required this.zip5,
    required this.custodyStatus,
    required this.destination,
    required this.origin,
    required this.isUrgent,
    this.customerName,
    this.issueCode,
    this.issueText,
    this.issueType,
    this.runner,
    this.companyAddress,
    this.sorResult,
    this.sorDate,
    this.ccResult,
    this.ccApp,
    this.receiving,
    this.firstDay,
    this.finalDate,
    this.finalGov,
    this.localNotes,
    this.localAddresses = const [],
    this.phones = const [],
    this.appointment,
    this.contactAttemptCount = 0,
    this.deliveryAttemptCount = 0,
    this.closing,
  });

  final int id;
  final String zip5;
  final String? customerName;
  final String? issueCode;
  final String? issueText;
  final String? issueType;
  final String? runner;
  final String? companyAddress;
  final String? sorResult;
  final String? sorDate;
  final String? ccResult;
  final String? ccApp;
  final String? receiving;
  final String? firstDay;
  final String? finalDate;
  final String? finalGov;

  final CustodyStatus custodyStatus;
  final DeliveryDestination destination;
  final CardOrigin origin;
  final bool isUrgent;

  final String? localNotes;
  final List<LocalAddressInfo> localAddresses;
  final List<PhoneInfo> phones;
  final AppointmentInfo? appointment;
  final int contactAttemptCount;
  final int deliveryAttemptCount;
  final ClosingInfo? closing;

  bool get hasLocalData =>
      (localNotes != null && localNotes!.isNotEmpty) ||
      localAddresses.isNotEmpty ||
      phones.isNotEmpty ||
      appointment != null ||
      contactAttemptCount > 0 ||
      deliveryAttemptCount > 0 ||
      closing != null;
}
