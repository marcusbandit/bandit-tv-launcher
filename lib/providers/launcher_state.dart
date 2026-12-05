import 'package:flutter/foundation.dart';

class LauncherState extends ChangeNotifier
{
  bool _settingsOpen = false;

  /// While true, the home screen moves aside so changes can be seen as they are made.
  bool get settingsOpen => _settingsOpen;

  set settingsOpen(bool open) {
    _settingsOpen = open;
    notifyListeners();
  }
}
