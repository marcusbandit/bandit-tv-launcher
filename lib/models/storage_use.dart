import 'app.dart';

typedef StoragePart = ({int bytes, String size});

/// What fills the TV's storage. Sizes come written out by the system. Matches StorageEventStreamHandler.java.
class StorageUse
{
  final StoragePart used;
  final StoragePart free;

  /// What `used` is made of. Null until the apps are measured, and where the system keeps app sizes to itself.
  final StoragePart? apps;
  final StoragePart? other;

  /// The largest first. Null until the apps are measured.
  final List<({App app, String size})>? largest;

  StorageUse.fromSystem(Map<dynamic, dynamic> data):
    used = _part(data["used"])!,
    free = _part(data["free"])!,
    apps = _part(data["apps"]),
    other = _part(data["other"]),
    largest = (data["largest"] as List<dynamic>?)?.map((app) => (
      app: App(packageName: app["packageName"], name: app["name"], version: "", hidden: false),
      size: app["size"] as String
    )).toList();

  StorageUse._(this.used, this.free, this.apps, this.other, this.largest);

  /// This free space, with the apps as they were measured before.
  StorageUse withAppsOf(StorageUse before) => StorageUse._(used, free, before.apps, before.other, before.largest);

  static StoragePart? _part(Map<dynamic, dynamic>? part) =>
      part == null ? null : (bytes: part["bytes"], size: part["size"]);
}
