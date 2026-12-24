import 'dart:convert';
import 'dart:io';

import 'package:flauncher/gradients.dart';
import 'package:flauncher/models/app.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/providers/launcher_state.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/providers/update_service.dart';
import 'package:flauncher/providers/wallpaper_service.dart';
import 'package:flauncher/widgets/app_image.dart';
import 'package:flauncher/widgets/introduction.dart';
import 'package:flauncher/widgets/menu_row.dart';
import 'package:flauncher/widgets/services_screen.dart';
import 'package:flauncher/widgets/storage_page.dart';
import 'package:flauncher/widgets/update_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

enum _Page { menu, apps, storage, wallpaper, about }

/// The right half of the screen while the home screen itself sits on the left, showing each change.
class SettingsScreen extends StatefulWidget
{
  static const double homeScale = 0.48;
  static const double margin = 36;

  const SettingsScreen({super.key});

  static Future<void> open(BuildContext context) async {
    LauncherState state = context.read<LauncherState>();
    state.settingsOpen = true;
    await showGeneralDialog(
      context: context,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 250),
      transitionBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
      pageBuilder: (_, __, ___) => const SettingsScreen(),
    );
    state.settingsOpen = false;
  }

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
{
  _Page _page = _Page.menu;
  _Page _cameFrom = _Page.menu;

  void _go(_Page page) => setState(() {
    _cameFrom = _page;
    _page = page;
  });

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;
    double width = MediaQuery.sizeOf(context).width;

    return PopScope(
      canPop: _page == _Page.menu,
      onPopInvoked: (didPop) {
        if (!didPop) {
          _go(_Page.menu);
        }
      },
      child: Align(
        alignment: Alignment.centerRight,
        child: Material(
          type: MaterialType.transparency,
          child: SizedBox(
            width: width * (1 - SettingsScreen.homeScale) - SettingsScreen.margin * 1.5,
            child: Padding(
              padding: const EdgeInsets.only(top: 28, right: SettingsScreen.margin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 16, bottom: 12),
                    child: Text(
                      switch (_page) {
                        _Page.menu => localizations.settings,
                        _Page.apps => localizations.applications,
                        _Page.storage => localizations.storage,
                        _Page.wallpaper => localizations.wallpaper,
                        _Page.about => localizations.aboutFlauncher,
                      },
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface),
                    ),
                  ),
                  Expanded(
                    child: KeyedSubtree(
                      key: ValueKey(_page),
                      child: switch (_page) {
                        _Page.menu => _menu(localizations),
                        _Page.apps => const _Apps(),
                        _Page.storage => const StoragePage(),
                        _Page.wallpaper => const _Wallpaper(),
                        _Page.about => const _About(),
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _menu(AppLocalizations localizations) => Consumer<SettingsService>(
    builder: (context, settings, _) => SingleChildScrollView(
      child: Column(
        children: [
          if (context.watch<UpdateService>().isReady)
            MenuRow(
              // Keeps the selection where it is when this row appears
              key: const Key("update"),
              leading: const Icon(Icons.system_update_alt),
              label: localizations.updateReady,
              onPressed: () => UpdateDialog.show(context),
            ),
          MenuRow(
            autofocus: _cameFrom == _Page.menu,
            leading: const Icon(Icons.subscriptions_outlined),
            label: localizations.services,
            onPressed: () => ServicesScreen.show(context),
          ),
          MenuRow(
            autofocus: _cameFrom == _Page.apps,
            leading: const Icon(Icons.apps),
            label: localizations.applications,
            onPressed: () => _go(_Page.apps),
          ),
          MenuRow(
            autofocus: _cameFrom == _Page.storage,
            leading: const Icon(Icons.storage),
            label: localizations.storage,
            trailing: const FreeStorage(),
            onPressed: () => _go(_Page.storage),
          ),
          MenuRow(
            autofocus: _cameFrom == _Page.wallpaper,
            leading: const Icon(Icons.palette_outlined),
            label: localizations.wallpaper,
            onPressed: () => _go(_Page.wallpaper),
          ),
          MenuRow.toggle(
            leading: const Icon(Icons.calendar_today_outlined),
            label: localizations.showDate,
            value: settings.showDate,
            onChanged: settings.setShowDate,
          ),
          MenuRow.toggle(
            leading: const Icon(Icons.schedule),
            label: localizations.showClock,
            value: settings.showClock,
            onChanged: settings.setShowClock,
          ),
          MenuRow.toggle(
            leading: const Icon(Icons.volume_up_outlined),
            label: localizations.keySounds,
            value: settings.keySounds,
            onChanged: settings.setKeySounds,
          ),
          MenuRow(
            leading: const Icon(Icons.tv),
            label: localizations.tvSettings,
            onPressed: () => context.read<AppsService>().openSettings(),
          ),
          MenuRow(
            leading: const Icon(Icons.waving_hand_outlined),
            label: localizations.showIntroduction,
            onPressed: () => Introduction.show(context),
          ),
          MenuRow(
            leading: const Icon(Icons.info_outline),
            autofocus: _cameFrom == _Page.about,
            label: localizations.aboutFlauncher,
            onPressed: () => _go(_Page.about),
          ),
        ],
      ),
    ),
  );
}

class _About extends StatefulWidget
{
  const _About();

  @override
  State<_About> createState() => _AboutState();
}

class _AboutState extends State<_About>
{
  /// A personal note that lives only on this TV, as message.txt in the app's folder on its storage
  final Future<String> _message = _readMessage();

  static Future<String> _readMessage() async {
    File file = File("${(await getExternalStorageDirectory())?.path}/message.txt");
    return await file.exists() ? utf8.decode(await file.readAsBytes(), allowMalformed: true).trim() : "";
  }

  final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) => FutureBuilder<PackageInfo>(
    future: _info,
    builder: (context, snapshot) => SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder<String>(
                  future: _message,
                  builder: (context, snapshot) => snapshot.data?.isNotEmpty ?? false
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 32),
                          child: Text(snapshot.data!,
                              style: TextStyle(fontSize: 24, height: 1.4, color: Theme.of(context).colorScheme.onSurface)),
                        )
                      : const SizedBox(),
                ),
                Row(
                  children: [
                    Image.asset("assets/logo.png", height: 72, cacheHeight: 144),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        "${snapshot.data?.appName ?? ""} ${snapshot.data?.version ?? ""}",
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  AppLocalizations.of(context)!.textAboutDialog("github.com/osrosal/flauncher"),
                  style: TextStyle(fontSize: 16, height: 1.4, color: Theme.of(context).colorScheme.onSurface),
                ),
              ],
            ),
          ),
          MenuRow(
            autofocus: true,
            leading: const Icon(Icons.description_outlined),
            label: MaterialLocalizations.of(context).viewLicensesButtonLabel,
            onPressed: () => showLicensePage(
                context: context, applicationName: snapshot.data?.appName, applicationVersion: snapshot.data?.version),
          ),
        ],
      ),
    ),
  );
}

