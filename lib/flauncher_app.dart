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

import 'package:flauncher/actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:flauncher/providers/apps_service.dart';
import 'package:provider/provider.dart';

import 'flauncher.dart';
import 'palette.dart';

class FLauncherApp extends StatelessWidget
{
  static const PrioritizedIntents _backIntents = PrioritizedIntents(orderedIntents: [
    DismissIntent(),
    BackIntent()
  ]);

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey();

  const FLauncherApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      shortcuts: {
        ...WidgetsApp.defaultShortcuts,
        const SingleActivator(LogicalKeyboardKey.escape): _backIntents,
        const SingleActivator(LogicalKeyboardKey.gameButtonB): _backIntents,
        const SingleActivator(LogicalKeyboardKey.select): const ActivateIntent()
      },
      actions: {
        ...WidgetsApp.defaultActions,
        BackIntent: BackAction(context),
        DirectionalFocusIntent: SoundFeedbackDirectionalFocusAction(context)
      },
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      title: 'Bandit TV Launcher',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Rubik',
        colorScheme: ColorScheme.fromSeed(
            seedColor: Palette.plum, brightness: Brightness.dark, primary: Colors.white, surface: Palette.plum),
        scaffoldBackgroundColor: Palette.plum,
      ),
      // The home screen is the last stop for the Back button
      home: Builder(
        builder: (context) => PopScope(
          canPop: false,
          // Opened as an ordinary app, Back leaves it
          onPopInvoked: (_) async {
            if (!await context.read<AppsService>().isDefaultLauncher()) {
              SystemNavigator.pop();
            }
          },
          child: const FLauncher(),
        ),
      ),
    );
  }
}
