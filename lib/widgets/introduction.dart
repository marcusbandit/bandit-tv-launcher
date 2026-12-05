import 'package:flauncher/default_layout.dart';
import 'package:flauncher/models/app.dart';
import 'package:flauncher/models/category.dart';
import 'package:flauncher/palette.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/widgets/services_screen.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// Two screens shown the first time the launcher opens, and again from the settings. Back steps
/// to the previous screen and leaves from the first one. The first time, the question about
/// streaming services follows.
class Introduction extends StatefulWidget
{
  static bool _scheduled = false;

  const Introduction({super.key});

  static void showOnce(BuildContext context) {
    SettingsService settings = context.read<SettingsService>();
    if (_scheduled || (settings.introductionSeen && settings.servicesAsked)) {
      return;
    }

    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!settings.introductionSeen) {
        await show(context);
        await settings.setIntroductionSeen();
      }
      if (context.mounted && DefaultLayout.of(context.read<AppsService>().applications).services.isNotEmpty) {
        await ServicesScreen.show(context);
        await settings.setServicesAsked();
      }
    });
  }

  static Future<void> show(BuildContext context) => showDialog(
      context: context,
      barrierColor: Palette.ink,
      builder: (_) => const Introduction()
  );

  @override
  State<Introduction> createState() => _IntroductionState();
}

class _IntroductionState extends State<Introduction>
{
  int _page = 0;

  late final List<App> _apps = context.read<AppsService>().launcherSections
      .whereType<Category>()
      .expand((category) => category.applications)
      .where((app) => !app.isTvInput)
      .take(3)
      .toList();

  late final Future<List<Uint8List>> _banners = Future.wait(
      _apps.map((app) => context.read<AppsService>().getAppBanner(app.packageName)));

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;
    bool first = _page == 0;

    return PopScope(
      canPop: first,
      onPopInvoked: (didPop) {
        if (!didPop) {
          setState(() => _page = 0);
        }
      },
      child: Center(
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                first ? localizations.introTitleHome : localizations.introTitleHold,
                style: Theme.of(context).textTheme.headlineMedium!.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              FutureBuilder<List<Uint8List>>(
                future: _banners,
                builder: (context, snapshot) => SizedBox(
                  height: 112,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (Uint8List banner in (snapshot.data ?? []).where((bytes) => bytes.isNotEmpty).take(first ? 3 : 1))
                        _tile(banner, first)
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 48),
              FilledButton(
                key: ValueKey(_page),
                autofocus: true,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Palette.ink,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                  textStyle: Theme.of(context).textTheme.titleLarge,
                ),
                onPressed: () => first ? setState(() => _page = 1) : Navigator.of(context).pop(),
                child: Text(first ? localizations.introNext : localizations.introDone),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(Uint8List banner, bool first) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(banner, fit: BoxFit.cover),
          ),
          if (!first) ...const [
            Align(alignment: Alignment.centerLeft, child: _Arrow(Icons.keyboard_arrow_left)),
            Align(alignment: Alignment.topCenter, child: _Arrow(Icons.keyboard_arrow_up)),
            Align(alignment: Alignment.bottomCenter, child: _Arrow(Icons.keyboard_arrow_down)),
            Align(alignment: Alignment.centerRight, child: _Arrow(Icons.keyboard_arrow_right)),
          ]
        ],
      ),
    ),
  );
}

class _Arrow extends StatelessWidget
{
  final IconData icon;

  const _Arrow(this.icon);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(color: Color(0xCC180F2B), shape: BoxShape.circle),
    child: Icon(icon, size: 28),
  );
}
