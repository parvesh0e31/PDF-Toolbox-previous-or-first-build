List<List<int>> parsePageRanges(String input, int pageCount) {
  if (pageCount < 1) {
    throw ArgumentError.value(pageCount, 'pageCount');
  }
  final groups = <List<int>>[];
  for (final value in input.split(',')) {
    final range = value.trim();
    final match = RegExp(r'^(\d+)(?:\s*-\s*(\d+))?$').firstMatch(range);
    if (match == null) {
      throw const FormatException('Enter ranges like 1-3,5-7.');
    }

    final first = int.parse(match.group(1)!);
    final last = int.parse(match.group(2) ?? match.group(1)!);
    if (first < 1 || last > pageCount || last < first) {
      throw RangeError('Page ranges must be between 1 and $pageCount.');
    }
    groups.add([for (var page = first; page <= last; page++) page]);
  }
  return groups;
}
