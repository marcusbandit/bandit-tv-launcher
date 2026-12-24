import 'package:flauncher/models/storage_use.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("storage use is read the way StorageUse.java writes it", () {
    final use = StorageUse.fromSystem({
      "apps": {"bytes": 3000000000, "size": "3 GB"},
      "other": {"bytes": 1000000000, "size": "1 GB"},
      "free": {"bytes": 4000000000, "size": "4 GB"},
      "largest": [
        {"packageName": "com.example.big", "name": "Big", "size": "900 MB"},
        {"packageName": "com.example.small", "name": "Small", "size": "20 MB"},
      ],
    });

    expect(use.apps, (bytes: 3000000000, size: "3 GB"));
    expect(use.other.size, "1 GB");
    expect(use.free.bytes, 4000000000);
    expect(use.largest.map((entry) => (entry.app.packageName, entry.app.name, entry.size)),
        [("com.example.big", "Big", "900 MB"), ("com.example.small", "Small", "20 MB")]);
  });
}
