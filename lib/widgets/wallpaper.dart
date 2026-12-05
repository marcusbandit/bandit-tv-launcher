import 'package:flauncher/providers/wallpaper_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// The picture or gradient behind the home screen.
class Wallpaper extends StatelessWidget
{
  const Wallpaper({super.key});

  @override
  Widget build(BuildContext context) => Consumer<WallpaperService>(
    builder: (context, service, _) => SizedBox.expand(
      child: service.wallpaper != null
          ? Image(image: service.wallpaper!, fit: BoxFit.cover)
          : DecoratedBox(decoration: BoxDecoration(gradient: service.gradient.gradient)),
    ),
  );
}
