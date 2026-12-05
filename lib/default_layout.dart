import 'package:collection/collection.dart';

import 'models/app.dart';

/// What goes on the home screen the first time it opens: the box and the streaming apps as large
/// tiles, then the few other things worth a button. Everything else stays under Applications in
/// the settings.
class DefaultLayout
{
  static const int columnsCount = 4;

  static const List<String> _main = [
    "com.netflix.ninja",
    "com.wbd.hbomax",
    "com.disney.disneyplus",
    "dk.dr.tvplayer",
    "dk.tv2.tv2playtv",
    "com.viaplay.android",
    "org.smarttube.stable",
    "org.smarttube.beta",
    App.youTube,
    "com.amazon.amazonvideo.livingroom",
    "com.skyshowtime.skyshowtime.google",
    "com.apple.atve.androidtv.appletv",
    "com.apple.atve.sony.appletv",
  ];

  static const List<String> _more = [
    "com.sony.dtv.tvx",
    "com.sony.dtv.osat.album",
    "com.sony.dtv.osat.video",
    "com.phlox.tvwebbrowser",
    "com.android.tv.settings",
  ];

  final List<App> main;
  final List<App> more;

  /// The large tiles that are streaming services, so not a game console on an HDMI port.
  List<App> get services => main.where((app) => !app.isTvInput || app.artwork != null).toList();

  DefaultLayout._(this.main, this.more);

  factory DefaultLayout.of(Iterable<App> applications) {
    List<App> available = applications.where((app) => app.available).toList();
    // One YouTube tile: the first SmartTube that is installed, else YouTube itself
    App? smartTube = available.firstWhereOrNull((app) => App.smartTube.contains(app.packageName));
    if (smartTube != null) {
      available.removeWhere((app) => app != smartTube && (app.packageName == App.youTube || App.smartTube.contains(app.packageName)));
    }
    List<App> pick(List<String> packageNames) => [
      for (String packageName in packageNames)
        ...available.where((app) => app.packageName == packageName)
    ];

    return DefaultLayout._(
        [...available.where((app) => app.isTvInput), ...pick(_main)],
        pick(_more)
    );
  }
}
