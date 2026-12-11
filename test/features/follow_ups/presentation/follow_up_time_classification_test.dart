import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/features/follow_ups/presentation/pages/follow_ups_page.dart';

void main() {
  final now = DateTime(2026, 12, 11, 12, 0);

  test('yesterday is overdue', () {
    expect(
      classifyFollowUpTime(DateTime(2026, 12, 10, 23, 59), now),
      FollowUpTimeCategory.overdue,
    );
  });

  test('today before due time is today', () {
    expect(
      classifyFollowUpTime(DateTime(2026, 12, 11, 13, 0), now),
      FollowUpTimeCategory.today,
    );
  });

  test('today after due time is overdue', () {
    expect(
      classifyFollowUpTime(DateTime(2026, 12, 11, 11, 59), now),
      FollowUpTimeCategory.overdue,
    );
  });

  test('tomorrow is upcoming', () {
    expect(
      classifyFollowUpTime(DateTime(2026, 12, 12, 9, 0), now),
      FollowUpTimeCategory.upcoming,
    );
  });

  test('exact due time boundary is today', () {
    expect(classifyFollowUpTime(now, now), FollowUpTimeCategory.today);
  });

  test('midnight date boundary is handled', () {
    expect(
      classifyFollowUpTime(
        DateTime(2026, 12, 12, 0, 0),
        DateTime(2026, 12, 11, 23, 59),
      ),
      FollowUpTimeCategory.upcoming,
    );
  });

  test('completed follow-ups have no active category', () {
    expect(
      classifyFollowUpTime(now, now, isCompleted: true),
      FollowUpTimeCategory.none,
    );
  });
}
