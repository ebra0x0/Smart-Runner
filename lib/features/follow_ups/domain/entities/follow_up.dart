import 'package:smart_runner/core/database/enums/database_enums.dart';

class FollowUpReminder {
  const FollowUpReminder({
    required this.id,
    required this.cardId,
    required this.cardZip5,
    required this.title,
    required this.dueAt,
    required this.isCompleted,
    required this.createdAt,
    required this.updatedAt,
    this.customerName,
    this.issueText,
    this.note,
    this.completedAt,
  });

  final int id;
  final int cardId;
  final String cardZip5;
  final String? customerName;
  final String? issueText;
  final String title;
  final DateTime dueAt;
  final String? note;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class ContactAttemptInfo {
  const ContactAttemptInfo({
    required this.id,
    required this.attemptedAt,
    required this.outcome,
    required this.channel,
    this.note,
    this.learnedPhone,
    this.learnedAddress,
  });

  final int id;
  final DateTime attemptedAt;
  final ContactOutcome outcome;
  final ContactChannel channel;
  final String? note;
  final String? learnedPhone;
  final String? learnedAddress;
}

class AppointmentInfo {
  const AppointmentInfo({
    required this.id,
    required this.cardId,
    required this.appointmentDate,
    required this.source,
    required this.createdVia,
    required this.isMandatory,
    required this.createdAt,
    required this.updatedAt,
    this.addressLabel,
    this.note,
  });

  final int id;
  final int cardId;
  final DateTime appointmentDate;
  final AppointmentSource source;
  final AppointmentCreatedVia createdVia;
  final bool isMandatory;
  final String? addressLabel;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
}
