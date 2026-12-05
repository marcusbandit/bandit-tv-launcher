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

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class DateTimeWidget extends StatefulWidget {
  final Duration?   updateInterval;
  final String      _dateTimeFormatString;
  final TextStyle?  textStyle;

  const DateTimeWidget(String dateTimeFormatString, {
    super.key,
    this.updateInterval,
    this.textStyle
  }) :
      _dateTimeFormatString = dateTimeFormatString;

  @override
  State<DateTimeWidget> createState() => _DateTimeWidgetState();
}

class _DateTimeWidgetState extends State<DateTimeWidget> {
  late DateFormat _dateFormat;
  late DateTime   _now;
  late Timer      _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();

    _dateFormat = DateFormat(widget._dateTimeFormatString, Platform.localeName);
    _now = DateTime.now();
    _startTimer();
    // After hours in standby the timer can stop for good, which left the clock showing an old time.
    // Coming back to the front, or any press on the remote, restarts it if it has fallen behind.
    _lifecycle = AppLifecycleListener(onResume: _restart, onShow: _restart);
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  Duration get _interval => widget.updateInterval ?? const Duration(seconds: 1);

  bool _onKey(KeyEvent event) {
    if (DateTime.now().difference(_now) > _interval * 3) {
      _restart();
    }
    return false;
  }

  void _restart() {
    _timer.cancel();
    _refreshTime();
    _startTimer();
  }

  @override
  void didUpdateWidget(DateTimeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget._dateTimeFormatString != widget._dateTimeFormatString) {
      _dateFormat = DateFormat(widget._dateTimeFormatString, Platform.localeName);
    }
    if (oldWidget.updateInterval != widget.updateInterval) {
      _timer.cancel();
      _startTimer();
    }
  }

  void _startTimer() => _timer = Timer.periodic(_interval, (_) => _refreshTime());

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _lifecycle.dispose();
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(_dateFormat.format(_now),
      style: widget.textStyle
  );

  void _refreshTime() {
    if (!mounted) {
      return;
    }
    setState(() {
      _now = DateTime.now();
    });
  }
}
