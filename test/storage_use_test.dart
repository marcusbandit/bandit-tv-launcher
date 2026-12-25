import 'dart:async';
import 'dart:typed_data';

import 'package:flauncher/models/storage_use.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/widgets/storage_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAppsService extends Fake with ChangeNotifier implements AppsService
{
  late StreamController<StorageUse> measuring;

  @override
  Stream<StorageUse> storageUse() => (measuring = StreamController<StorageUse>()).stream;

  @override
  Future<Uint8List> getAppBanner(String packageName) async => Uint8List(0);

  @override
  Future<Uint8List> getAppIcon(String packageName) async => Uint8List(0);
}

Map<String, Object> part(int gigabytes) => {"bytes": gigabytes * 1000000000, "size": "$gigabytes GB"};

StorageUse use([List<String>? apps, int free = 5]) => StorageUse.fromSystem({
  "used": part(4),
  "free": part(free),
  if (apps != null) ...{
    "apps": part(3),
    "other": part(1),
    "largest": [for (final app in apps) {"packageName": "com.example.$app", "name": app, "size": "9 MB"}],
  },
});

void main() {
  late FakeAppsService service;

  Future<void> open(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsService(await SharedPreferences.getInstance());
    service = FakeAppsService();
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        ChangeNotifierProvider<AppsService>.value(value: service),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(child: StoragePage()),
      ),
    ));
    await tester.pump();
  }

  testWidgets("free space shows while the apps are being measured", (tester) async {
    await open(tester);
    service.measuring.add(use());
    await tester.pumpAndSettle();
    expect(find.text("Free 5 GB"), findsOneWidget);
    expect(find.text("Loading"), findsOneWidget);

    service.measuring.add(use(["big", "small"]));
    await tester.pumpAndSettle();
    expect(find.text("Loading"), findsNothing);
    expect(find.text("Apps 3 GB"), findsOneWidget);
    expect(find.text("Other 1 GB"), findsOneWidget);
    expect(tester.getTopLeft(find.text("big")).dy, lessThan(tester.getTopLeft(find.text("small")).dy));
  });

  testWidgets("coming back from an app keeps the list until the new one is complete", (tester) async {
    await open(tester);
    service.measuring.add(use(["big", "small"]));
    unawaited(service.measuring.close());
    await tester.pumpAndSettle();

    for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    service.measuring.add(use(null, 7));
    await tester.pumpAndSettle();
    expect(find.text("Free 7 GB"), findsOneWidget);
    expect(find.text("big"), findsOneWidget);

    service.measuring.add(use(["small"], 7));
    await tester.pumpAndSettle();
    expect(find.text("big"), findsOneWidget);

    unawaited(service.measuring.close());
    await tester.pumpAndSettle();
    expect(find.text("big"), findsNothing);
    expect(find.text("small"), findsOneWidget);
  });

  testWidgets("the selected app stays in view when larger ones come in above it", (tester) async {
    await open(tester);
    service.measuring.add(use(["selected"]));
    await tester.pumpAndSettle();
    service.measuring.add(use([for (int i = 0; i < 19; i++) "larger$i", "selected"]));
    await tester.pumpAndSettle();
    expect(find.text("selected").hitTestable(), findsOneWidget);
    expect(find.text("Free 5 GB").hitTestable(), findsOneWidget);
  });
}
