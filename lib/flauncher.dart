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


import 'package:flauncher/custom_traversal_policy.dart';
import 'package:flauncher/palette.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/providers/launcher_state.dart';
import 'package:flauncher/providers/update_service.dart';
import 'package:flauncher/providers/wallpaper_service.dart';
import 'package:flauncher/widgets/apps_grid.dart';
import 'package:flauncher/widgets/category_row.dart';
import 'package:flauncher/widgets/introduction.dart';
import 'package:flauncher/widgets/settings_screen.dart';
import 'package:flauncher/widgets/status_bar.dart';
import 'package:flauncher/widgets/update_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'models/category.dart';

class FLauncher extends StatelessWidget {
  const FLauncher({super.key});

  @override
  Widget build(BuildContext context) => Selector<LauncherState, bool>(
    selector: (_, state) => state.settingsOpen,
    builder: (context, settingsOpen, home) => TweenAnimationBuilder<double>(
      tween: Tween(end: settingsOpen ? 1 : 0),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      builder: (context, aside, home) => ColoredBox(
        color: Palette.plum,
        child: Transform(
          alignment: Alignment.centerLeft,
          transform: Matrix4.translationValues(SettingsScreen.margin * aside, 0, 0)
            ..scale(1 - (1 - SettingsScreen.homeScale) * aside),
          child: ClipRRect(
            clipBehavior: aside == 0 ? Clip.none : Clip.antiAlias,
            borderRadius: BorderRadius.circular(32 * aside),
            child: home,
          ),
        ),
      ),
      child: home,
    ),
    child: RepaintBoundary(child: _home(context)),
  );

  Widget _home(BuildContext context) => FocusTraversalGroup(
    policy: RowByRowTraversalPolicy(),
    child: Stack(
      children: [
        Consumer<WallpaperService>(
          builder: (_, wallpaperService, __) => _wallpaper(context, wallpaperService)
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              const StatusBar(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Consumer<AppsService>(
                    builder: (context, appsService, _) {
                      if (!appsService.initialized) {
                        return _emptyState(context);
                      }

                      Introduction.showOnce(context);
                      context.watch<UpdateService>();
                      UpdateDialog.offer(context);
                      return SingleChildScrollView(child: _sections(appsService.launcherSections));
                    }
                  )
                ),
              ),
            ],
          ),
        )
      ]
    )
  );

  Widget _sections(List<LauncherSection> sections) => Column(
    children: sections.map((section) {
      final Key sectionKey = Key(section.id.toString());
      final Widget categoryWidget;

      if (section is LauncherSpacer) {
        return SizedBox(key: sectionKey, height: section.height.toDouble());
      }

      Category category = section as Category;
      if (category.applications.isEmpty) {
        return const SizedBox.shrink();
      }

      switch (category.type) {
        case CategoryType.row:
          categoryWidget = CategoryRow(
              key: sectionKey,
              category: category,
              applications: category.applications
          );
        case CategoryType.grid:
          categoryWidget = AppsGrid(
              key: sectionKey,
              category: category,
              applications: category.applications
          );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: categoryWidget
      );
    }).toList(),
  );

  Widget _wallpaper(BuildContext context, WallpaperService wallpaperService) {
    if (wallpaperService.wallpaper != null) {
      final physicalSize = MediaQuery.sizeOf(context);
      return Image(
        image: wallpaperService.wallpaper!,
        key: const Key("background"),
        fit: BoxFit.cover,
        height: physicalSize.height,
        width: physicalSize.width
      );
    }
    else {
      return Container(key: const Key("background"), decoration: BoxDecoration(gradient: wallpaperService.gradient.gradient));
    }
  }

  Widget _emptyState(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(localizations.loading, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }
}
