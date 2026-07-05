import 'package:flutter_test/flutter_test.dart';

import 'package:kinly/features/tasks/domain/task_item.dart';

void main() {
  group('nextDueDate', () {
    test('none returns the same date unchanged', () {
      final date = DateTime(2026, 3, 15);
      expect(nextDueDate(date, RecurringType.none), date);
    });

    test('daily adds one day', () {
      final date = DateTime(2026, 3, 15);
      expect(nextDueDate(date, RecurringType.daily), DateTime(2026, 3, 16));
    });

    test('weekly adds seven days', () {
      final date = DateTime(2026, 3, 15);
      expect(nextDueDate(date, RecurringType.weekly), DateTime(2026, 3, 22));
    });

    test('monthly adds one calendar month', () {
      final date = DateTime(2026, 3, 15);
      expect(nextDueDate(date, RecurringType.monthly), DateTime(2026, 4, 15));
    });

    test('monthly rolls over the year boundary', () {
      final date = DateTime(2026, 12, 10);
      expect(nextDueDate(date, RecurringType.monthly), DateTime(2027, 1, 10));
    });

    test('monthly clamps to the last valid day of a shorter month', () {
      // Jan 31 + 1 month -> Feb 28 (2026 is not a leap year), not Mar 3.
      final date = DateTime(2026, 1, 31);
      final result = nextDueDate(date, RecurringType.monthly);
      expect(result.month, 2);
      expect(result.day, 28);
    });

    test('monthly clamps correctly for a leap year February', () {
      // 2028 is a leap year: Jan 31 + 1 month -> Feb 29.
      final date = DateTime(2028, 1, 31);
      final result = nextDueDate(date, RecurringType.monthly);
      expect(result.month, 2);
      expect(result.day, 29);
    });
  });
}
