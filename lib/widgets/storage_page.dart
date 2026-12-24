import 'package:flauncher/models/storage_use.dart';
import 'package:flauncher/palette.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/widgets/app_image.dart';
import 'package:flauncher/widgets/menu_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// How much space is left, for the end of a menu row.
class FreeStorage extends StatefulWidget
{
  const FreeStorage({super.key});

  @override
  State<FreeStorage> createState() => _FreeStorageState();
}

class _FreeStorageState extends State<FreeStorage>
{
  late final Future<String> _free = context.read<AppsService>().getFreeStorage();

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: _free,
    builder: (context, snapshot) => snapshot.hasData
        ? Text(AppLocalizations.of(context)!.storageFree(snapshot.data!), style: const TextStyle(fontSize: 16))
        : const SizedBox(),
  );
}

/// What fills the storage, largest apps first. OK on one opens its page in the TV settings, where it can be
/// cleared or uninstalled.
class StoragePage extends StatefulWidget
{
  const StoragePage({super.key});

  @override
  State<StoragePage> createState() => _StoragePageState();
}

class _StoragePageState extends State<StoragePage>
{
  StorageUse? _use;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // An app may have been cleared or uninstalled on its page in the TV settings
    _lifecycle = AppLifecycleListener(onResume: _read);
    _read();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    StorageUse use = await context.read<AppsService>().getStorageUse();
    if (mounted) {
      setState(() => _use = use);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;
    ColorScheme colors = Theme.of(context).colorScheme;
    StorageUse? use = _use;

    if (use == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(localizations.loading, style: TextStyle(fontSize: 20, color: colors.onSurface)),
      );
    }

    List<(String, StoragePart, Color)> parts = [
      if (use.apps.bytes > 0) (localizations.storageApps, use.apps, Palette.pink),
      (localizations.storageOther, use.other, colors.outline),
      (localizations.storageAvailable, use.free, colors.onSurface.withOpacity(0.2)),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 24,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (_, part, color) in parts)
                          Expanded(flex: part.bytes ~/ 1000000 + 1, child: ColoredBox(color: color)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 20,
                  runSpacing: 8,
                  children: [
                    for (final (label, part, color) in parts)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                            child: const SizedBox.square(dimension: 14),
                          ),
                          const SizedBox(width: 8),
                          Text("$label ${part.size}", style: TextStyle(fontSize: 16, color: colors.onSurface)),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          for (final (index, (:app, :size)) in use.largest.indexed)
            MenuRow(
              key: ValueKey(app.packageName),
              autofocus: index == 0,
              leading: AppImage(app),
              label: app.name,
              trailing: Text(size, style: const TextStyle(fontSize: 16)),
              onPressed: () => context.read<AppsService>().openAppInfo(app),
            ),
        ],
      ),
    );
  }
}
