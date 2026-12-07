import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/converters/date_converters.dart';

void main() {
  test('DateOnlyConverter preserves only year month day', () {
    const converter = DateOnlyConverter();
    final value = DateTime.utc(2026, 12, 7, 15, 30);

    final sql = converter.toSql(value);
    final restored = converter.fromSql(sql);

    expect(sql, '2026-12-07');
    expect(restored.year, 2026);
    expect(restored.month, 12);
    expect(restored.day, 7);
    expect(restored.hour, 0);
  });

  test('WallClockConverter preserves wall-clock date and time', () {
    const converter = WallClockConverter();
    final value = DateTime.utc(2026, 12, 7, 5, 8);

    final sql = converter.toSql(value);
    final restored = converter.fromSql(sql);

    expect(sql, '2026-12-07T05:08:00');
    expect(restored.year, 2026);
    expect(restored.month, 12);
    expect(restored.day, 7);
    expect(restored.hour, 5);
    expect(restored.minute, 8);
  });
}
