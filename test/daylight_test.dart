import 'package:flauncher/providers/daylight.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool day(int month, int date, int hour, int minute) => Daylight.isDayAt(DateTime.utc(2026, month, date, hour, minute));

  test("the sun is up from about 8:30 to 15:40 in December", () {
    expect(day(12, 5, 7, 10), false);
    expect(day(12, 5, 7, 45), true);
    expect(day(12, 5, 14, 20), true);
    expect(day(12, 5, 14, 55), false);
    expect(day(12, 5, 2, 30), false);
  });

  test("the sun is up from about 4:30 to 22:10 in June", () {
    expect(day(6, 21, 2, 10), false);
    expect(day(6, 21, 2, 50), true);
    expect(day(6, 21, 19, 50), true);
    expect(day(6, 21, 20, 40), false);
  });
}
