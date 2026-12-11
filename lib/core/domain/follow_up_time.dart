enum FollowUpTimeCategory { overdue, today, upcoming, none }

/// Classifies a reminder using the device-local wall clock.
FollowUpTimeCategory classifyFollowUpTime(
  DateTime dueAt,
  DateTime now, {
  bool isCompleted = false,
}) {
  if (isCompleted) return FollowUpTimeCategory.none;
  if (dueAt.isBefore(now)) return FollowUpTimeCategory.overdue;

  final dueDay = DateTime(dueAt.year, dueAt.month, dueAt.day);
  final today = DateTime(now.year, now.month, now.day);
  if (dueDay.isAtSameMomentAs(today)) {
    return FollowUpTimeCategory.today;
  }
  return dueDay.isAfter(today)
      ? FollowUpTimeCategory.upcoming
      : FollowUpTimeCategory.overdue;
}
