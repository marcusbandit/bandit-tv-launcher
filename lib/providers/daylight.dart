import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

/// Whether the sun is up in Denmark.
class Daylight extends ChangeNotifier
{
  /// The middle of the country, which is within a few minutes everywhere in it
  static const double _latitude = 56;
  static const double _longitude = 10;

  bool _isDay = isDayAt(DateTime.now());

  bool get isDay => _isDay;

  Daylight() {
    Timer.periodic(const Duration(minutes: 1), (_) => _check());
    // The timer stands still while the TV sleeps
    AppLifecycleListener(onResume: _check);
  }

  void _check() {
    bool isDay = isDayAt(DateTime.now());
    if (isDay != _isDay) {
      _isDay = isDay;
      notifyListeners();
    }
  }

  @visibleForTesting
  static bool isDayAt(DateTime time) {
    DateTime utc = time.toUtc();
    double year = 2 * pi * (utc.difference(DateTime.utc(utc.year)).inMinutes / 1440 - 0.5) / 365;

    // NOAA's formulas for how far the sun runs ahead of the clock, and how far north it stands
    double minutesAhead = 229.18 * (0.000075 + 0.001868 * cos(year) - 0.032077 * sin(year)
        - 0.014615 * cos(2 * year) - 0.040849 * sin(2 * year));
    double declination = 0.006918 - 0.399912 * cos(year) + 0.070257 * sin(year)
        - 0.006758 * cos(2 * year) + 0.000907 * sin(2 * year);

    double solarMinutes = utc.hour * 60 + utc.minute + minutesAhead + 4 * _longitude;
    double hourAngle = (solarMinutes / 4 - 180) * pi / 180;
    double latitude = _latitude * pi / 180;
    double height = sin(latitude) * sin(declination) + cos(latitude) * cos(declination) * cos(hourAngle);

    // The sun's edge shows while its centre is still 0.833 degrees below the horizon
    return height > sin(-0.833 * pi / 180);
  }
}
