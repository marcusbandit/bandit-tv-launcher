import 'package:flauncher/models/app.dart';
import 'package:flauncher/models/category.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/widgets/app_image.dart';
import 'package:flauncher/widgets/menu_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// What holding OK on a tile opens. Gives true when the tile should be moved.
class TileMenu extends StatelessWidget
{
  final App application;
  final Category category;

  const TileMenu({super.key, required this.application, required this.category});

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;
    AppsService service = context.read<AppsService>();

    return Dialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: 340,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Row(
                  children: [
                    AppImage(application),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(application.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
                    ),
                  ],
                ),
              ),
              MenuRow(
                autofocus: true,
                leading: const Icon(Icons.open_with),
                label: localizations.reorder,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              MenuRow(
                leading: const Icon(Icons.visibility_off_outlined),
                label: localizations.hide,
                onPressed: () {
                  Navigator.of(context).pop(false);
                  service.removeFromCategory(application, category);
                },
              ),
              if (!application.isTvInput) ...[
                MenuRow(
                  leading: const Icon(Icons.info_outline),
                  label: localizations.appInfo,
                  onPressed: () {
                    Navigator.of(context).pop(false);
                    service.openAppInfo(application);
                  },
                ),
                MenuRow(
                  leading: const Icon(Icons.delete_outline),
                  label: localizations.uninstall,
                  onPressed: () {
                    Navigator.of(context).pop(false);
                    service.uninstallApp(application);
                  },
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
