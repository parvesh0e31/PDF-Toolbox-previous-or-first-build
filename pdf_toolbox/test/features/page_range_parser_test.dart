import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_toolbox/features/split/page_range_parser.dart';

void main() {
  test('parses single pages and inclusive ranges as separate outputs', () {
    expect(parsePageRanges('1-3, 5, 7-8', 8), [
      [1, 2, 3],
      [5],
      [7, 8],
    ]);
  });

  test('rejects malformed, reversed, and out-of-document ranges', () {
    expect(() => parsePageRanges('1,,3', 4), throwsFormatException);
    expect(() => parsePageRanges('4-2', 4), throwsRangeError);
    expect(() => parsePageRanges('1-5', 4), throwsRangeError);
  });
}
