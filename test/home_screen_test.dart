import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flauncher/database.dart';
import 'package:flauncher/flauncher_channel.dart';
import 'package:flauncher/models/category.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/providers/network_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

class FakeChannel extends Fake implements FLauncherChannel
{
  List<String> packageNames;
  late void Function(Map<String, dynamic>) appsListener;

  FakeChannel([this.packageNames = const []]);

  static Map<String, dynamic> app(String packageName) =>
      {"packageName": packageName, "name": packageName, "version": "1", "sideloaded": false};

  @override
  Future<List<Map<dynamic, dynamic>>> getApplications() async => packageNames.map(app).toList();

  @override
  Future<bool> applicationExists(String packageName) async => true;

  @override
  void addAppsChangedListener(void Function(Map<String, dynamic>) listener) => appsListener = listener;

  @override
  void addNetworkChangedListener(void Function(Map<String, dynamic>) listener) {}

  @override
  Future<Map<String, dynamic>> getActiveNetworkInformation() async =>
      {"networkType": 1, "internetAccess": true, "networkAccess": true, "wirelessSignalLevel": 4};
}

Future<AppsService> start(FakeChannel channel, NativeDatabase file) async {
  final service = AppsService(channel, FLauncherDatabase(DatabaseConnection(file)));
  while (!service.initialized) {
    await Future.delayed(const Duration(milliseconds: 5));
  }
  return service;
}

List<(CategoryType, List<String>)> layout(AppsService service) => [
  for (final category in service.launcherSections.cast<Category>())
    (category.type, category.applications.map((app) => app.packageName).toList())
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  const box = "tvinput:box", netflix = "com.netflix.ninja", youtube = "com.google.android.youtube.tv";
  const guide = "com.sony.dtv.tvx", other = "com.example.other";

  late Database raw;
  NativeDatabase open() => NativeDatabase.opened(raw, closeUnderlyingOnClose: false);

  setUp(() => raw = sqlite3.openInMemory());

  test("the home screen looks the same after a restart", () async {
    final channel = FakeChannel([other, guide, youtube, netflix, box]);
    final first = layout(await start(channel, open()));

    expect(first.map((section) => section.$1), [CategoryType.grid, CategoryType.row]);
    expect(first.map((section) => section.$2), [[box, netflix, youtube], [guide]]);

    final second = layout(await start(channel, open()));
    expect(second.map((section) => section.$1), first.map((section) => section.$1));
    expect(second.map((section) => section.$2), first.map((section) => section.$2));
  });

  test("a disabled app loses its tile, a box that is off keeps it", () async {
    await start(FakeChannel([youtube, netflix, box]), open());
    final service = await start(FakeChannel([youtube]), open());

    expect(layout(service).first.$2, [box, youtube]);
  });

  test("a newly installed app goes last among the large tiles", () async {
    final channel = FakeChannel([netflix]);
    final service = await start(channel, open());
    channel.appsListener({"action": "PACKAGE_ADDED", "activityInfo": FakeChannel.app(other)});
    await Future.delayed(const Duration(milliseconds: 100));

    expect(layout(service).first.$2, [netflix, other]);
  });

  test("an app can be moved between the rows and off the home screen, and stays there", () async {
    final channel = FakeChannel([netflix, youtube, guide, other]);
    final service = await start(channel, open());
    expect(service.applicationsByPlacement.map((app) => app.packageName), [netflix, youtube, guide, other]);
    expect(service.placementOf(other), Placement.hidden);

    await service.place(other, Placement.top);
    await service.place(netflix, Placement.bottom);
    await service.place(youtube, Placement.hidden);
    expect(layout(service).map((section) => section.$2), [[other], [guide, netflix]]);

    final again = await start(channel, open());
    expect(layout(again).map((section) => section.$2), [[other], [guide, netflix]]);
  });

  test("an app cycled through every placement goes back to its spot", () async {
    final service = await start(FakeChannel([netflix, youtube, box]), open());
    for (final placement in [Placement.bottom, Placement.hidden, Placement.top]) {
      await service.place(netflix, placement);
    }

    expect(layout(service).first.$2, [box, netflix, youtube]);
  });

  test("placing an app twice at once gives it one tile", () async {
    final service = await start(FakeChannel([netflix, other]), open());
    await Future.wait([service.place(other, Placement.top), service.place(other, Placement.top)]);

    expect(layout(service).first.$2, [netflix, other]);
  });

  test("adding an app keeps the order the others were moved into", () async {
    final service = await start(FakeChannel([netflix, youtube, box, other]), open());
    final top = service.launcherSections.first as Category;
    service.reorderApplication(top, 2, 0);
    await service.saveApplicationOrderInCategory(top);
    await service.place(other, Placement.top);

    expect(layout(service).first.$2, [youtube, box, netflix, other]);
  });

  test("the network found at startup reaches the screen", () async {
    final service = NetworkService(FakeChannel());
    var notified = false;
    service.addListener(() => notified = true);
    await Future.delayed(Duration.zero);

    expect(notified, true);
    expect(service.networkType, NetworkType.Wifi);
  });
}
