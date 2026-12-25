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
import 'dart:collection';
import 'dart:math';
import 'package:collection/collection.dart' as collection;

import 'package:drift/drift.dart';
import 'package:flauncher/database.dart';
import 'package:flauncher/flauncher_channel.dart';
import 'package:flauncher/models/storage_use.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/widgets.dart' show basicLocaleListResolution;
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:tuple/tuple.dart';

import '../models/app.dart';
import '../default_layout.dart';
import '../models/category.dart';

/// Where an app sits on the home screen.
enum Placement { top, bottom, hidden }

class AppsService extends ChangeNotifier
{
  final FLauncherChannel _fLauncherChannel;
  final FLauncherDatabase _database;

  bool _initialized = false;

  List<LauncherSection> _launcherSections = List.empty(growable: true);
  Map<String, App> _applications = Map();
  Map<int, Category> _categoriesById = Map();

  bool get initialized => _initialized;

  List<App> get applications => UnmodifiableListView(_applications.values.sortedBy((application) => application.name));

  List<LauncherSection> get launcherSections => List.unmodifiable(_launcherSections);
  List<Category> get categories => _categoriesById.values
      .map((category) => category.unmodifiable())
      .toList(growable: false);

  AppsService(this._fLauncherChannel, this._database) {
    _init();
  }

  Future<void> _init() async {
    await _refreshState(shouldNotifyListeners: false);
    if (_database.wasCreated) {
      await _initDefaultCategories();
    }
    // The settings place apps in a top and a bottom row, so both have to exist
    while (_launcherSections.whereType<Category>().length < 2) {
      await addCategory("", type: _launcherSections.isEmpty ? CategoryType.grid : CategoryType.row,
          columnsCount: DefaultLayout.columnsCount, shouldNotifyListeners: false);
    }

    _fLauncherChannel.addAppsChangedListener((event) async {
      switch (event["action"]) {
        case "PACKAGE_ADDED":
        case "PACKAGE_CHANGED":
          Map<dynamic, dynamic> applicationInfo = event['activityInfo'];
          await _database.persistApps([_buildAppCompanion(applicationInfo)]);

          await _putApplication(App.fromSystem(applicationInfo), isNew: event["action"] == "PACKAGE_ADDED");
          break;
        case "PACKAGE_UNAVAILABLE":
          App? application = _applications[event['packageName']];

          if (application != null) {
            application.available = false;
            for (Category category in _categoriesById.values) {
              category.applications.remove(application);
            }
          }
          break;
        case "PACKAGES_AVAILABLE":
          List<dynamic> applicationsInfo = event["activitiesInfo"];
          await _database.persistApps((applicationsInfo).map(_buildAppCompanion));

          for (Map<dynamic, dynamic> applicationInfo in applicationsInfo) {
            await _putApplication(App.fromSystem(applicationInfo));
          }
          break;
        case "PACKAGE_REMOVED":
          String packageName = event['packageName'];
          await _database.deleteApps([packageName]);

          App? application = _applications.remove(packageName);

          if (application != null) {
            for (int categoryId in application.categoryOrders.keys) {
              if (_categoriesById.containsKey(categoryId)) {
                Category category = _categoriesById[categoryId]!;
                category.applications.remove(application);
              }
            }
          }
          break;
      }

      notifyListeners();
    });

    _initialized = true;
    notifyListeners();
  }

  /// Takes over the place of the application already known under that package name. A new one
  /// goes last in the first section, so it can be found right after it was installed.
  Future<void> _putApplication(App application, {bool isNew = false}) async {
    App? previous = _applications[application.packageName];
    _applications[application.packageName] = application;

    if (previous != null) {
      application.hidden = previous.hidden;
      application.sideloaded = previous.sideloaded;
      application.action = previous.action;
      application.categoryOrders.addAll(previous.categoryOrders);

      for (int categoryId in application.categoryOrders.keys) {
        Category? category = _categoriesById[categoryId];
        if (category != null && !application.hidden) {
          int index = category.applications.indexOf(previous);
          if (index >= 0) {
            category.applications[index] = application;
          }
          else {
            category.applications.add(application);
            sortCategory(category);
          }
        }
      }
    }
    else if (isNew) {
      Category? first = _launcherSections.whereType<Category>().firstOrNull;
      if (first != null) {
        await addToCategory(application, first, shouldNotifyListeners: false);
        sortCategory(first);
      }
    }
  }

