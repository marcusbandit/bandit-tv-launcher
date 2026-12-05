import 'package:flauncher/models/app.dart';
import 'package:flauncher/palette.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// An app's banner, or its icon when it has none, by default small enough for a menu row.
class AppImage extends StatefulWidget
{
  final App application;
  final double width;

  const AppImage(this.application, {super.key, this.width = 64});

  @override
  State<AppImage> createState() => _AppImageState();
}

class _AppImageState extends State<AppImage>
{
  late final Future<Uint8List> _image = _load(context.read<AppsService>());

  int get _pixels => (widget.width * 9 / 8).round();

  Future<Uint8List> _load(AppsService service) async {
    Uint8List banner = await service.getAppBanner(widget.application.packageName);
    return banner.isNotEmpty ? banner : service.getAppIcon(widget.application.packageName);
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: SizedBox(
      width: widget.width,
      height: widget.width * 9 / 16,
      child: widget.application.artwork != null
          ? Image.asset(widget.application.artwork!, cacheHeight: _pixels)
          : widget.application.isTvInput
          ? ColoredBox(
              color: Palette.violet, child: Icon(Icons.live_tv, color: Colors.white, size: widget.width * 3 / 8))
          : FutureBuilder<Uint8List>(
              future: _image,
              builder: (context, snapshot) => snapshot.data?.isNotEmpty ?? false
                  ? Image.memory(snapshot.data!, fit: BoxFit.contain, cacheHeight: _pixels)
                  : const SizedBox()
            ),
    ),
  );
}
