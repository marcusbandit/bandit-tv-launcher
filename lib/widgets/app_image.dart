import 'package:flauncher/models/app.dart';
import 'package:flauncher/palette.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// An app's banner, or its icon when it has none, small enough for a menu row.
class AppImage extends StatefulWidget
{
  final App application;

  const AppImage(this.application, {super.key});

  @override
  State<AppImage> createState() => _AppImageState();
}

class _AppImageState extends State<AppImage>
{
  late final Future<Uint8List> _image = _load(context.read<AppsService>());

  Future<Uint8List> _load(AppsService service) async {
    Uint8List banner = await service.getAppBanner(widget.application.packageName);
    return banner.isNotEmpty ? banner : service.getAppIcon(widget.application.packageName);
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: SizedBox(
      width: 64,
      height: 36,
      child: widget.application.isTvInput
          ? const ColoredBox(color: Palette.violet, child: Icon(Icons.live_tv, color: Colors.white, size: 24))
          : FutureBuilder<Uint8List>(
              future: _image,
              builder: (context, snapshot) => snapshot.data?.isNotEmpty ?? false
                  ? Image.memory(snapshot.data!, fit: BoxFit.contain, cacheHeight: 72)
                  : const SizedBox()
            ),
    ),
  );
}
