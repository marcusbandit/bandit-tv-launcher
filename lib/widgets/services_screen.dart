import 'package:flauncher/default_layout.dart';
import 'package:flauncher/models/app.dart';
import 'package:flauncher/palette.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/widgets/app_image.dart';
import 'package:flauncher/widgets/menu_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// Asks which streaming services to have on the home screen. Each tile turns on and off right away.
class ServicesScreen extends StatefulWidget
{
  const ServicesScreen({super.key});

  static Future<void> show(BuildContext context) => showDialog(
      context: context,
      barrierColor: Palette.ink,
      builder: (_) => const ServicesScreen()
  );

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen>
{
  late final List<App> _services = DefaultLayout.of(context.read<AppsService>().applications).services;

  /// The row each service was in when it was turned off
  final Map<String, Placement> _previous = {};

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;

    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                localizations.servicesTitle,
                style: Theme.of(context).textTheme.headlineMedium!.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Consumer<AppsService>(
                builder: (context, service, _) => SizedBox(
                  width: 5 * _Service.width,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      for (App app in _services)
                        _Service(
                          app: app,
                          value: service.placementOf(app.packageName) != Placement.hidden,
                          autofocus: app == _services.first,
                          onChanged: (value) {
                            if (!value) {
                              _previous[app.packageName] = service.placementOf(app.packageName);
                            }
                            service.place(app.packageName,
                                value ? _previous[app.packageName] ?? Placement.top : Placement.hidden);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Palette.plum,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                  textStyle: Theme.of(context).textTheme.titleLarge,
                ).copyWith(
                  backgroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.focused) ? Colors.white : Palette.plum),
                  foregroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.focused) ? Palette.ink : Colors.white),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(localizations.introDone),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Service extends StatefulWidget
{
  static const double width = 172;

  final App app;
  final bool value;
  final bool autofocus;
  final ValueChanged<bool> onChanged;

  const _Service({required this.app, required this.value, required this.autofocus, required this.onChanged});

  @override
  State<_Service> createState() => _ServiceState();
}

class _ServiceState extends State<_Service>
{
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: ignoreHeldOk,
    child: Semantics(
      label: widget.app.name,
      toggled: widget.value,
      child: Material(
        color: _focused ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          autofocus: widget.autofocus,
          enableFeedback: context.select<SettingsService, bool>((settings) => settings.keySounds),
          focusColor: Colors.transparent,
          onFocusChange: (focused) => setState(() => _focused = focused),
          onTap: () => widget.onChanged(!widget.value),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: widget.value ? 1 : 0.3,
                  child: AppImage(widget.app, width: _Service.width - 16),
                ),
                const SizedBox(height: 8),
                Toggle(widget.value),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
