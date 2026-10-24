/// Timestamp clocks can repeat; include a suffix when a stored ID already exists.
String newRecordId(String prefix, Iterable<String> existing, {int? timestamp}) {
  final seed = '$prefix${timestamp ?? DateTime.now().microsecondsSinceEpoch}';
  final ids = existing.toSet();
  var candidate = seed;
  var suffix = 0;
  while (ids.contains(candidate)) {
    candidate = '$seed-${++suffix}';
  }
  return candidate;
}
