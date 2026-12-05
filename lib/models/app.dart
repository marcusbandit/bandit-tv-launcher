/*
 * FLauncher
 * Copyright (C) 2024 Oscar Rojas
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

class App
{
  final String name;

  final String packageName;

  final String version;

  bool hidden;

  bool sideloaded;

  /// False while the app is installed but disabled, so it keeps its place without a tile.
  bool available = true;

  /// A device on an HDMI port rather than an installed app. Matches TvInputs.java.
  bool get isTvInput => packageName.startsWith("tvinput:");

  /// SmartTube plays YouTube without ads and skips sponsors, so it stands in for YouTube
  static const Set<String> smartTube = {"org.smarttube.stable", "org.smarttube.beta"};
  static const String youTube = "com.google.android.youtube.tv";

  /// Artwork the launcher brings itself, since a device on an HDMI port has none.
  String? get artwork => isTvInput && name.toLowerCase().contains("yousee") ? "assets/yousee.png" : null;

  Map<int, int> categoryOrders;

  String? action;

  App({
    required this.packageName,
    required this.name,
    required this.version,
    required this.hidden,
    this.action = null
  }):
    categoryOrders = Map(),
    sideloaded = false;

  App.fromSystem(Map<dynamic, dynamic> data):
    packageName = data['packageName'],
    name = data['name'],
    version = data['version'],
    hidden = false,
    sideloaded = data['sideloaded'],
    categoryOrders = Map() {

    if (data.containsKey('action')) {
      action = data['action'];
    }
  }
}