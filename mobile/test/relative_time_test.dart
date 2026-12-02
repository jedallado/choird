import 'package:flutter_test/flutter_test.dart';

import 'package:choird/utils/relative_time.dart';

void main() {
  final clock = DateTime.utc(2026, 12, 2, 12);

  test('formats recent times as short labels', () {
    expect(
      formatRelativeTime(
        clock.subtract(const Duration(minutes: 5)),
        clock: clock,
      ),
      '5mins',
    );
    expect(
      formatRelativeTime(
        clock.subtract(const Duration(hours: 10)),
        clock: clock,
      ),
      '10hrs',
    );
    expect(
      formatRelativeTime(
        clock.subtract(const Duration(hours: 30)),
        clock: clock,
      ),
      'yesterday',
    );
    expect(
      formatRelativeTime(clock.subtract(const Duration(days: 6)), clock: clock),
      '6d',
    );
  });
}
