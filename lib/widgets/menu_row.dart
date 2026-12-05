import 'package:flauncher/palette.dart';
import 'package:flutter/material.dart';

/// One line in a menu, sized to be read from the sofa. The selected one turns white.
class MenuRow extends StatefulWidget
{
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
  }) :
    trailing = _Toggle(value),
    autofocus = false,
    onPressed = (() => onChanged(!value));

  @override
  State<MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<MenuRow>
{
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    Color foreground = _focused ? Palette.ink : Colors.white;

    return Material(
      color: _focused ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        autofocus: widget.autofocus,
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
    );
  }
}

class _Toggle extends StatelessWidget
{
  final bool value;

  const _Toggle(this.value);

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
