import 'package:flauncher/palette.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/widgets/focus_keyboard_listener.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// The remote repeats OK while it is held, and each repeat would press the row again. Holding OK on
/// a tile opens a menu, whose first row must not be pressed by the same hold.
KeyEventResult ignoreHeldOk(FocusNode _, KeyEvent event) =>
    event is KeyRepeatEvent && longPressableKeys.contains(event.logicalKey)
        ? KeyEventResult.handled
        : KeyEventResult.ignored;

/// One line in a menu, sized to be read from the sofa. The selected one turns white.
class MenuRow extends StatefulWidget {
  final Widget leading;
  final String label;
  final Widget? trailing;
  final bool autofocus;
  final VoidCallback onPressed;

  const MenuRow({
    super.key,
    required this.leading,
    required this.label,
    required this.onPressed,
    this.trailing,
    this.autofocus = false,
  });

  MenuRow.toggle({
    super.key,
    required this.leading,
    required this.label,
    required bool value,
    required ValueChanged<bool> onChanged,
  })  : trailing = Toggle(value),
        autofocus = false,
        onPressed = (() => onChanged(!value));

  @override
  State<MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<MenuRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    Color foreground = _focused ? Palette.ink : Colors.white;

    return Focus(
      canRequestFocus: false,
      onKeyEvent: ignoreHeldOk,
      child: Material(
        color: _focused ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          autofocus: widget.autofocus,
          enableFeedback: context.select<SettingsService, bool>((settings) => settings.keySounds),
          focusColor: Colors.transparent,
          onFocusChange: (focused) => setState(() => _focused = focused),
          onTap: widget.onPressed,
          child: SizedBox(
            height: 52,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: IconTheme(
                data: IconThemeData(color: foreground, size: 26),
                child: DefaultTextStyle(
                  style: TextStyle(fontFamily: 'Rubik', fontSize: 20, fontWeight: FontWeight.w500, color: foreground),
                  child: Row(
                    children: [
                      widget.leading,
                      const SizedBox(width: 16),
                      Expanded(child: Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      if (widget.trailing != null) ...[const SizedBox(width: 12), widget.trailing!]
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An on/off switch, drawn only: the row or tile around it is what gets pressed.
class Toggle extends StatelessWidget {
  final bool value;

  const Toggle(this.value, {super.key});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 50,
        height: 28,
        padding: const EdgeInsets.all(4),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: value ? Palette.pink : const Color(0xFF8A7FA6),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const DecoratedBox(
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: SizedBox.square(dimension: 20),
        ),
      );
}
