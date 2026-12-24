import 'app.dart';

typedef StoragePart = ({int bytes, String size});

/// What fills the TV's storage. Sizes come written out by the system. Matches StorageUse.java.
class StorageUse
{
  final StoragePart apps;
  final StoragePart other;
  final StoragePart free;

  final List<({App app, String size})> largest;

  StorageUse.fromSystem(Map<dynamic, dynamic> data):
    apps = _part(data["apps"]),
    other = _part(data["other"]),
    free = _part(data["free"]),
    largest = [
      for (final Map<dynamic, dynamic> app in data["largest"])
        (app: App(packageName: app["packageName"], name: app["name"], version: "", hidden: false), size: app["size"])
    ];

  static StoragePart _part(Map<dynamic, dynamic> part) => (bytes: part["bytes"], size: part["size"]);
}
