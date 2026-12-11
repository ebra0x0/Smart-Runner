import 'package:smart_runner/features/follow_ups/domain/entities/follow_up.dart';

enum FollowUpsStatus { loading, success, failure }

class FollowUpsState {
  const FollowUpsState({
    this.status = FollowUpsStatus.loading,
    this.pending = const [],
    this.completed = const [],
  });

  final FollowUpsStatus status;
  final List<FollowUpReminder> pending;
  final List<FollowUpReminder> completed;
}
