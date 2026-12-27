import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/calendar/domain/week_plan.dart';
import 'package:gymora/features/routines/domain/routine.dart';

void main() {
  List<Routine> routines(int count) => [
    for (var i = 1; i <= count; i++) Routine(id: '$i', name: '$i'),
  ];

  test('suggests rest between the routines', () {
    expect(suggestedWeek(routines(0)), isEmpty);
    expect(suggestedWeek(routines(3)), {1: '1', 3: '2', 5: '3'});
    expect(suggestedWeek(routines(4)), {1: '1', 2: '2', 4: '3', 5: '4'});
    expect(suggestedWeek(routines(5)).keys, [1, 2, 3, 4, 5]);
    expect(suggestedWeek(routines(9)).keys, [1, 2, 3, 4, 5, 6, 7]);
  });

  test('repeats the week from any day', () {
    // A Wednesday, close to the end of the year.
    final days = repeatWeek(
      {DateTime.monday: 'a', DateTime.friday: 'b'},
      from: DateTime(2026, 12, 30),
      weeks: 2,
    );
    expect(days, hasLength(14));
    expect(days.keys.first, DateTime(2026, 12, 30));
    expect(
      {for (final MapEntry(:key, :value) in days.entries) key: ?value},
      {
        DateTime(2027): 'b',
        DateTime(2027, 1, 4): 'a',
        DateTime(2027, 1, 8): 'b',
        DateTime(2027, 1, 11): 'a',
      },
    );
  });
}