class _Apps extends StatefulWidget
{
  const _Apps();

  @override
  State<_Apps> createState() => _AppsState();
}

class _AppsState extends State<_Apps>
{
  // Kept in the order the page opened with, so a row stays put while it is being changed
  late final List<App> _apps = context.read<AppsService>().applicationsByPlacement;

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;

    return Consumer<AppsService>(
      builder: (context, service, _) => ListView.builder(
        padding: const EdgeInsets.only(bottom: 28),
        itemExtent: 52,
        itemCount: _apps.length,
        itemBuilder: (context, index) {
          App app = _apps[index];
          Placement placement = service.placementOf(app.packageName);

          return MenuRow(
            key: ValueKey(app.packageName),
            autofocus: index == 0,
            leading: AppImage(app),
            label: app.name,
            trailing: Row(
              children: [
                Text(
                  switch (placement) {
                    Placement.top => localizations.placementTop,
                    Placement.bottom => localizations.placementBottom,
                    Placement.hidden => localizations.placementHidden,
                  },
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.unfold_more, size: 20),
              ],
            ),
            onPressed: () => service.place(
                app.packageName, Placement.values[(placement.index + 1) % Placement.values.length]),
          );
        },
      ),
    );
  }
}

class _Wallpaper extends StatefulWidget
{
  const _Wallpaper();

  @override
  State<_Wallpaper> createState() => _WallpaperState();
}

class _WallpaperState extends State<_Wallpaper>
{
  late final Future<bool> _canPick = context.read<WallpaperService>().canPickWallpaper();

  @override
  Widget build(BuildContext context) => Consumer<WallpaperService>(
    builder: (context, service, _) => SingleChildScrollView(
      child: Column(
        children: [
          GridView.count(
            crossAxisCount: 3,
            childAspectRatio: 16 / 9,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            physics: const NeverScrollableScrollPhysics(),
            children: [
              // The first one follows the sun
              for (FLauncherGradient? gradient in [null, ...FLauncherGradients.all])
                _Swatch(
                  gradient: gradient?.gradient ?? FLauncherGradients.dayAndNight,
                  selected: service.wallpaper == null && gradient == service.gradient,
                  autofocus: gradient == (service.wallpaper == null ? service.gradient : null),
                  onPressed: () => service.setGradient(gradient),
                ),
            ],
          ),
          const SizedBox(height: 12),
          FutureBuilder<bool>(
            future: _canPick,
            builder: (context, snapshot) => snapshot.data ?? false
                ? MenuRow(
                    leading: const Icon(Icons.photo_outlined),
                    label: AppLocalizations.of(context)!.picture,
                    onPressed: service.pickWallpaper,
                  )
                : const SizedBox(),
          ),
        ],
      ),
    ),
  );
}

class _Swatch extends StatefulWidget
{
  final Gradient gradient;
  final bool selected;
  final bool autofocus;
  final VoidCallback onPressed;

  const _Swatch(
      {required this.gradient, required this.selected, required this.autofocus, required this.onPressed});

  @override
  State<_Swatch> createState() => _SwatchState();
}

class _SwatchState extends State<_Swatch>
{
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Container(
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: _focused ? Border.all(color: Theme.of(context).colorScheme.primary, width: 4) : null,
    ),
    child: Material(
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        enableFeedback: context.select<SettingsService, bool>((settings) => settings.keySounds),
        autofocus: widget.autofocus,
        onFocusChange: (focused) => setState(() => _focused = focused),
        onTap: widget.onPressed,
        child: Ink(
          decoration: BoxDecoration(gradient: widget.gradient),
          child: widget.selected ? const Icon(Icons.check_circle,
                  color: Colors.white, size: 28, shadows: [Shadow(color: Colors.black54, blurRadius: 8)]) : null,
        ),
      ),
    ),
  );
}
