import 'package:flauncher/palette.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/widgets/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'date_time_widget.dart';
import 'network_widget.dart';

class StatusBar extends StatelessWidget
{
  static const List<Shadow> _shadows = [Shadow(color: Colors.black54, offset: Offset(0, 2), blurRadius: 8)];

  const StatusBar({super.key});

  @override
  Widget build(BuildContext context) {
    TextStyle style = Theme.of(context).textTheme.titleLarge!
        .copyWith(color: Colors.white, fontWeight: FontWeight.w500, shadows: _shadows);

    return Consumer<SettingsService>(
      builder: (context, settings, _) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 32, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const _SettingsButton(),
            const SizedBox(width: 16),
            const NetworkWidget(),
            if (settings.showDate) ...[
              const SizedBox(width: 16),
              DateTimeWidget("EEEE d. MMMM",
                  key: const Key("date"), updateInterval: const Duration(minutes: 1), textStyle: style),
            ],
            if (settings.showClock) ...[
              const SizedBox(width: 16),
              DateTimeWidget("H:mm", key: const Key("clock"), textStyle: style),
            ]
          ],
        ),
      ),
    );
  }
}

class _SettingsButton extends StatefulWidget
{
  const _SettingsButton();

  @override
  State<_SettingsButton> createState() => _SettingsButtonState();
}

class _SettingsButtonState extends State<_SettingsButton>
{
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Material(
    color: _focused ? Colors.white : Colors.transparent,
    shape: const CircleBorder(),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      enableFeedback: context.select<SettingsService, bool>((settings) => settings.keySounds),
      focusColor: Colors.transparent,
      onFocusChange: (focused) => setState(() => _focused = focused),
      onTap: () => SettingsScreen.open(context),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(Icons.settings,
            size: 28,
            color: _focused ? Palette.ink : Colors.white,
            shadows: _focused ? null : StatusBar._shadows),
      ),
    ),
  );
}
