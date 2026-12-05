/*
 * FLauncher
 * Copyright (C) 2021  Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _introductionSeenKey = "introduction_seen";
const _servicesAskedKey = "services_question_seen";
const _gradientUuidKey = "gradient_uuid";
const _updateOfferedAtKey = "update_offered_at";
const _keySoundsKey = "app_key_click_enabled";
const _showDateKey = "show_date_in_status_bar";
const _showClockKey = "show_time_in_status_bar";

class SettingsService extends ChangeNotifier
{
  final SharedPreferences _sharedPreferences;

  SettingsService(this._sharedPreferences);

  bool get introductionSeen => _sharedPreferences.getBool(_introductionSeenKey) ?? false;

  bool get servicesAsked => _sharedPreferences.getBool(_servicesAskedKey) ?? false;

  bool get keySounds => _sharedPreferences.getBool(_keySoundsKey) ?? true;

  bool get showDate => _sharedPreferences.getBool(_showDateKey) ?? true;

  bool get showClock => _sharedPreferences.getBool(_showClockKey) ?? true;

  String? get gradientUuid => _sharedPreferences.getString(_gradientUuidKey);

  DateTime get updateOfferedAt =>
      DateTime.fromMillisecondsSinceEpoch(_sharedPreferences.getInt(_updateOfferedAtKey) ?? 0);

  Future<void> setUpdateOfferedAt(DateTime time) =>
      _sharedPreferences.setInt(_updateOfferedAtKey, time.millisecondsSinceEpoch);

  Future<void> setIntroductionSeen() => _set(_introductionSeenKey, true);

  Future<void> setServicesAsked() => _set(_servicesAskedKey, true);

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
