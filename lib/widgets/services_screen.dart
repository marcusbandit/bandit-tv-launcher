import 'package:flauncher/custom_traversal_policy.dart';
import 'package:flauncher/default_layout.dart';
import 'package:flauncher/models/app.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/widgets/app_image.dart';
import 'package:flauncher/widgets/menu_row.dart';
import 'package:flauncher/widgets/wallpaper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// Asks which streaming services to have on the home screen: first the ones that are on, below them
/// the ones that are off. A tile turns on and off where it is, and only changes section the next time
/// the screen opens.
class ServicesScreen extends StatefulWidget
{
  const ServicesScreen({super.key});

  static Future<void> show(BuildContext context) => showDialog(
      context: context,
      useSafeArea: false,
      builder: (_) => const ServicesScreen()
  );

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen>
{
  static const int _columns = 4;
  static const double _gap = 14;

  late final List<List<App>> _sections;
  late final Set<App> _on;

  /// The row each service was in when it was turned off
  final Map<App, Placement> _previous = {};

  @override
  void initState() {
    super.initState();
    AppsService service = context.read<AppsService>();
    List<App> services = DefaultLayout.of(service.applications).services;
    _on = services.where((app) => service.placementOf(app.packageName) != Placement.hidden).toSet();

    _sections = [
      services.where(_on.contains).toList(),
      services.where((app) => !_on.contains(app)).toList(),
    ].where((section) => section.isNotEmpty).toList();
  }

  void _toggle(App app) {
    AppsService service = context.read<AppsService>();

    if (_on.contains(app)) {
      Placement placement = service.placementOf(app.packageName);
      if (placement != Placement.hidden) {
        _previous[app] = placement;
      }
      service.place(app.packageName, Placement.hidden);
      setState(() => _on.remove(app));
    }
    else {
      service.place(app.packageName, _previous[app] ?? Placement.top);
      setState(() => _on.add(app));
    }
  }

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;
    ColorScheme colors = Theme.of(context).colorScheme;

    return FocusTraversalGroup(
      policy: RowByRowTraversalPolicy(),
      child: Material(child: Stack(
        children: [
          const Wallpaper(),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: _columns * _Service.width + (_columns - 1) * _gap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localizations.servicesTitle,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        shadows: [Shadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 2))],
                      ),
                    ),
                    const SizedBox(height: 20),
                    for (List<App> section in _sections)
                      Padding(
                        padding: EdgeInsets.only(top: section == _sections.first ? 0 : 40),
                        child: Wrap(
                          spacing: _gap,
                          runSpacing: _gap,
                          children: [
                            for (App app in section)
                              _Service(
                                app: app,
                                on: _on.contains(app),
                                autofocus: app == _sections.first.first,
                                onPressed: () => _toggle(app),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 28),
                    Center(
                      child: Builder(builder: (context) => FilledButton(
                        onFocusChange: (focused) => focused ? _show(context) : null,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                          textStyle: Theme.of(context).textTheme.titleLarge,
                        ).copyWith(
                          backgroundColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.focused) ? colors.primary : colors.surface),
                          foregroundColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.focused) ? colors.onPrimary : colors.onSurface),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(localizations.introDone),
                      )),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      )),
    );
  }
}

/// Scrolls the selected tile or button into view, when there are too many for one screen.
void _show(BuildContext context) => Scrollable.ensureVisible(context,
    alignment: 0.5, duration: const Duration(milliseconds: 100), curve: Curves.easeInOut);

class _Service extends StatefulWidget
{
  static const double width = 176;

  final App app;
  final bool on;
  final bool autofocus;
  final VoidCallback onPressed;

  const _Service({required this.app, required this.on, required this.autofocus, required this.onPressed});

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
      toggled: widget.on,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        scale: _focused ? 1.08 : 1,
        child: Material(
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          color: Colors.black,
          elevation: _focused ? 16 : 0,
          shadowColor: Colors.black,
          child: InkWell(
            autofocus: widget.autofocus,
            enableFeedback: context.select<SettingsService, bool>((settings) => settings.keySounds),
            focusColor: Colors.transparent,
            onFocusChange: (focused) {
              setState(() => _focused = focused);
              if (focused) {
                _show(context);
              }
            },
            onTap: widget.onPressed,
            child: Container(
              foregroundDecoration: _focused
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white, width: 4))
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                foregroundDecoration: BoxDecoration(
                  color: widget.on ? const Color(0x00000000) : const Color(0xA6000000),
                ),
                child: AppImage(widget.app, width: _Service.width),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