  AppsCompanion _buildAppCompanion(dynamic data) {
    String? version = data["version"];
    if (version == null) {
      version = "";
    }

    return AppsCompanion(
        packageName: Value(data["packageName"]),
        name: Value(data["name"]),
        version: Value(version),
        hidden: const Value.absent()
      );
  }

  Future<void> _initDefaultCategories() async {
    AppLocalizations localizations = lookupAppLocalizations(basicLocaleListResolution(
        PlatformDispatcher.instance.locales, AppLocalizations.supportedLocales));
    DefaultLayout layout = DefaultLayout.of(_applications.values);

    await _database.transaction(() async {
      await _addDefaultCategory(localizations.sectionMain, layout.main, CategoryType.grid);
      await _addDefaultCategory(localizations.sectionMore, layout.more, CategoryType.row);
    });
  }

  Future<void> _addDefaultCategory(String name, List<App> applications, CategoryType type) async {
    int categoryId = await addCategory(name,
        type: type, columnsCount: DefaultLayout.columnsCount, shouldNotifyListeners: false);

    for (App application in applications) {
      await addToCategory(application, _categoriesById[categoryId]!, shouldNotifyListeners: false);
    }
  }

  Future<void> _refreshState({bool shouldNotifyListeners = true}) async {
    Future<List<App>> appsFromDatabaseFuture = _database.getApplications();
    Future<List<AppCategory>> appsCategoriesFuture = _database.getAppsCategories();
    Future<List<Category>> categoriesFuture = _database.getCategories();
    Future<List<LauncherSpacer>> spacersFuture = _database.getLauncherSpacers();
    List<Map<dynamic, dynamic>> appsFromSystem = await _fLauncherChannel.getApplications();
    Iterable<MapEntry<String, Tuple2<Map, AppsCompanion>>> appEntries = appsFromSystem.map(
            (appFromSystem) => new MapEntry(appFromSystem['packageName'], Tuple2(appFromSystem, _buildAppCompanion(appFromSystem))));
    Map<String, Tuple2<Map, AppsCompanion>> appsFromSystemByPackageName = Map.fromEntries(appEntries);

    List<App> appsFromDatabase = await appsFromDatabaseFuture;
    final Iterable<App> appsRemovedFromSystem = appsFromDatabase
        .where((app) => !appsFromSystemByPackageName.containsKey(app.packageName));

    final List<String> uninstalledApplications = [];
    for (App app in appsRemovedFromSystem) {
      String packageName = app.packageName;

      // TODO: Is this really necessary? Can't we get this information from the getApplications method?
      bool appExists = await _fLauncherChannel.applicationExists(packageName);
      if (!appExists) {
        uninstalledApplications.add(packageName);
      }
    }

    await _database.transaction(() async {
      await _database.persistApps(appsFromSystemByPackageName.values.map((tuple) => tuple.item2));
      await _database.deleteApps(uninstalledApplications);
    });

    appsFromDatabaseFuture = _database.getApplications();

    await Future.wait([appsFromDatabaseFuture, appsCategoriesFuture, categoriesFuture, spacersFuture]);

    appsFromDatabase = await appsFromDatabaseFuture;
    List<AppCategory> appsCategories = await appsCategoriesFuture;
    List<Category> categories = await categoriesFuture;
    List<LauncherSpacer> spacers = await spacersFuture;

    _categoriesById = Map.fromEntries(categories.map((category) => MapEntry(category.id, category)));
    _applications = Map.fromEntries(appsFromDatabase.map((application) => MapEntry(application.packageName, application)));

    _launcherSections.clear();
    _launcherSections.addAll(categories);
    _launcherSections.addAll(spacers);
    _launcherSections.sort((ls0, ls1) => ls0.order.compareTo(ls1.order));

    for (App application in _applications.values) {
      Map? applicationFromSystem = appsFromSystemByPackageName[application.packageName]?.item1;

      if (applicationFromSystem != null) {
        if (applicationFromSystem.containsKey('action')) {
          application.action = applicationFromSystem['action'];
        }
        if (applicationFromSystem.containsKey('sideloaded')) {
          application.sideloaded = applicationFromSystem['sideloaded'];
        }
      }

      application.available = applicationFromSystem != null || application.isTvInput;

      if (appsCategories.isNotEmpty) {
        Iterable<AppCategory> currentApplicationCategories = appsCategories
            .where((appCategory) => appCategory.appPackageName == application.packageName);

        for (AppCategory appCategory in currentApplicationCategories) {
          if (_categoriesById.containsKey(appCategory.categoryId)) {
            Category category = _categoriesById[appCategory.categoryId]!;
            application.categoryOrders[category.id] = appCategory.order;
            if (application.available && !application.hidden) {
              category.applications.add(application);
            }
          }
        }
      }
    }

    for (Category category in _categoriesById.values) {
      sortCategory(category);
    }

    if (shouldNotifyListeners) {
      notifyListeners();
    }
  }

