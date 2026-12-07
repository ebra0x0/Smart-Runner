import 'package:drift/drift.dart';

String _pad(int value, int width) => value.toString().padLeft(width, '0');

/// A calendar date without time or time zone, persisted as `yyyy-MM-dd` text.
///
/// Used for the company's date-only fields (`Receiving`, `FirstDay`, `Final`,
/// `FinalGov`, the date of `CcApp`, appointment dates, route dates...).
/// The year, month and day are written exactly as given, so no time-zone
/// shift can move a date to a neighbouring day. Values are read back as
/// midnight UTC; callers must use only the year/month/day.
class DateOnlyConverter extends TypeConverter<DateTime, String> {
  const DateOnlyConverter();

  @override
  DateTime fromSql(String fromDb) {
    final parts = fromDb.split('-');
    if (parts.length != 3) {
      throw const FormatException('Invalid stored date-only value');
    }
    return DateTime.utc(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  @override
  String toSql(DateTime value) =>
      '${_pad(value.year, 4)}-${_pad(value.month, 2)}-${_pad(value.day, 2)}';
}

/// A "wall clock" date and time with no time zone, persisted as
/// `yyyy-MM-ddTHH:mm:ss` text.
///
/// Used where the source gives a local date and time and the business has not
/// fixed a time zone or day boundary (OQ-029), e.g. `SorDate`. The text sorts
/// chronologically. Values are read back as a UTC `DateTime` that only
/// carries the wall-clock fields; callers must not treat it as an instant.
class WallClockConverter extends TypeConverter<DateTime, String> {
  const WallClockConverter();

  @override
  DateTime fromSql(String fromDb) {
    final halves = fromDb.split('T');
    if (halves.length != 2) {
      throw const FormatException('Invalid stored wall-clock value');
    }
    final date = halves[0].split('-');
    final time = halves[1].split(':');
    if (date.length != 3 || time.length != 3) {
      throw const FormatException('Invalid stored wall-clock value');
    }
    return DateTime.utc(
      int.parse(date[0]),
      int.parse(date[1]),
      int.parse(date[2]),
      int.parse(time[0]),
      int.parse(time[1]),
      int.parse(time[2]),
    );
  }

  @override
  String toSql(DateTime value) =>
      '${_pad(value.year, 4)}-${_pad(value.month, 2)}-${_pad(value.day, 2)}'
      'T${_pad(value.hour, 2)}:${_pad(value.minute, 2)}:${_pad(value.second, 2)}';
}
