import 'package:flauncher/gradients.dart';
import 'package:flauncher/providers/wallpaper_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// The picture or gradient behind the home screen.
class Wallpaper extends StatelessWidget
{
  const Wallpaper({super.key});

  static FLauncherGradient _followingTheSun(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light ? FLauncherGradients.africanField : FLauncherGradients.nightfall;

  @override
  Widget build(BuildContext context) => Consumer<WallpaperService>(
    builder: (context, service, _) => SizedBox.expand(
      child: service.wallpaper != null
          ? Image(image: service.wallpaper!, fit: BoxFit.cover)
          : _gradient(service.gradient ?? _followingTheSun(context)),
    ),
  );

  Widget _gradient(FLauncherGradient gradient) => AnimatedSwitcher(
    duration: const Duration(seconds: 1),
    child: SizedBox.expand(
      key: ValueKey(gradient.uuid),
      child: DecoratedBox(decoration: BoxDecoration(gradient: gradient.gradient)),
    ),
  );
}
