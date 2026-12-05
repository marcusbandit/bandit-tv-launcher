import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _introductionSeenKey = "introduction_seen";
const _gradientUuidKey = "gradient_uuid";
const _keySoundsKey = "app_key_click_enabled";
const _showDateKey = "show_date_in_status_bar";
const _showClockKey = "show_time_in_status_bar";

class SettingsService extends ChangeNotifier
{
  final SharedPreferences _sharedPreferences;

  SettingsService(this._sharedPreferences);

  bool get introductionSeen => _sharedPreferences.getBool(_introductionSeenKey) ?? false;

  bool get keySounds => _sharedPreferences.getBool(_keySoundsKey) ?? true;

  bool get showDate => _sharedPreferences.getBool(_showDateKey) ?? true;

  bool get showClock => _sharedPreferences.getBool(_showClockKey) ?? true;

  String? get gradientUuid => _sharedPreferences.getString(_gradientUuidKey);

  Future<void> setIntroductionSeen() => _set(_introductionSeenKey, true);

  Future<void> setKeySounds(bool value) => _set(_keySoundsKey, value);

  Future<void> setShowDate(bool value) => _set(_showDateKey, value);

  Future<void> setShowClock(bool value) => _set(_showClockKey, value);

  Future<void> setGradientUuid(String value) async {
    await _sharedPreferences.setString(_gradientUuidKey, value);
    notifyListeners();
  }

  Future<void> _set(String key, bool value) async {
    await _sharedPreferences.setBool(key, value);
    notifyListeners();
  }
}
