int asInt(dynamic value, [int fallback = 0]) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return fallback;
}

String firstNonEmpty(List<dynamic> values, [String fallback = '']) {
  for (final value in values) {
    if (value is String && value.trim().isNotEmpty) {
      return value;
    }
  }
  return fallback;
}
