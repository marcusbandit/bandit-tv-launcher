import 'package:flauncher/palette.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/providers/update_service.dart';
import 'package:flauncher/widgets/menu_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// Offers a downloaded update. The TV then asks its own question with Cancel selected, so the dialog
/// pictures its buttons and the remote's keys that get past it.
class UpdateDialog extends StatelessWidget
{
  const UpdateDialog({super.key});

  /// Shows the offer when one is due and nothing else is open on the home screen.
  static void offer(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted &&
          context.read<UpdateService>().shouldOffer &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          (ModalRoute.of(context)?.isCurrent ?? false)) {
        show(context);
      }
    });
  }

  static Future<void> show(BuildContext context) {
    context.read<SettingsService>().setUpdateOfferedAt(DateTime.now());
    return showDialog(context: context, builder: (_) => const UpdateDialog());
  }

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;

    return Dialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: 420,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(localizations.updateReady,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(color: const Color(0xFF334249), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _button(MaterialLocalizations.of(context).cancelButtonLabel, false),
                    const SizedBox(width: 8),
                    _key(const Icon(Icons.arrow_right, color: Colors.white, size: 32)),
                    const SizedBox(width: 8),
                    _button(localizations.updateInstaller, true),
                    const SizedBox(width: 8),
                    _key(const Text("OK",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white))),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              MenuRow(
                autofocus: true,
                leading: const Icon(Icons.system_update_alt),
                label: localizations.updateInstall,
                onPressed: () {
                  Navigator.of(context).pop();
                  context.read<UpdateService>().install();
                },
              ),
              MenuRow(
                leading: const Icon(Icons.schedule),
                label: localizations.updateLater,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A key on the remote
  Widget _key(Widget label) => Container(
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: const BoxDecoration(color: Palette.ink, shape: BoxShape.circle),
    child: label,
  );

  /// Drawn like the buttons in the TV's own question
  Widget _button(String label, bool target) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: target ? Palette.pink : Colors.transparent, width: 3),
    ),
    child: Text(label.toUpperCase(),
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF26A69A))),
  );
}