  void sortCategory(Category category) {
    category.applications.sortBy<num>((application) => application.categoryOrders[category.id]!);
  }

  /// SmartTube wears YouTube's banner, so the tile looks the way it always has.
  Future<Uint8List> getAppBanner(String packageName) async {
    if (App.smartTube.contains(packageName)) {
      Uint8List youTube = await _fLauncherChannel.getApplicationBanner(App.youTube);
      if (youTube.isNotEmpty) {
        return youTube;
      }
    }
    return _fLauncherChannel.getApplicationBanner(packageName);
  }

  Future<Uint8List> getAppIcon(String packageName) {
    return _fLauncherChannel.getApplicationIcon(packageName);
  }

  Future<void> launchApp(App app) {
    Future<void> future;
    if (app.action == null) {
      future = _fLauncherChannel.launchApp(app.packageName);
    }
    else {
      future = _fLauncherChannel.launchActivityFromAction(app.action!);
    }

    return future;
  }

  Future<void> openAppInfo(App app) => _fLauncherChannel.openAppInfo(app.packageName);

  Future<void> uninstallApp(App app) => _fLauncherChannel.uninstallApp(app.packageName);

  Future<bool> isDefaultLauncher() => _fLauncherChannel.isDefaultLauncher();

  Future<void> openSettings() => _fLauncherChannel.openSettings();

  Future<String> getFreeStorage() => _fLauncherChannel.getFreeStorage();

  /// Sent several times as more is measured, and closed when all of it is.
  Stream<StorageUse> storageUse() => _fLauncherChannel.storageUse().map(StorageUse.fromSystem);

  Future<void> addToCategory(App app, Category category, {bool shouldNotifyListeners = true}) async {
    int index = await _database.nextAppCategoryOrder(category.id) ?? 0;
    await _database.insertAppsCategories([
      AppsCategoriesCompanion.insert(
        categoryId: category.id,
        appPackageName: app.packageName,
        order: index,
      )
    ]);

    if (_categoriesById.containsKey(category.id)) {
      Category categoryFound = _categoriesById[category.id]!;
      app.categoryOrders[categoryFound.id] = index;
      categoryFound.applications.add(app);

      if (shouldNotifyListeners) {
        sortCategory(categoryFound);
        notifyListeners();
      }
    }
  }

  Future<void> removeFromCategory(App application, Category category) async {
    await _database.deleteAppCategory(category.id, application.packageName);
    if (_categoriesById.containsKey(category.id)) {
      Category categoryFound = _categoriesById[category.id]!;
      application.categoryOrders.remove(categoryFound.id);
      categoryFound.applications.remove(application);

      notifyListeners();
    }
  }

  Future<void> saveApplicationOrderInCategory(Category category) async {
    if (!_categoriesById.containsKey(category.id)) {
      return;
    }
    
    Category categoryFound = _categoriesById[category.id]!;
    List<App> applications = categoryFound.applications;
    List<AppsCategoriesCompanion> orderedAppCategories = [];

    for (int i = 0; i < applications.length; ++i) {
      applications[i].categoryOrders[categoryFound.id] = i;
      orderedAppCategories.add(AppsCategoriesCompanion(
        categoryId: Value(categoryFound.id),
        appPackageName: Value(applications[i].packageName),
        order: Value(i),
      ));
    }
    await _database.replaceAppsCategories(orderedAppCategories);
    notifyListeners();
  }

