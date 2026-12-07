class AppDate {
  AppDate._();

  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static String key(DateTime date) {
    final value = dateOnly(date);
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  static DateTime? tryParseKey(String value) {
    final parts = value.split('-');
    if (parts.length != 3) {
      return null;
    }

    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);

    if (year == null || month == null || day == null) {
      return null;
    }

    return DateTime(year, month, day);
  }

  static DateTime fromDynamic(dynamic value, {DateTime? fallback}) {
    if (value is DateTime) {
      return dateOnly(value);
    }

    if (value is String) {
      return tryParseKey(value) ?? dateOnly(fallback ?? DateTime.now());
    }

    try {
      return dateOnly(value.toDate() as DateTime);
    } catch (_) {
      return dateOnly(fallback ?? DateTime.now());
    }
  }
}
