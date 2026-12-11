import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/follow_ups/domain/entities/follow_up.dart';

enum AppointmentSaveResult {
  saved,
  customerAppointmentPriority,
  failure,
  repositoryUnavailable,
}

abstract interface class FollowUpsRepository {
  Stream<List<FollowUpReminder>> watchFollowUps({bool completed = false});
  Stream<List<FollowUpReminder>> watchCardFollowUps(int cardId);
  Stream<List<ContactAttemptInfo>> watchContactAttempts(int cardId);
  Stream<AppointmentInfo?> watchAppointment(int cardId);

  Future<List<Map<String, Object?>>> searchCards(String searchText);
  Future<int> createFollowUp({
    required int cardId,
    required String title,
    required DateTime dueAt,
    String? note,
  });
  Future<void> updateFollowUp({
    required int id,
    required String title,
    required DateTime dueAt,
    String? note,
  });
  Future<void> completeFollowUp(int id);
  Future<void> deleteFollowUp(int id);

  Future<int> addContactAttempt({
    required int cardId,
    required DateTime attemptedAt,
    required ContactOutcome outcome,
    required ContactChannel channel,
    String? note,
    String? learnedPhone,
    String? learnedAddress,
  });
  Future<void> addPhone(int cardId, String phone, {String? note});
  Future<void> addAddress(int cardId, String address, {String? note});

  Future<AppointmentSaveResult> saveAppointment({
    required int cardId,
    required DateTime appointmentDate,
    required AppointmentSource source,
    required AppointmentCreatedVia createdVia,
    required bool isMandatory,
    String? addressLabel,
    String? note,
  });
  Future<void> deleteAppointment(int cardId);
}