  void reorderApplication(Category category, int oldIndex, int newIndex) {
    if (!_categoriesById.containsKey(category.id)) {
      return;
    }
    Category categoryFound = _categoriesById[category.id]!;
    List<App> applications = categoryFound.applications;
    App application = applications.removeAt(oldIndex);
    applications.insert(newIndex, application);

    notifyListeners();
  }

  int _nextSectionOrder() =>
      _launcherSections.fold(-1, (highest, section) => max(highest, section.order)) + 1;

  Future<int> addCategory(String categoryName, {
    CategorySort sort = Category.Sort,
    CategoryType type = Category.Type,
    int columnsCount = Category.ColumnsCount,
    int rowHeight = Category.RowHeight,
    bool shouldNotifyListeners = true
  }) async {
    int newCategoryId = -1;
    int order = _nextSectionOrder();

    try {
      newCategoryId = await _database.insertCategory(CategoriesCompanion.insert(
          name: categoryName,
          sort: Value(sort),
          type: Value(type),
          columnsCount: Value(columnsCount),
          rowHeight: Value(rowHeight),
          order: order
      ));

      Category newCategory = Category(
          id: newCategoryId,
          name: categoryName,
          sort: sort,
          type: type,
          columnsCount: columnsCount,
          rowHeight: rowHeight,
          order: order
      );

      _categoriesById[newCategoryId] = newCategory;
      _launcherSections.add(newCategory);

      if (shouldNotifyListeners) {
        notifyListeners();
      }

    }
    catch (ex) { }

    return newCategoryId;
  }

  /// Where an app was in a row it was taken out of, so it can go back to the same spot.
  final Map<(String, Placement), int> _leftAt = {};

  Category get _top => _launcherSections.whereType<Category>().first;
  Category get _bottom => _launcherSections.whereType<Category>().elementAt(1);

  Placement placementOf(String packageName) {
    bool isIn(Category category) => category.applications.any((app) => app.packageName == packageName);

    return isIn(_top) ? Placement.top : isIn(_bottom) ? Placement.bottom : Placement.hidden;
  }

  /// Everything that can be on the home screen: first what is there, in its order, then the rest by name.
  List<App> get applicationsByPlacement {
    List<App> shown = _launcherSections.whereType<Category>().expand((category) => category.applications).toList();

    return [
      ...shown,
      ...applications.where((app) => app.available && !shown.contains(app)).sorted((a, b) =>
          a.sideloaded == b.sideloaded ? a.name.toLowerCase().compareTo(b.name.toLowerCase()) : a.sideloaded ? 1 : -1)
    ];
  }

  Future<void> _placing = Future.value();

  /// One at a time, so pressing twice quickly cannot add an app twice.
  Future<void> place(String packageName, Placement placement) =>
      _placing = _placing.catchError((_) {}).then((_) => _place(packageName, placement));

  Future<void> _place(String packageName, Placement placement) async {
    App application = _applications[packageName]!;
    Placement previous = placementOf(packageName);

    if (previous != Placement.hidden) {
      Category from = previous == Placement.top ? _top : _bottom;
      _leftAt[(packageName, previous)] = from.applications.indexWhere((app) => app.packageName == packageName);
    }
    if (application.hidden) {
      application.hidden = false;
      await _database.updateApp(packageName, const AppsCompanion(hidden: Value(false)));
    }
    for (Category category in _categoriesById.values) {
      if (application.categoryOrders.containsKey(category.id)) {
        await removeFromCategory(application, category);
      }
    }
    if (placement != Placement.hidden) {
      Category to = placement == Placement.top ? _top : _bottom;
      await addToCategory(application, to);

      int? index = _leftAt[(packageName, placement)];
      if (index != null && index < to.applications.length) {
        reorderApplication(to, to.applications.length - 1, index);
        await saveApplicationOrderInCategory(to);
      }
    }
  }
}
